import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { config } from '../config.js';
import { prisma } from '../db.js';
import { hmac, randomOtp, safeEqualHex } from '../lib/crypto.js';
import { badRequest, tooMany, unauthorized } from '../lib/errors.js';
import { phoneSchema } from '../lib/phone.js';
import { parse } from '../lib/validate.js';
import { hitLimit } from '../lib/ipLimit.js';
import { sendSms } from '../sms/index.js';
import { otpSms } from '../sms/templates.js';
import { issueTokens, revokeRefresh, rotateRefresh } from '../services/tokens.js';
import { serializeMe } from './me.js';

const hashOtp = (phone: string, code: string) => hmac(config.OTP_PEPPER, `${phone}:${code}`);

export default async function authRoutes(app: FastifyInstance) {
  app.post('/auth/otp/request', async (req) => {
    const { phone, language } = parse(
      z.object({ phone: phoneSchema, language: z.enum(['en', 'ne']).default('en') }),
      req.body,
    );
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
      data: { phone, codeHash: hashOtp(phone, code), expiresAt: new Date(now + config.otpTtlSec * 1000) },
    });
    if (!isDemo) await sendSms(phone, otpSms(code, language), 'otp');
    return { sent: true, expiresIn: config.otpTtlSec, resendAfter: 30 };
  });

  app.post('/auth/otp/verify', async (req) => {
    const body = parse(
      z.object({
        phone: phoneSchema,
        code: z.string().regex(/^\d{6}$/, 'Enter the 6-digit code'),
        role: z.enum(['parent', 'staff']).default('parent'),
        language: z.enum(['en', 'ne']).optional(),
      }),
      req.body,
    );
    const otp = await prisma.otpCode.findFirst({
      where: { phone: body.phone, consumedAt: null, expiresAt: { gt: new Date() } },
      orderBy: { createdAt: 'desc' },
    });
    if (!otp) throw badRequest('otp_expired', 'This code has expired. Request a new one.');
    if (otp.attempts >= config.otpMaxAttempts) {
      throw tooMany('otp_locked', 'Too many wrong attempts. Request a new code.');
    }
    if (!safeEqualHex(otp.codeHash, hashOtp(body.phone, body.code))) {
      const updated = await prisma.otpCode.update({ where: { id: otp.id }, data: { attempts: { increment: 1 } } });
      const left = config.otpMaxAttempts - updated.attempts;
      if (left <= 0) {
        await prisma.otpCode.update({ where: { id: otp.id }, data: { consumedAt: new Date() } });
        throw tooMany('otp_locked', 'Too many wrong attempts. Request a new code.');
      }
      throw unauthorized(`Wrong code. ${left} attempt${left === 1 ? '' : 's'} left.`);
    }
    await prisma.otpCode.update({ where: { id: otp.id }, data: { consumedAt: new Date() } });

    const existing = await prisma.user.findUnique({ where: { phone: body.phone } });
    // An existing account keeps its role: the login screen option must never change it
    // (that turned approved in-charges into parents, see PROGRESS.md "v2 audit").
    const user = existing
      ? existing
      : await prisma.user.create({
          data: {
            phone: body.phone,
            role: body.role,
            language: body.language ?? 'en',
            reminderSetting: { create: {} },
          },
        });
    const tokens = await issueTokens(app, user);
    return {
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      expiresIn: tokens.expiresIn,
      isNewUser: !existing,
      me: await serializeMe(user.id),
    };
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
}
