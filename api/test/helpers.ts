import type { FastifyInstance } from 'fastify';
import { buildApp } from '../src/app.js';
import { prisma } from '../src/db.js';
import { addDays, todayInNepal } from '../src/lib/dates.js';
import { VACCINES } from '../src/lib/vaccines.js';
import { ConsoleSmsProvider } from '../src/sms/console.js';
import { setSmsProvider } from '../src/sms/index.js';

export const sms = new ConsoleSmsProvider();
setSmsProvider(sms);

if (!process.env.DATABASE_URL?.includes('khop_test')) {
  throw new Error('Tests must run against the khop_test database (see .env.test).');
}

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

/** Logs in a demo number (OTP 123456) and returns the bearer header and tokens. */
export async function login(phone: string, role: 'parent' | 'staff' = 'parent') {
  const a = await getApp();
  await a.inject({ method: 'POST', url: '/auth/otp/request', payload: { phone } });
  const res = await a.inject({ method: 'POST', url: '/auth/otp/verify', payload: { phone, code: '123456', role } });
  if (res.statusCode !== 200) throw new Error(`login failed ${res.statusCode} ${res.body}`);
  const body = res.json();
  return {
    headers: { authorization: `Bearer ${body.accessToken}` },
    refreshToken: body.refreshToken as string,
    me: body.me,
  };
}

/** An approved health post with an in-charge and an approved FCHV. */
export async function setupHealthPost() {
  const incharge = await login('9800000003', 'staff');
  const fchv = await login('9800000004', 'staff');
  const post = await prisma.healthPost.create({
    data: {
      name: 'Test Health Post', municipality: 'Tokha', district: 'Kathmandu', joinCode: 'TEST01', status: 'approved',
      createdById: incharge.me.id,
      memberships: {
        create: [
          { userId: incharge.me.id, role: 'incharge', status: 'approved' },
          { userId: fchv.me.id, role: 'fchv', status: 'approved' },
        ],
      },
    },
  });
  return { incharge, fchv, post };
}

export const daysAgo = (n: number) => addDays(todayInNepal(), -n).toISOString().slice(0, 10);
