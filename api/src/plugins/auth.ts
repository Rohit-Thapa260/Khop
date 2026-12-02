import fjwt from '@fastify/jwt';
import type { FastifyInstance, FastifyRequest } from 'fastify';
import type { UserRole } from '@prisma/client';
import fp from './fp.js';
import { config } from '../config.js';
import { prisma } from '../db.js';
import { forbidden, HttpError, unauthorized } from '../lib/errors.js';

/** The signed-in user as loaded from the database on this request (never from the token). */
export type AuthUser = { id: string; role: UserRole; mustChangePassword: boolean };

type AccessPayload = { sub: string; role: UserRole; typ: 'access' };
type VerifyPayload = { phone: string; purpose: 'register' | 'reset_password'; typ: 'verify' };

declare module '@fastify/jwt' {
  interface FastifyJWT {
    payload: AccessPayload | VerifyPayload;
    user: AccessPayload;
  }
}

declare module 'fastify' {
  interface FastifyRequest {
    auth: AuthUser;
  }
  interface FastifyInstance {
    authenticate: (req: FastifyRequest) => Promise<void>;
    /** Like authenticate, but a request without a token is fine (req.auth stays null). */
    authenticateOptional: (req: FastifyRequest) => Promise<void>;
  }
}

/** Routes a worker may call before replacing their temporary password. */
const ALLOWED_BEFORE_PASSWORD_CHANGE = new Set(['/me', '/auth/password/change', '/auth/logout', '/devices']);

const expired = () => unauthorized('Your session has expired. Please log in again.');

export default fp(async (app: FastifyInstance) => {
  await app.register(fjwt, { secret: config.JWT_SECRET, sign: { expiresIn: config.accessTokenTtlSec } });
  app.decorateRequest('auth', null as unknown as AuthUser);

  const load = async (req: FastifyRequest) => {
    let payload: AccessPayload;
    try {
      payload = await req.jwtVerify<AccessPayload>();
    } catch {
      throw expired();
    }
    // Only access tokens open the API (a phone-verification token must not).
    if (payload.typ !== 'access') throw expired();
    // The token only says who you are. Role and status come from the database on every request,
    // so an approval, suspension or deactivation applies immediately.
    const user = await prisma.user.findUnique({
      where: { id: payload.sub },
      select: { id: true, role: true, status: true, mustChangePassword: true },
    });
    if (!user) throw expired();
    if (user.status !== 'active') {
      throw new HttpError(403, 'account_disabled', 'This account has been deactivated. Contact your health post in-charge.');
    }
    req.auth = { id: user.id, role: user.role, mustChangePassword: user.mustChangePassword };
    const path = req.routeOptions.url ?? req.url.split('?')[0];
    if (user.mustChangePassword && !ALLOWED_BEFORE_PASSWORD_CHANGE.has(path)) {
      throw new HttpError(403, 'password_change_required', 'Set a new password before you continue.');
    }
  };

  app.decorate('authenticate', load);
  app.decorate('authenticateOptional', async (req: FastifyRequest) => {
    if (req.headers.authorization) await load(req);
  });
});

export function requireAdmin(req: FastifyRequest) {
  if (req.auth?.role !== 'admin') throw forbidden('Only the Khop admin can do this');
}

export function requireParent(req: FastifyRequest) {
  if (req.auth?.role !== 'parent') throw forbidden('Only parents and guardians can do this');
}

/** Short-lived proof that a phone number was verified by OTP (registration or password reset). */
export function signVerification(app: FastifyInstance, phone: string, purpose: VerifyPayload['purpose']) {
  return app.jwt.sign({ phone, purpose, typ: 'verify' }, { expiresIn: config.verificationTokenTtlSec });
}

export function readVerification(app: FastifyInstance, token: string, purpose: VerifyPayload['purpose']) {
  try {
    const p = app.jwt.verify<VerifyPayload>(token);
    if (p.typ !== 'verify' || p.purpose !== purpose) throw new Error('wrong token');
    return p.phone;
  } catch {
    throw new HttpError(401, 'verification_expired', 'Your phone verification has expired. Verify your number again.');
  }
}
