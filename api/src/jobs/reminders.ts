import PgBoss from 'pg-boss';
import type { Dose, Vaccine, Child, HealthPost } from '@prisma/client';
import { config } from '../config.js';
import { prisma } from '../db.js';
import { addDays, daysBetween, todayInNepal } from '../lib/dates.js';
import { formatBsShort, toNepaliDigits } from '../lib/bs.js';
import { sendSms } from '../sms/index.js';
import { overdueSms, reminderSms } from '../sms/templates.js';
import { notify } from '../services/notify.js';

/** Used as the user id of a dispatch sent to a guardian phone that has no Khop account yet. */
const NO_ACCOUNT = '00000000-0000-0000-0000-000000000000';
const OVERDUE_NUDGES = [7, 14, 28];
export const QUEUE = 'daily-reminders';

type DoseRow = Dose & { vaccine: Vaccine; child: Child & { healthPost: HealthPost | null } };
type Group = { kind: string; child: DoseRow['child']; doses: DoseRow[]; daysLeft: number };

export type ReminderStats = { markedMissed: number; notifications: number; sms: number; skippedDuplicates: number };

/** Which reminder (if any) a dose should trigger today for a given set of settings. */
export function reminderKind(
  d: { status: string; dueDate: Date },
  today: Date,
  s: { daysBefore: number; dayBeforeOn: boolean; onDayOn: boolean },
): string | null {
  const days = daysBetween(today, d.dueDate);
  if (d.status === 'due' || (d.status === 'missed' && days >= 0)) {
    if (s.daysBefore > 0 && days === s.daysBefore) return `before:${s.daysBefore}`;
    if (s.dayBeforeOn && days === 1) return 'before:1';
    if (s.onDayOn && days === 0) return 'on_day';
  }
  if (days < 0 && OVERDUE_NUDGES.includes(-days)) return `overdue:${-days}`;
  return null;
}

function group(doses: DoseRow[], today: Date, s: { daysBefore: number; dayBeforeOn: boolean; onDayOn: boolean }) {
  const groups = new Map<string, Group>();
  for (const d of doses) {
    const kind = reminderKind(d, today, s);
    if (!kind) continue;
    const key = `${d.childId}|${kind}`;
    const g = groups.get(key) ?? { kind, child: d.child, doses: [], daysLeft: daysBetween(today, d.dueDate) };
    g.doses.push(d);
    groups.set(key, g);
  }
  return [...groups.values()];
}

/** Claims the dispatch rows; returns false if this reminder was already sent (idempotent re-runs). */
async function claim(g: Group, userId: string, channels: string) {
  try {
    await prisma.reminderDispatch.createMany({
      data: g.doses.map((d) => ({ doseId: d.id, userId, kind: g.kind, channels })),
    });
    return true;
  } catch {
    return false; // unique violation: already sent
  }
}

export async function runReminders(now = new Date()): Promise<ReminderStats> {
  const today = todayInNepal(now);
  const stats: ReminderStats = { markedMissed: 0, notifications: 0, sms: 0, skippedDuplicates: 0 };

  // 1. Doses whose date has passed become "missed" (overdue).
  const missed = await prisma.dose.updateMany({ where: { status: 'due', dueDate: { lt: today } }, data: { status: 'missed' } });
  stats.markedMissed = missed.count;

  // Only doses inside the reminder window are loaded.
  const horizon = addDays(today, 14);
  const oldest = addDays(today, -Math.max(...OVERDUE_NUDGES));
  const doses: DoseRow[] = await prisma.dose.findMany({
    where: { status: { in: ['due', 'missed'] }, dueDate: { gte: oldest, lte: horizon } },
    include: { vaccine: true, child: { include: { healthPost: true } } },
    orderBy: { vaccine: { sortOrder: 'asc' } },
  });
  if (doses.length === 0) return stats;

  const childIds = [...new Set(doses.map((d) => d.childId))];
  const guardianships = await prisma.guardianship.findMany({
    where: { childId: { in: childIds } },
    include: { user: { include: { reminderSetting: true } } },
  });

  // 2. Parents with the app: follow their reminder settings.
  const byUser = new Map<string, { user: (typeof guardianships)[number]['user']; doses: DoseRow[] }>();
  for (const g of guardianships) {
    const entry = byUser.get(g.userId) ?? { user: g.user, doses: [] };
    entry.doses.push(...doses.filter((d) => d.childId === g.childId));
    byUser.set(g.userId, entry);
  }
  for (const { user, doses: userDoses } of byUser.values()) {
    const s = user.reminderSetting ?? { pushOn: true, smsOn: true, daysBefore: 3, dayBeforeOn: true, onDayOn: false, smsLanguage: 'ne' as const };
    for (const g of group(userDoses, today, s)) {
      const channels = [s.pushOn ? 'push' : null, s.smsOn ? 'sms' : null].filter(Boolean).join(',') || 'inapp';
      if (!(await claim(g, user.id, channels))) { stats.skippedDuplicates++; continue; }
      const overdue = g.kind.startsWith('overdue');
      const hp = g.child.healthPost;
      const vEn = g.doses.map((d) => d.vaccine.shortEn);
      const vNe = g.doses.map((d) => d.vaccine.shortNe);
      const dueDate = g.doses[0].dueDate;
      await notify({
        userId: user.id,
        type: overdue ? 'reminder_overdue' : 'reminder_due',
        push: s.pushOn,
        titleEn: overdue
          ? `${g.child.name}'s vaccines are ${-g.daysLeft} days late`
          : g.daysLeft === 0 ? `${g.child.name}'s vaccines are due today` : `${g.child.name}'s vaccines are in ${g.daysLeft} day${g.daysLeft === 1 ? '' : 's'}`,
        titleNe: overdue
          ? `${g.child.name}को खोप ${toNepaliDigits(-g.daysLeft)} दिन ढिला भयो`
          : g.daysLeft === 0 ? `${g.child.name}को खोप आज छ` : `${g.child.name}को खोप ${toNepaliDigits(g.daysLeft)} दिनमा छ`,
        bodyEn: `${vEn.join(', ')} · ${formatBsShort(dueDate, 'en')}${hp ? ` · ${hp.name}` : ''}`,
        bodyNe: `${vNe.join(', ')} · ${formatBsShort(dueDate, 'ne')}${hp ? ` · ${hp.nameNe ?? hp.name}` : ''}`,
        data: { route: `/schedule/${g.child.id}`, childId: g.child.id },
      });
      stats.notifications++;
      if (s.smsOn) {
        const lang = s.smsLanguage;
        const vs = lang === 'ne' ? vNe : vEn;
        const hpName = lang === 'ne' ? hp?.nameNe ?? hp?.name : hp?.name;
        const body = overdue
          ? overdueSms({ lang, childName: g.child.name, vaccines: vs, daysLate: -g.daysLeft, healthPost: hpName })
          : reminderSms({ lang, childName: g.child.name, vaccines: vs, dueDate, healthPost: hpName, daysLeft: g.daysLeft });
        if (await sendSms(user.phone, body, 'reminder', user.id)) stats.sms++;
      }
    }
  }

  // 3. Children registered by a health post whose guardian has no account yet: SMS with defaults, in Nepali.
  const linked = new Set(guardianships.map((g) => g.childId));
  const unlinked = doses.filter((d) => !linked.has(d.childId));
  const defaults = { daysBefore: 3, dayBeforeOn: false, onDayOn: false };
  for (const g of group(unlinked, today, defaults)) {
    if (!(await claim(g, NO_ACCOUNT, 'sms'))) { stats.skippedDuplicates++; continue; }
    const hp = g.child.healthPost;
    const vNe = g.doses.map((d) => d.vaccine.shortNe);
    const body = g.kind.startsWith('overdue')
      ? overdueSms({ lang: 'ne', childName: g.child.name, vaccines: vNe, daysLate: -g.daysLeft, healthPost: hp?.nameNe ?? hp?.name })
      : reminderSms({ lang: 'ne', childName: g.child.name, vaccines: vNe, dueDate: g.doses[0].dueDate, healthPost: hp?.nameNe ?? hp?.name, daysLeft: g.daysLeft });
    if (await sendSms(g.child.guardianPhone, body, 'reminder')) stats.sms++;
  }
  return stats;
}

let boss: PgBoss | null = null;

/** Starts pg-boss and schedules the daily reminder job (08:00 Nepal time by default). */
export async function startReminderJobs(log: (msg: string) => void) {
  // pg does not understand Prisma's ?schema= parameter.
  boss = new PgBoss({ connectionString: config.DATABASE_URL.split('?')[0] });
  boss.on('error', (e) => log(`[pg-boss] ${String(e)}`));
  await boss.start();
  await boss.createQueue(QUEUE);
  await boss.schedule(QUEUE, config.REMINDER_CRON, {}, { tz: config.TZ_NAME });
  await boss.work(QUEUE, async () => {
    const stats = await runReminders();
    log(`[reminders] ${JSON.stringify(stats)}`);
  });
  log(`[reminders] scheduled "${config.REMINDER_CRON}" (${config.TZ_NAME})`);
}

export async function stopReminderJobs() {
  await boss?.stop({ graceful: true });
}
