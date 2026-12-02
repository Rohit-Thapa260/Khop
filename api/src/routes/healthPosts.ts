import type { FastifyInstance } from 'fastify';
import type { HealthPost } from '@prisma/client';
import { z } from 'zod';
import { prisma } from '../db.js';
import { randomJoinCode } from '../lib/crypto.js';
import { badRequest, conflict, forbidden, notFound } from '../lib/errors.js';
import { parse } from '../lib/validate.js';
import { todayInNepal, toDateOnly } from '../lib/dates.js';
import { requireAdmin } from '../plugins/auth.js';
import { requireInCharge } from '../services/access.js';
import { notify } from '../services/notify.js';

async function uniqueJoinCode() {
  for (let i = 0; i < 10; i++) {
    const code = randomJoinCode();
    if (!(await prisma.healthPost.findUnique({ where: { joinCode: code } }))) return code;
  }
  throw new Error('Could not generate a join code');
}

/** Distance in km between two coordinates (haversine). */
function distanceKm(a: { lat: number; lng: number }, b: { lat: number; lng: number }) {
  const R = 6371;
  const dLat = ((b.lat - a.lat) * Math.PI) / 180;
  const dLng = ((b.lng - a.lng) * Math.PI) / 180;
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos((a.lat * Math.PI) / 180) * Math.cos((b.lat * Math.PI) / 180) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}

const publicPost = (p: HealthPost) => ({
  id: p.id,
  name: p.name,
  nameNe: p.nameNe,
  postType: p.postType,
  ward: p.ward,
  municipality: p.municipality,
  district: p.district,
  phone: p.phone,
  latitude: p.latitude,
  longitude: p.longitude,
  vaccinationDays: p.vaccinationDays,
});

export default async function healthPostRoutes(app: FastifyInstance) {
  app.addHook('onRequest', app.authenticate);

  // R1: an in-charge registers a health post. It stays pending until an admin approves it.
  app.post('/health-posts', async (req) => {
    const body = parse(
      z.object({
        name: z.string().trim().min(3).max(120),
        inchargeName: z.string().trim().min(2).max(80),
        postType: z.string().trim().max(40).default('Health Post'),
        ward: z.coerce.number().int().min(1).max(40).optional(),
        municipality: z.string().trim().min(2).max(80),
        district: z.string().trim().min(2).max(60),
        province: z.string().trim().max(60).optional(),
        phone: z.string().trim().max(20).optional(),
        facilityCode: z.string().trim().max(30).optional(),
        latitude: z.number().min(26).max(31).optional(),
        longitude: z.number().min(80).max(89).optional(),
        vaccinationDays: z.string().trim().max(120).optional(),
      }),
      req.body,
    );
    const existing = await prisma.staffMembership.findFirst({
      where: { userId: req.auth.id, status: { in: ['pending', 'approved'] } },
    });
    if (existing) throw conflict('already_member', 'You already belong to a health post or have a pending request.');
    const { inchargeName, ...postData } = body;
    const post = await prisma.healthPost.create({
      data: {
        ...postData,
        joinCode: await uniqueJoinCode(),
        createdById: req.auth.id,
        // The in-charge membership is approved, but it only becomes active once the post is approved.
        memberships: { create: { userId: req.auth.id, role: 'incharge', status: 'approved', decidedAt: new Date() } },
      },
    });
    await prisma.user.update({ where: { id: req.auth.id }, data: { role: 'staff', name: inchargeName } });
    return { id: post.id, status: post.status, name: post.name };
  });

  // P12: approved health posts, the parent's own post first, then nearest first when a location is given.
  app.get('/health-posts', async (req) => {
    const q = parse(
      z.object({
        lat: z.coerce.number().optional(),
        lng: z.coerce.number().optional(),
        q: z.string().max(60).optional(),
      }),
      req.query,
    );
    const posts = await prisma.healthPost.findMany({
      where: {
        status: 'approved',
        ...(q.q
          ? {
              OR: [
                { name: { contains: q.q, mode: 'insensitive' } },
                { municipality: { contains: q.q, mode: 'insensitive' } },
              ],
            }
          : {}),
      },
      take: 200,
    });
    const mine = await prisma.child.findFirst({
      where: { guardianships: { some: { userId: req.auth.id } }, healthPostId: { not: null } },
      select: { healthPostId: true },
    });
    const sessions = await prisma.vaccinationSession.findMany({
      where: { healthPostId: { in: posts.map((p) => p.id) }, date: { gte: todayInNepal() } },
      orderBy: { date: 'asc' },
    });
    const items = posts.map((p) => ({
      ...publicPost(p),
      nextSession: (() => {
        const s = sessions.find((x) => x.healthPostId === p.id);
        return s ? { date: toDateOnly(s.date), startTime: s.startTime, endTime: s.endTime, place: s.place } : null;
      })(),
      isMine: p.id === mine?.healthPostId,
      distanceKm:
        q.lat != null && q.lng != null && p.latitude != null && p.longitude != null
          ? Math.round(distanceKm({ lat: q.lat, lng: q.lng }, { lat: p.latitude, lng: p.longitude }) * 10) / 10
          : null,
    }));
    items.sort(
      (a, b) =>
        Number(b.isMine) - Number(a.isMine) ||
        (a.distanceKm ?? 1e9) - (b.distanceKm ?? 1e9) ||
        a.name.localeCompare(b.name),
    );
    return { items };
  });

  // H4: shows the health post name while staff type the code (approved posts only).
  app.get('/health-posts/lookup', async (req) => {
    const { code } = parse(z.object({ code: z.string().trim().toUpperCase().regex(/^[A-Z0-9]{6}$/) }), req.query);
    const post = await prisma.healthPost.findUnique({ where: { joinCode: code } });
    if (!post || post.status !== 'approved') throw notFound('No approved health post has this code.');
    return { id: post.id, name: post.name, nameNe: post.nameNe, ward: post.ward, municipality: post.municipality };
  });

  // H4: staff join a health post with its code.
  app.post('/health-posts/join', async (req) => {
    const body = parse(
      z.object({
        code: z.string().trim().toUpperCase().regex(/^[A-Z0-9]{6}$/, 'Enter the 6-character code'),
        role: z.enum(['fchv', 'health_worker']).default('fchv'),
        name: z.string().trim().min(2).max(80),
        ward: z.coerce.number().int().min(1).max(40).optional(),
      }),
      req.body,
    );
    const post = await prisma.healthPost.findUnique({ where: { joinCode: body.code } });
    if (!post || post.status !== 'approved') {
      throw notFound('No approved health post has this code. Check it with your in-charge.');
    }
    const active = await prisma.staffMembership.findFirst({
      where: { userId: req.auth.id, status: { in: ['pending', 'approved'] } },
    });
    if (active) throw conflict('already_member', 'You already belong to a health post or have a pending request.');
    await prisma.user.update({ where: { id: req.auth.id }, data: { name: body.name, role: 'staff' } });
    const m = await prisma.staffMembership.upsert({
      where: { userId_healthPostId: { userId: req.auth.id, healthPostId: post.id } },
      create: { userId: req.auth.id, healthPostId: post.id, role: body.role, ward: body.ward },
      update: { role: body.role, ward: body.ward, status: 'pending', decidedAt: null, decidedById: null },
    });
    const incharges = await prisma.staffMembership.findMany({
      where: { healthPostId: post.id, role: 'incharge', status: 'approved' },
    });
    for (const ic of incharges) {
      await notify({
        userId: ic.userId,
        type: 'staff_request',
        titleEn: 'New staff request',
        titleNe: 'नयाँ कर्मचारी अनुरोध',
        bodyEn: `${body.name} asked to join ${post.name}.`,
        bodyNe: `${body.name}ले ${post.name}मा जोडिन अनुरोध गर्नुभयो।`,
        data: { route: '/hp/staff' },
      });
    }
    return { id: m.id, status: m.status, healthPost: { id: post.id, name: post.name } };
  });

  // H11: in-charge lists staff (pending requests first).
  app.get('/health-posts/:id/staff', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    await requireInCharge(req.auth, id);
    const rows = await prisma.staffMembership.findMany({
      where: { healthPostId: id },
      include: { user: { select: { id: true, name: true, phone: true } } },
      orderBy: [{ status: 'asc' }, { createdAt: 'desc' }],
    });
    return {
      items: rows.map((m) => ({
        id: m.id,
        role: m.role,
        status: m.status,
        ward: m.ward,
        createdAt: m.createdAt,
        user: m.user,
      })),
    };
  });

  app.post('/staff/:membershipId/:decision', async (req) => {
    const { membershipId, decision } = parse(
      z.object({ membershipId: z.string().uuid(), decision: z.enum(['approve', 'reject']) }),
      req.params,
    );
    const m = await prisma.staffMembership.findUnique({ where: { id: membershipId }, include: { healthPost: true } });
    if (!m) throw notFound();
    const me = await requireInCharge(req.auth, m.healthPostId);
    if (m.userId === me.userId) throw badRequest('self_decision', 'You cannot change your own membership.');
    const approve = decision === 'approve';
    const status = approve ? 'approved' : 'rejected';
    await prisma.staffMembership.update({
      where: { id: m.id },
      data: { status, decidedById: req.auth.id, decidedAt: new Date() },
    });
    await notify({
      userId: m.userId,
      type: approve ? 'staff_approved' : 'staff_rejected',
      titleEn: approve ? 'You can now use Khop' : 'Join request declined',
      titleNe: approve ? 'अब तपाईं खोप प्रयोग गर्न सक्नुहुन्छ' : 'जोडिने अनुरोध अस्वीकार भयो',
      bodyEn: approve ? `${m.healthPost.name} approved your request.` : `${m.healthPost.name} declined your request.`,
      bodyNe: approve
        ? `${m.healthPost.name}ले तपाईंको अनुरोध स्वीकार गर्यो।`
        : `${m.healthPost.name}ले तपाईंको अनुरोध अस्वीकार गर्यो।`,
      data: { route: approve ? '/hp' : '/hp/join' },
    });
    return { ok: true, status };
  });

  // Admin approval of health posts (R2 -> R3).
  app.get('/admin/health-posts', async (req) => {
    requireAdmin(req);
    const { status } = parse(
      z.object({ status: z.enum(['pending', 'approved', 'rejected']).default('pending') }),
      req.query,
    );
    const items = await prisma.healthPost.findMany({
      where: { status },
      include: { createdBy: { select: { name: true, phone: true } } },
      orderBy: { createdAt: 'asc' },
    });
    return { items };
  });

  app.post('/admin/health-posts/:id/:decision', async (req) => {
    requireAdmin(req);
    const { id, decision } = parse(
      z.object({ id: z.string().uuid(), decision: z.enum(['approve', 'reject']) }),
      req.params,
    );
    const { reason } = parse(z.object({ reason: z.string().max(300).optional() }), req.body);
    const post = await prisma.healthPost.findUnique({ where: { id } });
    if (!post) throw notFound();
    if (post.status !== 'pending') throw conflict('already_decided', 'This health post was already reviewed.');
    const approve = decision === 'approve';
    // Post, in-charge membership and in-charge role change together or not at all.
    const updated = await prisma.$transaction(async (tx) => {
      const p = await tx.healthPost.update({
        where: { id },
        data: approve
          ? { status: 'approved', approvedAt: new Date(), rejectionReason: null }
          : { status: 'rejected', rejectionReason: reason },
      });
      if (approve) {
        await tx.staffMembership.updateMany({
          where: { healthPostId: id, userId: post.createdById },
          data: { status: 'approved', role: 'incharge', decidedById: req.auth.id, decidedAt: new Date() },
        });
        await tx.user.update({ where: { id: post.createdById }, data: { role: 'staff' } });
      }
      return p;
    });
    await notify({
      userId: post.createdById,
      type: approve ? 'hp_approved' : 'hp_rejected',
      titleEn: approve ? 'Your health post is approved' : 'Health post registration declined',
      titleNe: approve ? 'तपाईंको स्वास्थ्य चौकी स्वीकृत भयो' : 'स्वास्थ्य चौकी दर्ता अस्वीकार भयो',
      bodyEn: approve
        ? `${post.name} is live. Share code ${post.joinCode} with your staff.`
        : reason ?? 'Contact support for details.',
      bodyNe: approve
        ? `${post.name} सुरु भयो। कोड ${post.joinCode} आफ्ना कर्मचारीसँग साझा गर्नुहोस्।`
        : reason ?? 'विवरणका लागि सम्पर्क गर्नुहोस्।',
      data: { route: approve ? '/hp/registered' : '/hp/register' },
    });
    return { id: updated.id, status: updated.status };
  });

  // Members read their own post (R2/R3/H5); anyone signed in can read an approved post.
  app.get('/health-posts/:id', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const m = await prisma.staffMembership.findUnique({
      where: { userId_healthPostId: { userId: req.auth.id, healthPostId: id } },
    });
    const post = await prisma.healthPost.findUnique({
      where: { id },
      include: { _count: { select: { children: true, memberships: { where: { status: 'approved' } } } } },
    });
    if (!post) throw notFound();
    if (!m && post.status !== 'approved') throw forbidden();
    const member = m?.status === 'approved';
    return {
      ...publicPost(post),
      status: post.status,
      joinCode: member && m?.role === 'incharge' ? post.joinCode : undefined,
      childrenCount: member ? post._count.children : undefined,
      staffCount: member ? post._count.memberships : undefined,
    };
  });
}
