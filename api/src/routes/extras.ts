import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../db.js';
import { adToBs, bsToAd, formatBsShort, toNepaliDigits, weekdayNe } from '../lib/bs.js';
import { addDays, parseDateOnly, todayInNepal, toDateOnly } from '../lib/dates.js';
import { badRequest, forbidden, notFound, tooMany } from '../lib/errors.js';
import { parse } from '../lib/validate.js';
import { requireStaff } from '../services/access.js';
import { notify } from '../services/notify.js';
import { sendSms } from '../sms/index.js';

/**
 * Stretch goals: chat between parents and their health post (P14, P15, H16, H17),
 * vaccination sessions (H12) and monthly reports (H13).
 */
export default async function extraRoutes(app: FastifyInstance) {
  app.addHook('onRequest', app.authenticate);

  // ---------------- Chat ----------------

  /** Health posts a parent may talk to: the posts of their children. */
  async function parentPostIds(userId: string) {
    const kids = await prisma.child.findMany({
      where: { guardianships: { some: { userId } }, healthPostId: { not: null } },
      select: { healthPostId: true },
    });
    return [...new Set(kids.map((k) => k.healthPostId!))];
  }

  /** Whether `parentUserId` is the guardian of a child registered at `healthPostId`. */
  async function isParentOfPost(parentUserId: string, healthPostId: string) {
    return (await prisma.child.count({ where: { healthPostId, guardianships: { some: { userId: parentUserId } } } })) > 0;
  }

  // P14: a parent's conversations (one per health post).
  app.get('/messages/threads', async (req) => {
    const postIds = await parentPostIds(req.auth.id);
    const posts = await prisma.healthPost.findMany({ where: { id: { in: postIds } } });
    const items = await Promise.all(
      posts.map(async (p) => {
        const last = await prisma.message.findFirst({
          where: { healthPostId: p.id, parentUserId: req.auth.id },
          orderBy: { createdAt: 'desc' },
          include: { sender: { select: { name: true } } },
        });
        const unread = await prisma.message.count({
          where: { healthPostId: p.id, parentUserId: req.auth.id, readAt: null, senderId: { not: req.auth.id } },
        });
        return {
          healthPostId: p.id, parentUserId: req.auth.id, title: p.name, titleNe: p.nameNe, phone: p.phone,
          lastMessage: last?.body ?? null, lastAt: last?.createdAt ?? null, lastSender: last?.sender.name ?? null, unread,
        };
      }),
    );
    items.sort((a, b) => (b.lastAt?.getTime() ?? 0) - (a.lastAt?.getTime() ?? 0));
    return { items };
  });

  // H16: staff inbox, one conversation per parent.
  app.get('/hp/messages/threads', async (req) => {
    const m = await requireStaff(req.auth);
    const grouped = await prisma.message.groupBy({
      by: ['parentUserId'],
      where: { healthPostId: m.healthPostId },
      _max: { createdAt: true },
    });
    const items = await Promise.all(
      grouped.map(async (g) => {
        const parent = await prisma.user.findUniqueOrThrow({ where: { id: g.parentUserId }, select: { id: true, name: true, phone: true } });
        const last = await prisma.message.findFirst({ where: { healthPostId: m.healthPostId, parentUserId: g.parentUserId }, orderBy: { createdAt: 'desc' } });
        const unread = await prisma.message.count({
          where: { healthPostId: m.healthPostId, parentUserId: g.parentUserId, readAt: null, senderId: g.parentUserId },
        });
        const kids = await prisma.child.findMany({
          where: { healthPostId: m.healthPostId, guardianships: { some: { userId: g.parentUserId } } },
          select: { name: true },
        });
        return {
          healthPostId: m.healthPostId, parentUserId: parent.id, title: parent.name ?? parent.phone, phone: parent.phone,
          children: kids.map((k) => k.name), lastMessage: last?.body ?? null, lastAt: last?.createdAt ?? null, unread,
        };
      }),
    );
    items.sort((a, b) => (b.lastAt?.getTime() ?? 0) - (a.lastAt?.getTime() ?? 0));
    return { items };
  });

  // H15 "Chat": find the guardian account of a child (if the parent uses the app).
  app.get('/hp/children/:id/chat', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const m = await requireStaff(req.auth);
    const child = await prisma.child.findFirst({ where: { id, healthPostId: m.healthPostId }, include: { guardianships: true } });
    if (!child) throw notFound('Child not found');
    const g = child.guardianships[0];
    if (!g) throw notFound('This parent does not use the Khop app yet. Send an SMS instead.');
    return { healthPostId: m.healthPostId, parentUserId: g.userId };
  });

  /** Checks access to a thread and returns the side the caller is on. */
  async function threadAccess(userId: string, healthPostId: string, parentUserId: string) {
    if (userId === parentUserId) {
      if (!(await parentPostIds(userId)).includes(healthPostId)) throw forbidden();
      return 'parent' as const;
    }
    const m = await prisma.staffMembership.findFirst({
      where: { userId, healthPostId, status: 'approved', healthPost: { status: 'approved' } },
    });
    if (!m || !(await isParentOfPost(parentUserId, healthPostId))) throw forbidden();
    return 'staff' as const;
  }

  // P15 / H17: messages in a thread (also marks the other side's messages as read).
  app.get('/messages', async (req) => {
    const q = parse(z.object({ healthPostId: z.string().uuid(), parentUserId: z.string().uuid() }), req.query);
    const side = await threadAccess(req.auth.id, q.healthPostId, q.parentUserId);
    const where = { healthPostId: q.healthPostId, parentUserId: q.parentUserId };
    await prisma.message.updateMany({
      where: { ...where, readAt: null, ...(side === 'parent' ? { senderId: { not: q.parentUserId } } : { senderId: q.parentUserId }) },
      data: { readAt: new Date() },
    });
    const rows = await prisma.message.findMany({
      where, orderBy: { createdAt: 'asc' }, take: 200, include: { sender: { select: { id: true, name: true } } },
    });
    const post = await prisma.healthPost.findUniqueOrThrow({ where: { id: q.healthPostId } });
    const parent = await prisma.user.findUniqueOrThrow({ where: { id: q.parentUserId }, select: { name: true, phone: true } });
    return {
      healthPost: { id: post.id, name: post.name, nameNe: post.nameNe, phone: post.phone },
      parent: { id: q.parentUserId, name: parent.name, phone: parent.phone },
      items: rows.map((r) => ({
        id: r.id, body: r.body, createdAt: r.createdAt, mine: r.senderId === req.auth.id,
        fromParent: r.senderId === q.parentUserId, senderName: r.sender.name,
      })),
    };
  });

  app.post('/messages', async (req) => {
    const b = parse(
      z.object({ healthPostId: z.string().uuid(), parentUserId: z.string().uuid(), body: z.string().trim().min(1).max(1000) }),
      req.body,
    );
    const side = await threadAccess(req.auth.id, b.healthPostId, b.parentUserId);
    const recent = await prisma.message.count({ where: { senderId: req.auth.id, createdAt: { gte: new Date(Date.now() - 60_000) } } });
    if (recent >= 20) throw tooMany('message_rate', 'You are sending messages too quickly.');
    const msg = await prisma.message.create({ data: { ...b, senderId: req.auth.id } });
    const me = await prisma.user.findUniqueOrThrow({ where: { id: req.auth.id } });
    const post = await prisma.healthPost.findUniqueOrThrow({ where: { id: b.healthPostId } });
    const preview = b.body.length > 90 ? `${b.body.slice(0, 87)}…` : b.body;
    if (side === 'staff') {
      await notify({
        userId: b.parentUserId, type: 'message',
        titleEn: `Message from ${post.name}`, titleNe: `${post.nameNe ?? post.name}बाट सन्देश`,
        bodyEn: preview, bodyNe: preview,
        data: { route: `/chat/${b.healthPostId}` },
      });
    } else {
      const staff = await prisma.staffMembership.findMany({ where: { healthPostId: b.healthPostId, status: 'approved' } });
      for (const s of staff) {
        await notify({
          userId: s.userId, type: 'message',
          titleEn: `Message from ${me.name ?? me.phone}`, titleNe: `${me.name ?? me.phone}बाट सन्देश`,
          bodyEn: preview, bodyNe: preview,
          data: { route: `/hp/chat/${b.parentUserId}` },
        });
      }
    }
    return { id: msg.id, createdAt: msg.createdAt };
  });

  // ---------------- Sessions (H12) ----------------

  /** Children of the post with an open dose due on or before `date` (they should come to the session). */
  async function expectedChildren(healthPostId: string, date: Date) {
    return prisma.child.findMany({
      where: {
        healthPostId,
        doses: { some: { status: { in: ['due', 'missed'] }, dueDate: { lte: date, gte: addDays(date, -120) } } },
      },
      include: { guardianships: true },
    });
  }

  app.get('/hp/sessions', async (req) => {
    const m = await requireStaff(req.auth);
    const today = todayInNepal();
    const rows = await prisma.vaccinationSession.findMany({
      where: { healthPostId: m.healthPostId, date: { gte: addDays(today, -60) } },
      orderBy: { date: 'asc' },
    });
    const items = await Promise.all(
      rows.map(async (s) => ({
        id: s.id, date: toDateOnly(s.date), startTime: s.startTime, endTime: s.endTime, place: s.place, notes: s.notes,
        expectedChildren: s.date >= today ? (await expectedChildren(m.healthPostId, s.date)).length : null,
      })),
    );
    return { items };
  });

  app.post('/hp/sessions', async (req) => {
    const m = await requireStaff(req.auth);
    const b = parse(
      z.object({
        date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).transform(parseDateOnly),
        startTime: z.string().regex(/^\d{2}:\d{2}$/),
        endTime: z.string().regex(/^\d{2}:\d{2}$/),
        place: z.string().trim().min(2).max(120),
        notes: z.string().trim().max(300).optional(),
      }),
      req.body,
    );
    if (b.date < todayInNepal()) throw badRequest('past_date', 'Choose today or a later date.');
    if (b.endTime <= b.startTime) throw badRequest('bad_time', 'The end time must be after the start time.');
    const s = await prisma.vaccinationSession.create({ data: { ...b, healthPostId: m.healthPostId } });
    return { id: s.id };
  });

  app.get('/hp/sessions/:id/children', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const m = await requireStaff(req.auth);
    const s = await prisma.vaccinationSession.findFirst({ where: { id, healthPostId: m.healthPostId } });
    if (!s) throw notFound();
    const kids = await expectedChildren(m.healthPostId, s.date);
    return { items: kids.map((k) => ({ id: k.id, name: k.name, guardianName: k.guardianName, guardianPhone: k.guardianPhone })) };
  });

  // "SMS all parents": SMS + in-app notification to guardians of expected children (once per session per day).
  app.post('/hp/sessions/:id/notify', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const m = await requireStaff(req.auth);
    const s = await prisma.vaccinationSession.findFirst({ where: { id, healthPostId: m.healthPostId } });
    if (!s) throw notFound();
    const already = await prisma.smsLog.count({ where: { kind: `session:${s.id}`, createdAt: { gte: new Date(Date.now() - 86_400_000) } } });
    if (already > 0) throw tooMany('already_notified', 'Parents were already notified about this session today.');
    const kids = await expectedChildren(m.healthPostId, s.date);
    const post = m.healthPost;
    const phones = new Set<string>();
    for (const k of kids) {
      const first = k.name.split(' ')[0];
      const ne = `खोप: ${post.nameNe ?? post.name}मा ${weekdayNe(s.date)} (${formatBsShort(s.date, 'ne')}) ${toNepaliDigits(s.startTime)}–${toNepaliDigits(s.endTime)} बजे खोप दिइन्छ। ${first}लाई खोप कार्डसहित ल्याउनुहोस्।`;
      if (!phones.has(k.guardianPhone)) {
        phones.add(k.guardianPhone);
        await sendSms(k.guardianPhone, ne, `session:${s.id}`);
      }
      for (const g of k.guardianships) {
        await notify({
          userId: g.userId, type: 'session',
          titleEn: `Vaccination session on ${formatBsShort(s.date, 'en')}`,
          titleNe: `${formatBsShort(s.date, 'ne')} मा खोप सत्र`,
          bodyEn: `${post.name}, ${s.startTime}–${s.endTime}. Please bring ${first} and the vaccine card.`,
          bodyNe: ne,
          data: { route: `/schedule/${k.id}` },
        });
      }
    }
    return { notified: phones.size };
  });

  // ---------------- Reports (H13) ----------------

  const GROUPS: [string, string, RegExp][] = [
    ['BCG', 'बीसीजी', /^BCG$/], ['OPV', 'ओपीभी', /^OPV/], ['Pentavalent', 'पेन्टाभ्यालेन्ट', /^PENTA/],
    ['PCV', 'पीसीभी', /^PCV/], ['Rota', 'रोटा', /^ROTA/], ['fIPV', 'एफआईपीभी', /^FIPV/],
    ['MR', 'एमआर', /^MR/], ['JE', 'जेई', /^JE$/], ['TCV', 'टीसीभी', /^TCV$/],
  ];

  app.get('/hp/reports', async (req) => {
    const m = await requireStaff(req.auth);
    const nowBs = adToBs(todayInNepal());
    const q = parse(
      z.object({ year: z.coerce.number().int().min(2070).max(2100).optional(), month: z.coerce.number().int().min(1).max(12).optional() }),
      req.query,
    );
    const year = q.year ?? nowBs.year;
    const month = q.month ?? nowBs.month;
    const start = bsToAd({ year, month, day: 1 });
    const end = month === 12 ? bsToAd({ year: year + 1, month: 1, day: 1 }) : bsToAd({ year, month: month + 1, day: 1 });
    const inPost = { child: { healthPostId: m.healthPostId } };
    const given = await prisma.dose.findMany({
      where: { ...inPost, status: 'verified', givenDate: { gte: start, lt: end } },
      select: { vaccineId: true, childId: true },
    });
    const byVaccine = GROUPS.map(([en, ne, re]) => ({ nameEn: en, nameNe: ne, count: given.filter((d) => re.test(d.vaccineId)).length }))
      .filter((g) => g.count > 0);
    // Completed: children whose last NIP dose (MR 2 / TCV) was given this month and who have all 18 verified.
    const finishers = [...new Set(given.filter((d) => d.vaccineId === 'MR2' || d.vaccineId === 'TCV').map((d) => d.childId))];
    let completed = 0;
    for (const id of finishers) {
      if ((await prisma.dose.count({ where: { childId: id, status: 'verified' } })) === 18) completed++;
    }
    const overdue = await prisma.child.count({
      where: { healthPostId: m.healthPostId, doses: { some: { status: { in: ['due', 'missed'] }, dueDate: { lt: todayInNepal() } } } },
    });
    const registered = await prisma.child.count({ where: { healthPostId: m.healthPostId, createdAt: { gte: start, lt: end } } });
    const penta1 = await prisma.dose.count({ where: { ...inPost, vaccineId: 'PENTA1', status: 'verified' } });
    const penta3 = await prisma.dose.count({ where: { ...inPost, vaccineId: 'PENTA3', status: 'verified' } });
    return {
      year, month, healthPost: { name: m.healthPost.name, nameNe: m.healthPost.nameNe, ward: m.healthPost.ward },
      dosesGiven: given.length, overdue, completed, childrenRegistered: registered,
      dropoutPercent: penta1 === 0 ? null : Math.round(((penta1 - penta3) / penta1) * 1000) / 10,
      byVaccine,
    };
  });
}
