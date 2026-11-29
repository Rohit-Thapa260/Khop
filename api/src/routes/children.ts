import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../db.js';
import { daysBetween, parseDateOnly, todayInNepal, toDateOnly } from '../lib/dates.js';
import { conflict, forbidden, notFound, tooMany } from '../lib/errors.js';
import { maskPhone, phoneSchema } from '../lib/phone.js';
import { parse } from '../lib/validate.js';
import { sendSms } from '../sms/index.js';
import { buildContactTemplates, childRegisteredSms } from '../sms/templates.js';
import { childAccess, requireStaff, requireStaffForChild } from '../services/access.js';
import { childInclude, serializeChild, summarize } from '../services/childView.js';
import { assertGivenDate, createDosesForChild } from '../services/doses.js';

const dateOnly = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Use YYYY-MM-DD')
  .transform((s) => parseDateOnly(s));

const childBase = {
  name: z.string().trim().min(1).max(80),
  sex: z.enum(['boy', 'girl']),
  dobAd: dateOnly,
  healthPostId: z.string().uuid().optional(),
};

function assertDob(dob: Date) {
  const today = todayInNepal();
  if (dob > today) throw conflict('future_dob', 'The birth date cannot be in the future.');
  if (daysBetween(dob, today) > 5 * 366) throw conflict('too_old', 'Khop tracks children under 5 years old.');
}

export default async function childRoutes(app: FastifyInstance) {
  app.addHook('onRequest', app.authenticate);

  // ---------- Parent ----------

  // P11 / P6: my children with a summary each.
  app.get('/children', async (req) => {
    const rows = await prisma.child.findMany({
      where: { guardianships: { some: { userId: req.auth.id } } },
      include: childInclude,
      orderBy: { dobAd: 'desc' },
    });
    return { items: rows.map((c) => serializeChild(c, { forStaff: false })) };
  });

  // P4: children a health post registered with my phone number that I have not linked yet.
  app.get('/children/matches', async (req) => {
    const me = await prisma.user.findUniqueOrThrow({ where: { id: req.auth.id } });
    const rows = await prisma.child.findMany({
      where: { guardianPhone: me.phone, guardianships: { none: { userId: me.id } } },
      include: { healthPost: true, registeredBy: { select: { name: true } }, doses: { select: { status: true } } },
    });
    return {
      items: rows.map((c) => ({
        id: c.id,
        name: c.name,
        sex: c.sex,
        dobAd: toDateOnly(c.dobAd),
        healthPost: c.healthPost ? { id: c.healthPost.id, name: c.healthPost.name } : null,
        registeredBy: c.registeredBy?.name ?? null,
        recordedDoses: c.doses.filter((d) => d.status === 'verified').length,
      })),
    };
  });

  app.post('/children/link', async (req) => {
    const { childIds } = parse(z.object({ childIds: z.array(z.string().uuid()).min(1).max(10) }), req.body);
    const me = await prisma.user.findUniqueOrThrow({ where: { id: req.auth.id } });
    const kids = await prisma.child.findMany({ where: { id: { in: childIds }, guardianPhone: me.phone } });
    if (kids.length !== childIds.length) throw forbidden('You can only link children registered with your phone number.');
    await prisma.guardianship.createMany({
      data: kids.map((k) => ({ userId: me.id, childId: k.id, relation: k.guardianRelation ?? 'parent' })),
      skipDuplicates: true,
    });
    if (me.role !== 'parent' && me.role !== 'admin') await prisma.user.update({ where: { id: me.id }, data: { role: 'parent' } });
    return { linked: kids.length };
  });

  // P5: a parent adds a child; the 18 doses are generated from the birth date.
  app.post('/children', async (req) => {
    const body = parse(
      z.object({
        ...childBase,
        guardianName: z.string().trim().max(80).optional(),
        relation: z.enum(['mother', 'father', 'guardian']).default('mother'),
        alreadyGiven: z.array(z.string()).max(18).default([]),
      }),
      req.body,
    );
    assertDob(body.dobAd);
    const me = await prisma.user.findUniqueOrThrow({ where: { id: req.auth.id } });
    if (body.healthPostId) {
      const hp = await prisma.healthPost.findFirst({ where: { id: body.healthPostId, status: 'approved' } });
      if (!hp) throw notFound('Health post not found');
    }
    const dup = await prisma.child.findFirst({
      where: { guardianPhone: me.phone, dobAd: body.dobAd, name: { equals: body.name, mode: 'insensitive' } },
    });
    if (dup) throw conflict('duplicate_child', `${body.name} is already registered with your number.`);
    const child = await prisma.$transaction(async (tx) => {
      const c = await tx.child.create({
        data: {
          name: body.name,
          sex: body.sex,
          dobAd: body.dobAd,
          guardianPhone: me.phone,
          guardianName: body.guardianName ?? me.name,
          guardianRelation: body.relation,
          healthPostId: body.healthPostId,
          guardianships: { create: { userId: me.id, relation: body.relation } },
        },
      });
      await createDosesForChild(tx, c.id, body.dobAd);
      if (body.alreadyGiven.length) {
        // Ticked off from the paper card: marked by the parent, the health post can verify later.
        await tx.dose.updateMany({
          where: { childId: c.id, vaccineId: { in: body.alreadyGiven }, status: { in: ['due', 'missed'] } },
          data: { status: 'given_by_parent', recordedById: me.id, recordedAt: new Date() },
        });
      }
      return c;
    });
    if (!me.name && body.guardianName) await prisma.user.update({ where: { id: me.id }, data: { name: body.guardianName } });
    const full = await prisma.child.findUniqueOrThrow({ where: { id: child.id }, include: childInclude });
    return serializeChild(full, { forStaff: false });
  });

  // P7 / H15: one child with the full schedule. Guardians or staff of the child's health post only.
  app.get('/children/:id', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const access = await childAccess(req.auth, id);
    const c = await prisma.child.findUniqueOrThrow({ where: { id }, include: childInclude });
    const body = serializeChild(c, { forStaff: access.kind === 'staff' });
    if (access.kind !== 'staff') return body;
    // Staff see whether the guardian uses the app (push) or only gets SMS.
    const linked = await prisma.guardianship.count({ where: { childId: id } });
    return { ...body, guardianUsesApp: linked > 0 };
  });

  app.patch('/children/:id', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const body = parse(
      z.object({ name: z.string().trim().min(1).max(80).optional(), healthPostId: z.string().uuid().nullable().optional() }),
      req.body,
    );
    // Only the guardian may rename the child or move it to another health post.
    const access = await childAccess(req.auth, id);
    if (access.kind !== 'guardian') throw forbidden('Only the parent or guardian can change these details.');
    if (body.healthPostId) {
      const hp = await prisma.healthPost.findFirst({ where: { id: body.healthPostId, status: 'approved' } });
      if (!hp) throw notFound('Health post not found');
    }
    await prisma.child.update({ where: { id }, data: body });
    const c = await prisma.child.findUniqueOrThrow({ where: { id }, include: childInclude });
    return serializeChild(c, { forStaff: false });
  });

  // ---------- Health post staff ----------

  // H14: children of my health post, with search and status filter.
  app.get('/hp/children', async (req) => {
    const m = await requireStaff(req.auth);
    const q = parse(
      z.object({
        q: z.string().trim().max(60).optional(),
        filter: z.enum(['all', 'overdue', 'due', 'verify', 'up_to_date']).default('all'),
      }),
      req.query,
    );
    const rows = await prisma.child.findMany({
      where: {
        healthPostId: m.healthPostId,
        ...(q.q
          ? { OR: [{ name: { contains: q.q, mode: 'insensitive' } }, { guardianName: { contains: q.q, mode: 'insensitive' } }, { guardianPhone: { contains: q.q } }] }
          : {}),
      },
      include: childInclude,
      orderBy: { name: 'asc' },
      take: 500,
    });
    const today = todayInNepal();
    const items = rows
      .map((c) => {
        const s = summarize(c.doses, today);
        const toVerify = c.doses.filter((d) => d.status === 'given_by_parent').length;
        return {
          id: c.id,
          name: c.name,
          sex: c.sex,
          dobAd: toDateOnly(c.dobAd),
          ageDays: daysBetween(c.dobAd, today),
          guardianName: c.guardianName,
          guardianPhone: c.guardianPhone,
          ward: c.ward,
          summary: s,
          toVerify,
        };
      })
      .filter((c) => {
        switch (q.filter) {
          case 'overdue': return c.summary.overdueCount > 0;
          case 'due': return c.summary.overdueCount === 0 && c.summary.nextDue != null && c.summary.nextDue.daysUntil <= 7;
          case 'verify': return c.toVerify > 0;
          case 'up_to_date': return c.summary.overdueCount === 0;
          default: return true;
        }
      });
    return { items };
  });

  // H10: staff register a child; the parent finds it on first login (P4) and gets an SMS invite.
  app.post('/hp/children', async (req) => {
    const m = await requireStaff(req.auth);
    const body = parse(
      z.object({
        ...childBase,
        guardianName: z.string().trim().min(1).max(80),
        guardianPhone: phoneSchema,
        relation: z.enum(['mother', 'father', 'guardian']).default('mother'),
        ward: z.coerce.number().int().min(1).max(40).optional(),
        givenVaccineIds: z.array(z.string()).max(18).default([]),
        sendInvite: z.boolean().default(true),
      }),
      req.body,
    );
    assertDob(body.dobAd);
    const dup = await prisma.child.findFirst({
      where: { guardianPhone: body.guardianPhone, dobAd: body.dobAd, name: { equals: body.name, mode: 'insensitive' } },
    });
    if (dup) throw conflict('duplicate_child', `${body.name} is already registered with this phone number.`);
    const child = await prisma.$transaction(async (tx) => {
      const c = await tx.child.create({
        data: {
          name: body.name,
          sex: body.sex,
          dobAd: body.dobAd,
          guardianName: body.guardianName,
          guardianPhone: body.guardianPhone,
          guardianRelation: body.relation,
          ward: body.ward,
          healthPostId: m.healthPostId,
          registeredById: req.auth.id,
        },
      });
      await createDosesForChild(tx, c.id, body.dobAd);
      if (body.givenVaccineIds.length) {
        // Doses recorded by staff at registration are verified records.
        await tx.dose.updateMany({
          where: { childId: c.id, vaccineId: { in: body.givenVaccineIds } },
          data: {
            status: 'verified', recordedById: req.auth.id, recordedAt: new Date(),
            verifiedById: req.auth.id, verifiedAt: new Date(), givenPlace: m.healthPost.name,
          },
        });
      }
      return c;
    });
    // If the parent already uses Khop, they will see the match on their Home screen.
    let invited = false;
    if (body.sendInvite) {
      const parent = await prisma.user.findUnique({ where: { phone: body.guardianPhone } });
      invited = await sendSms(
        body.guardianPhone,
        childRegisteredSms({ lang: parent?.language ?? 'ne', childName: body.name, healthPost: m.healthPost.name }),
        'invite',
        parent?.id,
      );
    }
    const full = await prisma.child.findUniqueOrThrow({ where: { id: child.id }, include: childInclude });
    return { ...serializeChild(full, { forStaff: true }), invited };
  });

  // H7: phone number plus ready-made SMS text in Nepali and English.
  app.get('/hp/children/:id/contact', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const access = await requireStaffForChild(req.auth, id);
    const c = await prisma.child.findUniqueOrThrow({ where: { id }, include: childInclude });
    const hp = await prisma.healthPost.findUniqueOrThrow({ where: { id: access.healthPostId } });
    const s = summarize(c.doses);
    const ne = s.nextDue?.vaccines.map((v) => v.shortNe) ?? [];
    const en = s.nextDue?.vaccines.map((v) => v.shortEn) ?? [];
    const lastSms = await prisma.smsLog.findFirst({ where: { phone: c.guardianPhone, kind: 'contact' }, orderBy: { createdAt: 'desc' } });
    const me = await prisma.user.findUniqueOrThrow({ where: { id: req.auth.id } });
    const session = await prisma.vaccinationSession.findFirst({
      where: { healthPostId: hp.id, date: { gte: todayInNepal() } },
      orderBy: { date: 'asc' },
    });
    const templates = buildContactTemplates({
      guardianName: c.guardianName, childName: c.name, vaccinesNe: ne, vaccinesEn: en,
      daysLate: s.nextDue && s.nextDue.daysUntil < 0 ? -s.nextDue.daysUntil : 0,
      hpNe: hp.nameNe ?? hp.name, hpEn: hp.name, staffName: me.name, session,
    });
    return {
      childId: c.id,
      childName: c.name,
      guardianName: c.guardianName,
      guardianRelation: c.guardianRelation,
      guardianPhone: c.guardianPhone,
      guardianPhoneMasked: maskPhone(c.guardianPhone),
      summary: s,
      templates,
      smsNe: templates.overdue.ne,
      smsEn: templates.overdue.en,
      lastSmsAt: lastSms?.createdAt ?? null,
    };
  });

  // H7: send the SMS through the server gateway (the app can also open the phone's SMS app).
  app.post('/hp/children/:id/sms', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const { body } = parse(z.object({ body: z.string().trim().min(5).max(480) }), req.body);
    await requireStaffForChild(req.auth, id);
    const c = await prisma.child.findUniqueOrThrow({ where: { id } });
    const sentToday = await prisma.smsLog.count({
      where: { phone: c.guardianPhone, kind: 'contact', createdAt: { gte: new Date(Date.now() - 86_400_000) } },
    });
    if (sentToday >= 3) throw tooMany('sms_limit', 'This parent already received 3 messages today.');
    const ok = await sendSms(c.guardianPhone, body, 'contact', req.auth.id);
    return { sent: ok };
  });

  // H6: today's dashboard for FCHVs: overdue, due this week, reports to verify.
  app.get('/hp/dashboard', async (req) => {
    const m = await requireStaff(req.auth);
    const today = todayInNepal();
    const weekEnd = new Date(today.getTime() + 7 * 86_400_000);
    const doses = await prisma.dose.findMany({
      where: {
        child: { healthPostId: m.healthPostId },
        OR: [
          { status: { in: ['due', 'missed'] }, dueDate: { lte: weekEnd } },
          { status: 'given_by_parent' },
        ],
      },
      include: { vaccine: true, child: true },
      orderBy: [{ dueDate: 'asc' }],
    });
    type Card = {
      childId: string; childName: string; ageDays: number; guardianName: string | null; guardianPhone: string;
      ward: number | null; dueDate: string; days: number; vaccines: { id: string; doseId: string; shortEn: string; shortNe: string }[];
      givenDate?: string | null;
    };
    const groups = { overdue: new Map<string, Card>(), due: new Map<string, Card>(), verify: new Map<string, Card>() };
    for (const d of doses) {
      const kind = d.status === 'given_by_parent' ? 'verify' : d.dueDate < today ? 'overdue' : 'due';
      const map = groups[kind];
      let card = map.get(d.childId);
      if (!card) {
        card = {
          childId: d.childId, childName: d.child.name, ageDays: daysBetween(d.child.dobAd, today),
          guardianName: d.child.guardianName, guardianPhone: d.child.guardianPhone, ward: d.child.ward,
          dueDate: toDateOnly(d.dueDate), days: daysBetween(today, d.dueDate), vaccines: [],
          givenDate: d.givenDate ? toDateOnly(d.givenDate) : null,
        };
        map.set(d.childId, card);
      }
      card.vaccines.push({ id: d.vaccineId, doseId: d.id, shortEn: d.vaccine.shortEn, shortNe: d.vaccine.shortNe });
    }
    const list = (k: keyof typeof groups) => [...groups[k].values()];
    const me = await prisma.user.findUniqueOrThrow({ where: { id: req.auth.id } });
    const givenToday = await prisma.dose.count({
      where: { child: { healthPostId: m.healthPostId }, status: 'verified', givenDate: today },
    });
    const pendingStaff = m.role === 'incharge'
      ? await prisma.staffMembership.count({ where: { healthPostId: m.healthPostId, status: 'pending' } })
      : 0;
    return {
      date: toDateOnly(today),
      staff: { name: me.name, role: m.role, ward: m.ward },
      healthPost: { id: m.healthPostId, name: m.healthPost.name, nameNe: m.healthPost.nameNe, joinCode: m.role === 'incharge' ? m.healthPost.joinCode : undefined },
      counts: { overdue: groups.overdue.size, due: groups.due.size, verify: groups.verify.size, givenToday, pendingStaff },
      overdue: list('overdue'),
      due: list('due'),
      verify: list('verify'),
    };
  });
}
