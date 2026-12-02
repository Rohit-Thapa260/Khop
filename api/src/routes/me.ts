import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../db.js';
import { notFound } from '../lib/errors.js';
import { todayInNepal, toDateOnly } from '../lib/dates.js';
import { buildSchedule } from '../lib/schedule.js';
import { parse } from '../lib/validate.js';
import { dateOnly } from '../services/children.js';
import { fullPost, publicPost } from './healthPosts.js';

/**
 * Everything the app needs after login to decide where to go. Read from the database every time,
 * so a health post approval or suspension shows up on the next call (no stale token data).
 */
export async function serializeMe(userId: string) {
  const user = await prisma.user.findUniqueOrThrow({
    where: { id: userId },
    include: {
      memberships: { include: { healthPost: true }, orderBy: { createdAt: 'desc' }, take: 1 },
      preferredHealthPost: true,
      _count: { select: { guardianships: true } },
    },
  });
  const pendingMatches =
    user.role === 'parent'
      ? await prisma.child.count({ where: { guardianPhone: user.phone, guardianships: { none: { userId } } } })
      : 0;
  const m = user.memberships[0];
  return {
    id: user.id,
    phone: user.phone,
    email: user.email,
    name: user.name,
    role: user.role,
    status: user.status,
    language: user.language,
    relationship: user.relationship,
    mustChangePassword: user.mustChangePassword,
    preferredHealthPost: user.preferredHealthPost ? publicPost(user.preferredHealthPost) : null,
    childrenCount: user._count.guardianships,
    pendingChildMatches: pendingMatches,
    membership: m
      ? { role: m.role, title: m.title, status: m.status, ward: m.ward, healthPost: fullPost(m.healthPost) }
      : null,
  };
}

export async function publicVaccineRoutes(app: FastifyInstance) {
  // Registration step 5: the 18-dose plan for a birth date, with which doses are already due.
  app.get('/vaccines/plan', async (req) => {
    const { dob } = parse(z.object({ dob: dateOnly }), req.query);
    const vaccines = await prisma.vaccine.findMany({ orderBy: { sortOrder: 'asc' } });
    const today = todayInNepal();
    return {
      items: buildSchedule(dob, vaccines).map((p) => {
        const v = vaccines.find((x) => x.id === p.vaccineId)!;
        return {
          vaccineId: v.id, nameEn: v.nameEn, nameNe: v.nameNe, shortEn: v.shortEn, shortNe: v.shortNe,
          ageLabelEn: v.ageLabelEn, ageLabelNe: v.ageLabelNe, visit: v.visit,
          dueDate: toDateOnly(p.dueDate), isDue: p.dueDate <= today,
        };
      }),
    };
  });
}

export default async function meRoutes(app: FastifyInstance) {
  app.addHook('onRequest', app.authenticate);

  app.get('/me', async (req) => serializeMe(req.auth.id));

  app.patch('/me', async (req) => {
    const body = parse(
      z.object({
        name: z.string().trim().min(1).max(80).optional(),
        language: z.enum(['en', 'ne']).optional(),
        relationship: z.enum(['mother', 'father', 'guardian', 'other']).optional(),
        preferredHealthPostId: z.string().uuid().nullable().optional(),
      }),
      req.body,
    );
    if (req.auth.role !== 'parent') {
      delete body.relationship;
      delete body.preferredHealthPostId;
    }
    if (body.preferredHealthPostId) {
      const hp = await prisma.healthPost.findFirst({ where: { id: body.preferredHealthPostId, status: 'approved' } });
      if (!hp) throw notFound('Health post not found');
    }
    await prisma.user.update({ where: { id: req.auth.id }, data: body });
    return serializeMe(req.auth.id);
  });

  app.post('/devices', async (req) => {
    const { fcmToken, platform } = parse(
      z.object({ fcmToken: z.string().min(10).max(4096), platform: z.enum(['android', 'ios']).default('android') }),
      req.body,
    );
    // A token belongs to one device; if another account used this phone before, move it.
    await prisma.device.upsert({
      where: { fcmToken },
      create: { fcmToken, platform, userId: req.auth.id },
      update: { userId: req.auth.id, platform, lastSeenAt: new Date() },
    });
    return { ok: true };
  });
}
