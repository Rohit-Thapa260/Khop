import type { FastifyInstance } from 'fastify';
import type { UserRole } from '@prisma/client';
import { buildApp } from '../src/app.js';
import { prisma } from '../src/db.js';
import { addDays, todayInNepal } from '../src/lib/dates.js';
import { hashPassword } from '../src/lib/password.js';
import { VACCINES } from '../src/lib/vaccines.js';
import { ConsoleSmsProvider } from '../src/sms/console.js';
import { setSmsProvider } from '../src/sms/index.js';

export const sms = new ConsoleSmsProvider();
setSmsProvider(sms);

if (!process.env.DATABASE_URL?.includes('khop_test')) {
  throw new Error('Tests must run against the khop_test database (see .env.test).');
}

export const PASSWORD = 'password123';

let app: FastifyInstance | null = null;
export async function getApp() {
  app ??= await buildApp();
  return app;
}

/** Empties every table and re-creates the vaccine list. */
export async function resetDb() {
  await prisma.$executeRawUnsafe(`
    TRUNCATE reminder_dispatches, messages, vaccination_sessions, notifications, doses, guardianships, children,
      staff_memberships, health_posts, devices, refresh_tokens, otp_codes, sms_log, reminder_settings, users CASCADE`);
  for (const v of VACCINES) await prisma.vaccine.upsert({ where: { id: v.id }, create: v, update: v });
  sms.sent = [];
}

export async function close() {
  await app?.close();
  app = null;
  await prisma.$disconnect();
}

/** Creates an account directly in the database (password PASSWORD unless given). */
export async function createUser(phone: string, role: UserRole = 'parent', o: { name?: string; password?: string; email?: string } = {}) {
  return prisma.user.create({
    data: {
      phone, role, name: o.name ?? `Test ${role}`, email: o.email,
      passwordHash: await hashPassword(o.password ?? PASSWORD), phoneVerifiedAt: new Date(),
      reminderSetting: { create: {} },
    },
  });
}

export type Session = { headers: { authorization: string }; refreshToken: string; me: any };

/** Logs in with phone + password on the right login page for the role (creates the user if needed). */
export async function login(phone: string, role: UserRole = 'parent', password = PASSWORD): Promise<Session> {
  const a = await getApp();
  const existing = await prisma.user.findUnique({ where: { phone } });
  const user = existing ?? (await createUser(phone, role, { password }));
  const res =
    user.role === 'admin'
      ? await a.inject({ method: 'POST', url: '/auth/admin/login', payload: { identifier: phone, password } })
      : await a.inject({
          method: 'POST', url: '/auth/login',
          payload: { phone, password, portal: user.role === 'parent' ? 'parent' : 'health_post' },
        });
  if (res.statusCode !== 200) throw new Error(`login failed ${res.statusCode} ${res.body}`);
  const body = res.json();
  return { headers: { authorization: `Bearer ${body.accessToken}` }, refreshToken: body.refreshToken, me: body.me };
}

/** OTP step of registration (demo numbers accept 123456): returns the verification token. */
export async function verifyPhone(phone: string, purpose: 'register' | 'reset_password' = 'register') {
  const a = await getApp();
  const sent = await a.inject({ method: 'POST', url: '/auth/otp/send', payload: { phone, purpose } });
  if (sent.statusCode !== 200) throw new Error(`otp send failed ${sent.statusCode} ${sent.body}`);
  const v = await a.inject({ method: 'POST', url: '/auth/otp/verify', payload: { phone, purpose, code: '123456' } });
  if (v.statusCode !== 200) throw new Error(`otp verify failed ${v.statusCode} ${v.body}`);
  return v.json().verificationToken as string;
}

export const healthPostFields = (o: Partial<Record<string, unknown>> = {}) => ({
  name: 'Ward 9 Health Post', type: 'health_post', province: 'Bagmati', district: 'Kathmandu',
  municipality: 'Tokha Municipality', ward: 9, address: 'Jhor Road', phone: '014000009', ...o,
});

/** An approved health post with an in-charge and an active FCHV, both logged in. */
export async function setupHealthPost() {
  const ic = await createUser('9800000003', 'in_charge', { name: 'Hari' });
  const w = await createUser('9800000004', 'worker', { name: 'Kamala' });
  const post = await prisma.healthPost.create({
    data: {
      ...healthPostFields({ name: 'Test Health Post', ward: 5 }) as never,
      status: 'approved', approvedAt: new Date(), createdById: ic.id,
      memberships: {
        create: [
          { userId: ic.id, role: 'in_charge', status: 'active' },
          { userId: w.id, role: 'worker', title: 'fchv', status: 'active', addedById: ic.id },
        ],
      },
    },
  });
  const incharge = await login(ic.phone);
  const fchv = await login(w.phone);
  return { incharge, fchv, post };
}

export const daysAgo = (n: number) => addDays(todayInNepal(), -n).toISOString().slice(0, 10);
