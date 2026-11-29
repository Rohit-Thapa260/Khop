/**
 * Tiny in-memory fixed-window limiter (per process). Used for OTP requests per IP so one client cannot
 * trigger SMS to many different numbers. For several API instances, move this to Postgres or Redis.
 */
const hits = new Map<string, { count: number; resetAt: number }>();

export function hitLimit(key: string, max: number, windowMs: number, now = Date.now()): boolean {
  const e = hits.get(key);
  if (!e || e.resetAt <= now) {
    hits.set(key, { count: 1, resetAt: now + windowMs });
    if (hits.size > 10_000) for (const [k, v] of hits) if (v.resetAt <= now) hits.delete(k);
    return false;
  }
  e.count++;
  return e.count > max;
}
