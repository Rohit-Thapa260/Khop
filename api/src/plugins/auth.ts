import fjwt from '@fastify/jwt';
import type { FastifyInstance, FastifyRequest } from 'fastify';
import fp from './fp.js';
import { config } from '../config.js';
import { prisma } from '../db.js';
import { forbidden, unauthorized } from '../lib/errors.js';

export type AuthUser = { id: string; role: 'parent' | 'staff' | 'admin' };

declare module '@fastify/jwt' {
  interface FastifyJWT {
    payload: { sub: string; role: AuthUser['role'] };
    user: { sub: string; role: AuthUser['role'] };
  }
}

declare module 'fastify' {
  interface FastifyRequest {
    auth: AuthUser;
  }
  interface FastifyInstance {
    authenticate: (req: FastifyRequest) => Promise<void>;
  }
}

export default fp(async (app: FastifyInstance) => {
  await app.register(fjwt, { secret: config.JWT_SECRET, sign: { expiresIn: config.accessTokenTtlSec } });
  app.decorateRequest('auth', null as unknown as AuthUser);
  app.decorate('authenticate', async (req: FastifyRequest) => {
    try {
      const payload = await req.jwtVerify<{ sub: string; role: AuthUser['role'] }>();
      req.auth = { id: payload.sub, role: payload.role };
    } catch {
      throw unauthorized('Your session has expired. Please log in again.');
    }
    // Never trust the role in the token: a role or approval change must apply on the next request.
    const user = await prisma.user.findUnique({ where: { id: req.auth.id }, select: { role: true } });
    if (!user) throw unauthorized('Your session has expired. Please log in again.');
    req.auth.role = user.role;
  });
});

export function requireAdmin(req: FastifyRequest) {
  if (req.auth.role !== 'admin') throw forbidden();
}
