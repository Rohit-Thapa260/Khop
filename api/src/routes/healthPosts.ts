import type { FastifyInstance } from 'fastify';
import type { HealthPost, User } from '@prisma/client';
import { z } from 'zod';
import { prisma } from '../db.js';
import { badRequest, conflict, forbidden, notFound } from '../lib/errors.js';
import { hashPassword, tempPassword } from '../lib/password.js';
import { maskPhone, phoneSchema } from '../lib/phone.js';
import { parse } from '../lib/validate.js';
import { todayInNepal, toDateOnly } from '../lib/dates.js';
import { requireAdmin } from '../plugins/auth.js';
import { requireInCharge } from '../services/access.js';
import { notify, notifyAdmins } from '../services/notify.js';
import { revokeAllForUser } from '../services/tokens.js';
import { sendSms } from '../sms/index.js';
import { healthPostDecisionSms, tempPasswordSms } from '../sms/templates.js';

/** Fields of a health post registration (R1) and of a resubmission after a rejection. */
export const healthPostFieldsSchema = z.object({
  name: z.string().trim().min(3, 'Enter the health post name').max(120),
  nameNe: z.string().trim().max(120).optional(),
  type: z.enum(['health_post', 'phc', 'hospital', 'urban_clinic']),
  province: z.string().trim().min(2, 'Choose the province').max(60),
  district: z.string().trim().min(2, 'Choose the district').max(60),
  municipality: z.string().trim().min(2, 'Enter the municipality').max(80),
  ward: z.coerce.number().int().min(1, 'Ward 1 to 40').max(40, 'Ward 1 to 40'),
  address: z.string().trim().min(2, 'Enter the address').max(160),
  phone: z.string().trim().regex(/^0?\d{6,10}$|^9[678]\d{8}$/, 'Enter a landline or mobile number').max(20),
  facilityCode: z.string().trim().max(30).optional(),
  vaccinationDays: z.string().trim().max(120).optional(),
  latitude: z.number().min(26).max(31).optional(),
  longitude: z.number().min(80).max(89).optional(),
});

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

const TYPE_LABEL: Record<HealthPost['type'], string> = {
  health_post: 'Health Post', phc: 'Primary Health Care Centre', hospital: 'Hospital', urban_clinic: 'Urban Health Clinic',
};

export const publicPost = (p: HealthPost) => ({
  id: p.id,
  name: p.name,
  nameNe: p.nameNe,
  type: p.type,
  postType: TYPE_LABEL[p.type],
  ward: p.ward,
  municipality: p.municipality,
  district: p.district,
  province: p.province,
  address: p.address,
  phone: p.phone,
  latitude: p.latitude,
  longitude: p.longitude,
  vaccinationDays: p.vaccinationDays,
});

/** Everything the admin (and the in-charge, for their own post) can see. */
export const fullPost = (p: HealthPost) => ({
  ...publicPost(p),
  facilityCode: p.facilityCode,
  status: p.status,
  rejectionReason: p.rejectionReason,
  approvedAt: p.approvedAt,
  suspendedAt: p.suspendedAt,
  createdAt: p.createdAt,
  updatedAt: p.updatedAt,
});

const staffRow = (m: { role: string; title: string | null; status: string; ward: number | null; createdAt: Date; user: Pick<User, 'id' | 'name' | 'phone' | 'mustChangePassword'> }) => ({
  userId: m.user.id,
  name: m.user.name,
  phone: m.user.phone,
  role: m.role,
  title: m.title,
  status: m.status,
  ward: m.ward,
  mustChangePassword: m.user.mustChangePassword,
  addedAt: m.createdAt,
});

const staffUserSelect = { id: true, name: true, phone: true, mustChangePassword: true } as const;

/** Public: approved health posts only (used by parent registration and P12). */
export async function publicHealthPostRoutes(app: FastifyInstance) {
  app.get('/health-posts', { onRequest: app.authenticateOptional }, async (req) => {
    const q = parse(
      z.object({
        status: z.literal('approved').optional(), // only approved posts are ever listed publicly
        district: z.string().trim().max(60).optional(),
        municipality: z.string().trim().max(80).optional(),
        q: z.string().trim().max(60).optional(),
        lat: z.coerce.number().optional(),
        lng: z.coerce.number().optional(),
      }),
      req.query,
    );
    const posts = await prisma.healthPost.findMany({
      where: {
        status: 'approved',
        ...(q.district ? { district: { equals: q.district, mode: 'insensitive' } } : {}),
        ...(q.municipality ? { municipality: { contains: q.municipality, mode: 'insensitive' } } : {}),
        ...(q.q
          ? {
              OR: [
                { name: { contains: q.q, mode: 'insensitive' } },
                { nameNe: { contains: q.q, mode: 'insensitive' } },
                { municipality: { contains: q.q, mode: 'insensitive' } },
                { address: { contains: q.q, mode: 'insensitive' } },
              ],
            }
          : {}),
      },
      orderBy: [{ district: 'asc' }, { municipality: 'asc' }, { ward: 'asc' }],
      take: 300,
    });
    // Signed-in parents see their own post first.
    let mineId: string | null = null;
    if (req.auth?.role === 'parent') {
      const me = await prisma.user.findUnique({ where: { id: req.auth.id }, select: { preferredHealthPostId: true } });
      mineId = me?.preferredHealthPostId ?? null;
      if (!mineId) {
        const c = await prisma.child.findFirst({
          where: { guardianships: { some: { userId: req.auth.id } }, healthPostId: { not: null } },
          select: { healthPostId: true },
        });
        mineId = c?.healthPostId ?? null;
      }
    }
    const sessions = await prisma.vaccinationSession.findMany({
      where: { healthPostId: { in: posts.map((p) => p.id) }, date: { gte: todayInNepal() } },
      orderBy: { date: 'asc' },
    });
    const items = posts.map((p) => {
      const s = sessions.find((x) => x.healthPostId === p.id);
      return {
        ...publicPost(p),
        nextSession: s ? { date: toDateOnly(s.date), startTime: s.startTime, endTime: s.endTime, place: s.place } : null,
        isMine: p.id === mineId,
        distanceKm:
          q.lat != null && q.lng != null && p.latitude != null && p.longitude != null
            ? Math.round(distanceKm({ lat: q.lat, lng: q.lng }, { lat: p.latitude, lng: p.longitude }) * 10) / 10
            : null,
      };
    });
    items.sort((a, b) => Number(b.isMine) - Number(a.isMine) || (a.distanceKm ?? 1e9) - (b.distanceKm ?? 1e9));
    // Filter options for the registration screen.
    const districts = [...new Set(posts.map((p) => p.district))].sort();
    return { items, districts };
  });
}

export default async function healthPostRoutes(app: FastifyInstance) {
  app.addHook('onRequest', app.authenticate);

  // Own post (any status) for its staff; approved posts for everyone signed in.
  app.get('/health-posts/:id', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const post = await prisma.healthPost.findUnique({
      where: { id },
      include: { _count: { select: { children: true, memberships: { where: { status: 'active' } } } } },
    });
    if (!post) throw notFound();
    const m = await prisma.staffMembership.findUnique({ where: { userId_healthPostId: { userId: req.auth.id, healthPostId: id } } });
    if (!m && req.auth.role !== 'admin') {
      if (post.status !== 'approved') throw notFound();
      return publicPost(post);
    }
    return { ...fullPost(post), childrenCount: post._count.children, staffCount: post._count.memberships };
  });

  // After a rejection the in-charge edits the details and sends them again (back to pending).
  app.put('/health-posts/:id', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const body = parse(healthPostFieldsSchema, req.body);
    const m = await prisma.staffMembership.findUnique({
      where: { userId_healthPostId: { userId: req.auth.id, healthPostId: id } },
      include: { healthPost: true, user: true },
    });
    if (!m || m.role !== 'in_charge' || req.auth.role !== 'in_charge') throw forbidden('Only the in-charge can edit this health post.');
    const resubmit = m.healthPost.status === 'rejected' || m.healthPost.status === 'pending';
    if (!resubmit && m.healthPost.status !== 'approved') throw conflict('not_editable', 'This health post cannot be edited now.');
    const post = await prisma.healthPost.update({
      where: { id },
      data: { ...body, ...(resubmit ? { status: 'pending', rejectionReason: null } : {}) },
    });
    if (m.healthPost.status === 'rejected') {
      await notifyAdmins({
        type: 'hp_submitted',
        titleEn: 'Health post sent again for review', titleNe: 'स्वास्थ्य चौकी फेरि समीक्षाका लागि पठाइयो',
        bodyEn: `${post.name}, ${post.district} (${m.user.name ?? ''})`,
        bodyNe: `${post.name}, ${post.district} (${m.user.name ?? ''})`,
        data: { route: `/admin/posts/${post.id}` },
      });
    }
    return fullPost(post);
  });

  // ---------- Staff (in-charge only, own health post) ----------

  app.get('/health-posts/:id/staff', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    await requireInCharge(req.auth, id);
    const rows = await prisma.staffMembership.findMany({
      where: { healthPostId: id },
      include: { user: { select: staffUserSelect } },
      orderBy: [{ role: 'asc' }, { status: 'asc' }, { createdAt: 'asc' }],
    });
    return { items: rows.map(staffRow) };
  });

  // Add worker: only the in-charge creates worker accounts (no self-registration).
  app.post('/health-posts/:id/staff', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const me = await requireInCharge(req.auth, id);
    const body = parse(
      z.object({
        name: z.string().trim().min(2, 'Enter the full name').max(80),
        phone: phoneSchema,
        title: z.enum(['fchv', 'health_worker']),
        ward: z.coerce.number().int().min(1).max(40).optional(),
        sendSms: z.boolean().default(false),
        language: z.enum(['en', 'ne']).default('ne'),
      }),
      req.body,
    );
    if (await prisma.user.findUnique({ where: { phone: body.phone } })) {
      throw conflict('phone_registered', 'This phone number already has a Khop account. Use a different number.');
    }
    const password = tempPassword();
    const row = await prisma.$transaction(async (tx) => {
      const u = await tx.user.create({
        data: {
          phone: body.phone, name: body.name, role: 'worker', language: body.language,
          passwordHash: await hashPassword(password), mustChangePassword: true, reminderSetting: { create: {} },
        },
      });
      return tx.staffMembership.create({
        data: { userId: u.id, healthPostId: id, role: 'worker', title: body.title, ward: body.ward, status: 'active', addedById: req.auth.id },
        include: { user: { select: staffUserSelect } },
      });
    });
    if (body.sendSms) {
      await sendSms(body.phone, tempPasswordSms({ lang: body.language, post: me.healthPost.name, phone: body.phone, password, isNew: true }), 'temp_password');
    }
    return { worker: staffRow(row), tempPassword: password, smsSent: body.sendSms };
  });

  app.patch('/health-posts/:id/staff/:userId', async (req) => {
    const { id, userId } = parse(z.object({ id: z.string().uuid(), userId: z.string().uuid() }), req.params);
    const me = await requireInCharge(req.auth, id);
    const body = parse(
      z.object({
        action: z.enum(['deactivate', 'reactivate', 'reset_password', 'update']),
        title: z.enum(['fchv', 'health_worker']).optional(),
        ward: z.coerce.number().int().min(1).max(40).nullable().optional(),
        sendSms: z.boolean().default(false),
      }),
      req.body,
    );
    if (userId === req.auth.id) throw badRequest('self_change', 'You cannot change your own account here.');
    const m = await prisma.staffMembership.findUnique({
      where: { userId_healthPostId: { userId, healthPostId: id } },
      include: { user: true },
    });
    if (!m || m.role !== 'worker') throw notFound('Worker not found');
    let password: string | undefined;
    switch (body.action) {
      case 'deactivate':
        await prisma.staffMembership.update({ where: { id: m.id }, data: { status: 'disabled' } });
        await revokeAllForUser(userId); // logged out on every device
        break;
      case 'reactivate':
        await prisma.staffMembership.update({ where: { id: m.id }, data: { status: 'active' } });
        break;
      case 'reset_password':
        password = tempPassword();
        await prisma.user.update({
          where: { id: userId },
          data: { passwordHash: await hashPassword(password), mustChangePassword: true, failedLoginCount: 0, lockedUntil: null },
        });
        await revokeAllForUser(userId);
        if (body.sendSms) {
          await sendSms(m.user.phone, tempPasswordSms({ lang: m.user.language, post: me.healthPost.name, phone: m.user.phone, password, isNew: false }), 'temp_password');
        }
        break;
      case 'update':
        await prisma.staffMembership.update({
          where: { id: m.id },
          data: { ...(body.title ? { title: body.title } : {}), ...(body.ward !== undefined ? { ward: body.ward } : {}) },
        });
        break;
    }
    const row = await prisma.staffMembership.findUniqueOrThrow({ where: { id: m.id }, include: { user: { select: staffUserSelect } } });
    return { worker: staffRow(row), tempPassword: password, smsSent: !!password && body.sendSms };
  });

  // ---------- Admin ----------

  app.get('/admin/health-posts', async (req) => {
    requireAdmin(req);
    const { status } = parse(
      z.object({ status: z.enum(['pending', 'approved', 'rejected', 'suspended']).default('pending') }),
      req.query,
    );
    const [items, groups] = await Promise.all([
      prisma.healthPost.findMany({
        where: { status },
        include: { createdBy: { select: { id: true, name: true, phone: true } } },
        orderBy: status === 'pending' ? { updatedAt: 'asc' } : { updatedAt: 'desc' },
      }),
      prisma.healthPost.groupBy({ by: ['status'], _count: { _all: true } }),
    ]);
    const counts = { pending: 0, approved: 0, rejected: 0, suspended: 0 };
    for (const g of groups) counts[g.status] = g._count._all;
    return {
      counts,
      items: items.map((p) => ({ ...fullPost(p), inCharge: p.createdBy })),
    };
  });

  app.get('/admin/health-posts/:id', async (req) => {
    requireAdmin(req);
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const p = await prisma.healthPost.findUnique({
      where: { id },
      include: {
        approvedBy: { select: { name: true } },
        memberships: { where: { role: 'in_charge' }, include: { user: { select: { id: true, name: true, phone: true, status: true } } } },
        _count: { select: { children: true, memberships: true } },
      },
    });
    if (!p) throw notFound();
    const inCharge = p.memberships[0]?.user ?? (await prisma.user.findUnique({ where: { id: p.createdById }, select: { id: true, name: true, phone: true, status: true } }));
    return {
      ...fullPost(p),
      approvedBy: p.approvedBy?.name ?? null,
      inCharge,
      childrenCount: p._count.children,
      staffCount: p._count.memberships,
    };
  });

  /** Push + in-app notification + SMS to the in-charge about the admin's decision. */
  async function tellInCharge(post: HealthPost, decision: 'approved' | 'rejected' | 'suspended', reason?: string | null) {
    const ic = await prisma.user.findUnique({ where: { id: post.createdById } });
    if (!ic) return;
    const t = {
      approved: { en: 'Your health post is approved', ne: 'तपाईंको स्वास्थ्य चौकी स्वीकृत भयो', bEn: `${post.name} is live on Khop. Add your workers from Staff.`, bNe: `${post.name} खोपमा सुरु भयो। कर्मचारी खण्डबाट कार्यकर्ता थप्नुहोस्।`, route: '/hp' },
      rejected: { en: 'Health post registration not approved', ne: 'स्वास्थ्य चौकी दर्ता स्वीकृत भएन', bEn: `Reason: ${reason}`, bNe: `कारण: ${reason}`, route: '/hp/pending' },
      suspended: { en: 'Your health post was suspended', ne: 'तपाईंको स्वास्थ्य चौकी निलम्बन गरियो', bEn: reason ?? 'Contact Khop support.', bNe: reason ?? 'खोप सहयोगमा सम्पर्क गर्नुहोस्।', route: '/hp/pending' },
    }[decision];
    await notify({
      userId: ic.id, type: `hp_${decision}`, titleEn: t.en, titleNe: t.ne, bodyEn: t.bEn, bodyNe: t.bNe,
      data: { route: t.route, healthPostId: post.id },
    });
    await sendSms(ic.phone, healthPostDecisionSms({ lang: ic.language, post: post.name, decision, reason }), `hp_${decision}`, ic.id);
  }

  // Approve: post, in-charge membership and in-charge user change in ONE transaction (the v1 bug).
  app.post('/admin/health-posts/:id/approve', async (req) => {
    requireAdmin(req);
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const post = await prisma.healthPost.findUnique({ where: { id } });
    if (!post) throw notFound();
    if (post.status === 'approved') throw conflict('already_decided', 'This health post is already approved.');
    if (post.status === 'rejected') throw conflict('already_decided', 'Wait for the in-charge to send the corrected details.');
    const updated = await prisma.$transaction(async (tx) => {
      const p = await tx.healthPost.update({
        where: { id },
        data: { status: 'approved', approvedAt: new Date(), approvedById: req.auth.id, rejectionReason: null, suspendedAt: null },
      });
      await tx.staffMembership.upsert({
        where: { userId_healthPostId: { userId: post.createdById, healthPostId: id } },
        create: { userId: post.createdById, healthPostId: id, role: 'in_charge', status: 'active' },
        update: { role: 'in_charge', status: 'active' },
      });
      await tx.user.update({ where: { id: post.createdById }, data: { role: 'in_charge', status: 'active' } });
      return p;
    });
    await tellInCharge(updated, 'approved');
    return { id: updated.id, status: updated.status };
  });

  app.post('/admin/health-posts/:id/reject', async (req) => {
    requireAdmin(req);
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const { reason } = parse(z.object({ reason: z.string().trim().min(3, 'Give a reason for the in-charge').max(300) }), req.body);
    const post = await prisma.healthPost.findUnique({ where: { id } });
    if (!post) throw notFound();
    if (post.status !== 'pending') throw conflict('already_decided', 'Only a pending health post can be rejected.');
    const updated = await prisma.healthPost.update({ where: { id }, data: { status: 'rejected', rejectionReason: reason } });
    await tellInCharge(updated, 'rejected', reason);
    return { id: updated.id, status: updated.status };
  });

  // Suspend: staff are blocked at login and on every route; they are logged out everywhere.
  app.post('/admin/health-posts/:id/suspend', async (req) => {
    requireAdmin(req);
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const { reason } = parse(z.object({ reason: z.string().trim().max(300).optional() }), req.body ?? {});
    const post = await prisma.healthPost.findUnique({ where: { id }, include: { memberships: { select: { userId: true } } } });
    if (!post) throw notFound();
    if (post.status !== 'approved') throw conflict('not_approved', 'Only an approved health post can be suspended.');
    const updated = await prisma.healthPost.update({
      where: { id },
      data: { status: 'suspended', suspendedAt: new Date(), rejectionReason: reason ?? null },
    });
    await revokeAllForUser(post.memberships.map((m) => m.userId));
    await tellInCharge(updated, 'suspended', reason);
    return { id: updated.id, status: updated.status };
  });

  // Admin resets an in-charge's password (temporary password, must change at next login).
  app.post('/admin/users/:userId/reset-password', async (req) => {
    requireAdmin(req);
    const { userId } = parse(z.object({ userId: z.string().uuid() }), req.params);
    const { sendSms: send } = parse(z.object({ sendSms: z.boolean().default(false) }), req.body ?? {});
    const user = await prisma.user.findUnique({ where: { id: userId } });
    if (!user || user.role !== 'in_charge') throw notFound('In-charge not found');
    const password = tempPassword();
    await prisma.user.update({
      where: { id: userId },
      data: { passwordHash: await hashPassword(password), mustChangePassword: true, failedLoginCount: 0, lockedUntil: null },
    });
    await revokeAllForUser(userId);
    if (send) {
      await sendSms(user.phone, tempPasswordSms({ lang: user.language, post: 'Khop', phone: user.phone, password, isNew: false }), 'temp_password', user.id);
    }
    return { tempPassword: password, phone: maskPhone(user.phone), smsSent: send };
  });
}
