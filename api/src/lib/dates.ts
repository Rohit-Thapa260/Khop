import { config } from '../config.js';

/** Today's calendar date in Nepal as a UTC-midnight Date (matches Postgres DATE columns). */
export function todayInNepal(now = new Date()): Date {
  const s = new Intl.DateTimeFormat('en-CA', { timeZone: config.TZ_NAME }).format(now); // YYYY-MM-DD
  return new Date(`${s}T00:00:00.000Z`);
}

export const toDateOnly = (d: Date) => d.toISOString().slice(0, 10);
export const parseDateOnly = (s: string) => new Date(`${s}T00:00:00.000Z`);

export function addDays(d: Date, n: number): Date {
  const r = new Date(d.getTime());
  r.setUTCDate(r.getUTCDate() + n);
  return r;
}

/** Adds calendar months, clamping to the last day of the target month (Jan 31 + 1 month = Feb 28/29). */
export function addMonths(d: Date, n: number): Date {
  const y = d.getUTCFullYear();
  const m = d.getUTCMonth() + n;
  const day = d.getUTCDate();
  const lastDay = new Date(Date.UTC(y, m + 1, 0)).getUTCDate();
  return new Date(Date.UTC(y, m, Math.min(day, lastDay)));
}

export const daysBetween = (a: Date, b: Date) => Math.round((b.getTime() - a.getTime()) / 86_400_000);
