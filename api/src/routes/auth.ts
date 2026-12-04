import type { FastifyInstance } from 'fastify';
import type { User } from '@prisma/client';
import { z } from 'zod';
import { config } from '../config.js';
import { prisma } from '../db.js';
import { hmac, randomOtp, safeEqualHex } from '../lib/crypto.js';
import { badRequest, conflict, HttpError, notFound, tooMany, unauthorized } from '../lib/errors.js';
import { normalizePhone, phoneSchema } from '../lib/phone.js';
import { burnTime, hashPassword, passwordSchema, verifyPassword } from '../lib/password.js';
import { parse } from '../lib/validate.js';
import { hitLimit } from '../lib/ipLimit.js';
import { readVerification, signVerification } from '../plugins/auth.js';
import { membershipOf, staffBlock } from '../services/access.js';
import { createChildForParent, newChildSchema } from '../services/children.js';
import { notifyAdmins } from '../services/notify.js';
import { issueTokens, revokeAllForUser, revokeRefresh, rotateRefresh } from '../services/tokens.js';
import { sendSms } from '../sms/index.js';
import { otpSms } from '../sms/templates.js';
import { serializeMe } from './me.js';
import { healthPostFieldsSchema } from './healthPosts.js';

const hashOtp = (phone: string, code: string) => hmac(config.OTP_PEPPER, `${phone}:${code}`);
const purposeSchema = z.enum(['register', 'reset_password']);
const langSchema = z.enum(['en', 'ne']);

type Portal = 'parent' | 'health_post' | 'admin';
const portalOf = (role: User['role']): Portal =>
  role === 'parent' ? 'parent' : role === 'admin' ? 'admin' : 'health_post';

const WRONG_PORTAL: Record<Portal, string> = {
  parent: 'This is a parent account. Use Parent login.',
  health_post: 'This is a health post account. Use Health post login.',
  admin: 'This is the admin account. Use Admin login.',
};

/**
 * Password check with lockout: after 5 wrong passwords the account is locked for 15 minutes.
 * Throws a clear error, or returns when the password is right.
 */
async function checkPassword(user: User | null, password: string) {
  if (!user || !user.passwordHash) {
    await burnTime(password);
    throw new HttpError(401, 'invalid_credentials', 'Wrong phone number or password.');
  }
  const now = new Date();
  if (user.lockedUntil && user.lockedUntil > now) {
    const mins = Math.ceil((user.lockedUntil.getTime() - now.getTime()) / 60_000);
    throw Object.assign(
      new HttpError(423, 'account_locked', `Too many wrong passwords. This account is locked for ${mins} more minute${mins === 1 ? '' : 's'}.`),
      { details: { lockedUntil: user.lockedUntil.toISOString(), minutes: mins } },
    );
  }
  if (await verifyPassword(password, user.passwordHash)) {
    if (user.failedLoginCount > 0 || user.lockedUntil) {
      await prisma.user.update({ where: { id: user.id }, data: { failedLoginCount: 0, lockedUntil: null } });
    }
    return;
  }
  const failed = user.failedLoginCount + 1;
  if (failed >= config.maxFailedLogins) {
    const lockedUntil = new Date(now.getTime() + config.lockMinutes * 60_000);
    await prisma.user.update({ where: { id: user.id }, data: { failedLoginCount: 0, lockedUntil } });
    throw Object.assign(
      new HttpError(423, 'account_locked', `Too many wrong passwords. This account is locked for ${config.lockMinutes} minutes.`),
      { details: { lockedUntil: lockedUntil.toISOString(), minutes: config.lockMinutes } },
    );
  }
  await prisma.user.update({ where: { id: user.id }, data: { failedLoginCount: failed } });
  const left = config.maxFailedLogins - failed;
  throw Object.assign(
    new HttpError(401, 'invalid_credentials', `Wrong phone number or password. ${left} ${left === 1 ? 'try' : 'tries'} left before the account is locked.`),
    { details: { triesLeft: left } },
  );
}

function wrongPortal(role: User['role']) {
  const portal = portalOf(role);
  return Object.assign(new HttpError(403, 'wrong_portal', WRONG_PORTAL[portal]), { details: { portal } });
}

async function session(app: FastifyInstance, user: Pick<User, 'id' | 'role'>) {
  const t = await issueTokens(app, user);
  return { accessToken: t.accessToken, refreshToken: t.refreshToken, expiresIn: t.expiresIn, me: await serializeMe(user.id) };
}

export default async function authRoutes(app: FastifyInstance) {
  // ---------- OTP: only to verify a phone (registration, password reset) ----------

  app.post('/auth/otp/send', async (req) => {
    const { phone, purpose, language } = parse(
      z.object({ phone: phoneSchema, purpose: purposeSchema, language: langSchema.default('en') }),
      req.body,
    );
    const existing = await prisma.user.findUnique({ where: { phone }, select: { id: true } });
    if (purpose === 'register' && existing) {
      throw conflict('phone_registered', 'This phone number already has a Khop account. Log in instead.');
    }
    if (purpose === 'reset_password' && !existing) {
      throw notFound('No Khop account uses this phone number. Check the number or register.');
    }
    const now = Date.now();
    // 0 disables the per-IP limit (used by the test suite, which runs every request from 127.0.0.1).
    if (config.OTP_IP_LIMIT_PER_HOUR > 0 && hitLimit(`otp:${req.ip}`, config.OTP_IP_LIMIT_PER_HOUR, 3_600_000)) {
      throw tooMany('otp_ip_limited', 'Too many codes requested from this network. Please try again later.');
    }
    const [inWindow, inDay] = await Promise.all([
      prisma.otpCode.count({ where: { phone, createdAt: { gte: new Date(now - config.otpWindowSec * 1000) } } }),
      prisma.otpCode.count({ where: { phone, createdAt: { gte: new Date(now - 86_400_000) } } }),
    ]);
    if (inWindow >= config.otpMaxPerWindow || inDay >= config.otpMaxPerDay) {
      throw tooMany('otp_rate_limited', 'Too many codes requested. Please wait a few minutes and try again.');
    }
    const isDemo = !config.isProd && config.demoPhones.has(phone);
    const code = isDemo ? config.demoOtp : randomOtp();
    // Only one live code per phone: older unused codes stop working.
    await prisma.otpCode.updateMany({ where: { phone, consumedAt: null }, data: { consumedAt: new Date() } });
    await prisma.otpCode.create({
      data: { phone, purpose, codeHash: hashOtp(phone, code), expiresAt: new Date(now + config.otpTtlSec * 1000) },
    });
    if (isDemo) req.log.info({ phone, purpose }, `demo OTP for ${phone}: ${code}`);
    else await sendSms(phone, otpSms(code, language), 'otp');
    // Outside production the registration code is also returned so the app can show it on screen
    // (like a new worker's temporary password); in production it only goes out by SMS.
    const devCode = !config.isProd && purpose === 'register' ? code : undefined;
    return { sent: true, expiresIn: config.otpTtlSec, resendAfter: config.resendAfterSec, devCode };
  });

  app.post('/auth/otp/verify', async (req) => {
    const body = parse(
      z.object({ phone: phoneSchema, purpose: purposeSchema, code: z.string().regex(/^\d{6}$/, 'Enter the 6-digit code') }),
      req.body,
    );
    const otp = await prisma.otpCode.findFirst({
      where: { phone: body.phone, purpose: body.purpose, consumedAt: null, expiresAt: { gt: new Date() } },
      orderBy: { createdAt: 'desc' },
    });
    if (!otp) throw badRequest('otp_expired', 'This code has expired. Request a new one.');
    if (otp.attempts >= config.otpMaxAttempts) throw tooMany('otp_locked', 'Too many wrong attempts. Request a new code.');
    if (!safeEqualHex(otp.codeHash, hashOtp(body.phone, body.code))) {
      const updated = await prisma.otpCode.update({ where: { id: otp.id }, data: { attempts: { increment: 1 } } });
      const left = config.otpMaxAttempts - updated.attempts;
      if (left <= 0) {
        await prisma.otpCode.update({ where: { id: otp.id }, data: { consumedAt: new Date() } });
        throw tooMany('otp_locked', 'Too many wrong attempts. Request a new code.');
      }
      throw Object.assign(new HttpError(401, 'otp_wrong', `Wrong code. ${left} attempt${left === 1 ? '' : 's'} left.`), {
        details: { attemptsLeft: left },
      });
    }
    await prisma.otpCode.update({ where: { id: otp.id }, data: { consumedAt: new Date() } });
    // The phone is now proven, so a parent may see children a health post registered with it
    // (shown at the end of registration and linked automatically).
    const matches =
      body.purpose === 'register'
        ? await prisma.child.findMany({
            where: { guardianPhone: body.phone },
            select: { id: true, name: true, sex: true, dobAd: true, healthPost: { select: { name: true, nameNe: true } } },
          })
        : [];
    // Proof of the verified phone, used by the register / reset call that finishes the flow.
    return {
      verificationToken: signVerification(app, body.phone, body.purpose),
      phone: body.phone,
      expiresIn: config.verificationTokenTtlSec,
      matchedChildren: matches.map((c) => ({
        id: c.id, name: c.name, sex: c.sex, dobAd: c.dobAd.toISOString().slice(0, 10),
        healthPost: c.healthPost?.name ?? null, healthPostNe: c.healthPost?.nameNe ?? null,
      })),
    };
  });

  // ---------- Registration (account is created only after OTP + password) ----------

  app.post('/auth/register/parent', async (req) => {
    const body = parse(
      z.object({
        verificationToken: z.string().min(10),
        name: z.string().trim().min(2, 'Enter your full name').max(80),
        relationship: z.enum(['mother', 'father', 'guardian', 'other']),
        password: passwordSchema,
        language: langSchema.default('en'),
        healthPostId: z.string().uuid().optional(),
        children: z.array(newChildSchema).max(10).default([]),
      }),
      req.body,
    );
    const phone = readVerification(app, body.verificationToken, 'register');
    if (await prisma.user.findUnique({ where: { phone } })) {
      throw conflict('phone_registered', 'This phone number already has a Khop account. Log in instead.');
    }
    if (body.healthPostId) {
      const hp = await prisma.healthPost.findFirst({ where: { id: body.healthPostId, status: 'approved' } });
      if (!hp) throw notFound('Choose an approved health post.');
    }
    const passwordHash = await hashPassword(body.password);
    const result = await prisma.$transaction(async (tx) => {
      const user = await tx.user.create({
        data: {
          phone, name: body.name, role: 'parent', language: body.language, passwordHash,
          phoneVerifiedAt: new Date(), relationship: body.relationship,
          preferredHealthPostId: body.healthPostId, reminderSetting: { create: {} },
        },
      });
      // Children a health post already registered with this number are linked, not duplicated.
      const matches = await tx.child.findMany({ where: { guardianPhone: phone }, select: { id: true, name: true, dobAd: true } });
      if (matches.length) {
        await tx.guardianship.createMany({
          data: matches.map((c) => ({ userId: user.id, childId: c.id, relation: body.relationship })),
          skipDuplicates: true,
        });
      }
      const created: { id: string; name: string }[] = [];
      for (const c of body.children) {
        const same = matches.find(
          (m) => m.name.trim().toLowerCase() === c.name.trim().toLowerCase() && m.dobAd.getTime() === c.dobAd.getTime(),
        );
        if (same) continue; // already linked above
        const child = await createChildForParent(tx, user, c, { relation: body.relationship, healthPostId: body.healthPostId });
        created.push({ id: child.id, name: child.name });
      }
      return { user, linked: matches.map((m) => ({ id: m.id, name: m.name })), created };
    });
    return { ...(await session(app, result.user)), linkedChildren: result.linked, createdChildren: result.created };
  });

  app.post('/auth/register/health-post', async (req) => {
    const body = parse(
      z.object({
        verificationToken: z.string().min(10),
        inchargeName: z.string().trim().min(2, 'Enter your full name').max(80),
        password: passwordSchema,
        language: langSchema.default('en'),
        post: healthPostFieldsSchema,
      }),
      req.body,
    );
    const phone = readVerification(app, body.verificationToken, 'register');
    if (await prisma.user.findUnique({ where: { phone } })) {
      throw conflict('phone_registered', 'This phone number already has a Khop account. Log in instead.');
    }
    const passwordHash = await hashPassword(body.password);
    const user = await prisma.$transaction(async (tx) => {
      const u = await tx.user.create({
        data: {
          phone, name: body.inchargeName, role: 'in_charge', language: body.language, passwordHash,
          phoneVerifiedAt: new Date(), reminderSetting: { create: {} },
        },
      });
      await tx.healthPost.create({
        data: {
          ...body.post,
          status: 'pending',
          createdById: u.id,
          memberships: { create: { userId: u.id, role: 'in_charge', status: 'active' } },
        },
      });
      return u;
    });
    await notifyAdmins({
      type: 'hp_submitted',
      titleEn: 'New health post to review', titleNe: 'समीक्षा गर्न नयाँ स्वास्थ्य चौकी',
      bodyEn: `${body.post.name}, ${body.post.district} (${body.inchargeName})`,
      bodyNe: `${body.post.name}, ${body.post.district} (${body.inchargeName})`,
      data: { route: '/admin' },
    });
    return session(app, user);
  });

  // ---------- Login: phone (or admin email) + password, never an OTP ----------

  app.post('/auth/login', async (req) => {
    const body = parse(
      z.object({ phone: phoneSchema, password: z.string().min(1, 'Enter your password').max(200), portal: z.enum(['parent', 'health_post']) }),
      req.body,
    );
    const user = await prisma.user.findUnique({ where: { phone: body.phone } });
    await checkPassword(user, body.password);
    const u = user!;
    if (u.status !== 'active') {
      throw new HttpError(403, 'account_disabled', 'This account has been deactivated. Contact your health post in-charge.');
    }
    // Each login page accepts only its own roles (checked after the password, so roles are not revealed).
    if (portalOf(u.role) !== body.portal) throw wrongPortal(u.role);
    if (body.portal === 'health_post') {
      const block = staffBlock(await membershipOf(u.id));
      // A pending or rejected in-charge may log in: they only see the status screen and Logout.
      const inChargeWaiting =
        u.role === 'in_charge' && (block?.code === 'health_post_pending' || block?.code === 'health_post_rejected');
      if (block && !inChargeWaiting) throw block;
    }
    return session(app, u);
  });

  app.post('/auth/admin/login', async (req) => {
    const body = parse(
      z.object({ identifier: z.string().trim().min(3, 'Enter the admin email or phone').max(120), password: z.string().min(1).max(200) }),
      req.body,
    );
    const phone = normalizePhone(body.identifier);
    const user = await prisma.user.findFirst({
      where: phone ? { phone } : { email: body.identifier.toLowerCase() },
    });
    await checkPassword(user, body.password);
    if (user!.role !== 'admin') throw wrongPortal(user!.role);
    if (user!.status !== 'active') throw new HttpError(403, 'account_disabled', 'This account has been deactivated.');
    return session(app, user!);
  });

  app.post('/auth/refresh', async (req) => {
    const { refreshToken } = parse(z.object({ refreshToken: z.string().min(10) }), req.body);
    const t = await rotateRefresh(app, refreshToken);
    return { accessToken: t.accessToken, refreshToken: t.refreshToken, expiresIn: t.expiresIn };
  });

  app.post('/auth/logout', async (req) => {
    const { refreshToken, fcmToken } = parse(
      z.object({ refreshToken: z.string().min(10), fcmToken: z.string().optional() }),
      req.body,
    );
    const userId = await revokeRefresh(refreshToken);
    if (fcmToken && userId) await prisma.device.deleteMany({ where: { fcmToken, userId } });
    return { ok: true };
  });

  // ---------- Passwords ----------

  // Forgot password: OTP (purpose reset_password) proves the phone, then a new password. Not a login.
  app.post('/auth/password/reset', async (req) => {
    const body = parse(z.object({ verificationToken: z.string().min(10), password: passwordSchema }), req.body);
    const phone = readVerification(app, body.verificationToken, 'reset_password');
    const user = await prisma.user.findUnique({ where: { phone } });
    if (!user) throw notFound('No Khop account uses this phone number.');
    await prisma.user.update({
      where: { id: user.id },
      data: {
        passwordHash: await hashPassword(body.password),
        mustChangePassword: false, failedLoginCount: 0, lockedUntil: null, phoneVerifiedAt: user.phoneVerifiedAt ?? new Date(),
      },
    });
    await revokeAllForUser(user.id);
    return { ok: true, portal: portalOf(user.role) };
  });

  app.post('/auth/password/change', { onRequest: app.authenticate }, async (req) => {
    const body = parse(z.object({ currentPassword: z.string().min(1).max(200), newPassword: passwordSchema }), req.body);
    const user = await prisma.user.findUniqueOrThrow({ where: { id: req.auth.id } });
    if (!(await verifyPassword(body.currentPassword, user.passwordHash))) {
      throw unauthorized('Your current password is not correct.');
    }
    if (body.currentPassword === body.newPassword) {
      throw badRequest('same_password', 'Choose a new password that is different from the current one.');
    }
    await prisma.user.update({
      where: { id: user.id },
      data: { passwordHash: await hashPassword(body.newPassword), mustChangePassword: false, failedLoginCount: 0, lockedUntil: null },
    });
    // Other devices are logged out; this one gets fresh tokens.
    await revokeAllForUser(user.id);
    return session(app, user);
  });
}
