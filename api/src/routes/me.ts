import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../db.js';
import { parse } from '../lib/validate.js';

/** Everything the app needs after login to decide where to go. */
export async function serializeMe(userId: string) {
  const user = await prisma.user.findUniqueOrThrow({
    where: { id: userId },
    include: {
      memberships: { include: { healthPost: true }, orderBy: { createdAt: 'desc' } },
      _count: { select: { guardianships: true } },
    },
  });
  const pendingMatches = await prisma.child.count({
    where: { guardianPhone: user.phone, guardianships: { none: { userId } } },
  });
  return {
    id: user.id,
    phone: user.phone,
    name: user.name,
    role: user.role,
    language: user.language,
    childrenCount: user._count.guardianships,
    pendingChildMatches: pendingMatches,
    memberships: user.memberships.map((m) => ({
      id: m.id,
      role: m.role,
      status: m.status,
      healthPost: {
        id: m.healthPost.id,
        name: m.healthPost.name,
        nameNe: m.healthPost.nameNe,
        phone: m.healthPost.phone,
        status: m.healthPost.status,
        joinCode: m.role === 'incharge' ? m.healthPost.joinCode : undefined,
        municipality: m.healthPost.municipality,
        district: m.healthPost.district,
        ward: m.healthPost.ward,
      },
    })),
  };
}

export default async function meRoutes(app: FastifyInstance) {
  app.addHook('onRequest', app.authenticate);

  app.get('/me', async (req) => serializeMe(req.auth.id));

  app.patch('/me', async (req) => {
    const body = parse(
      z.object({ name: z.string().trim().min(1).max(80).optional(), language: z.enum(['en', 'ne']).optional() }),
      req.body,
    );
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
