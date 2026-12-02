import bcrypt from 'bcryptjs';
import { randomInt } from 'node:crypto';
import { z } from 'zod';
import { config } from '../config.js';

export const hashPassword = (plain: string) => bcrypt.hash(plain, config.BCRYPT_ROUNDS);
export const verifyPassword = (plain: string, hash: string | null | undefined) =>
  hash ? bcrypt.compare(plain, hash) : Promise.resolve(false);

/** Compared against when the account does not exist, so a wrong phone takes as long as a wrong password. */
const DUMMY_HASH = bcrypt.hashSync('not-a-real-password', config.BCRYPT_ROUNDS);
export const burnTime = (plain: string) => bcrypt.compare(plain, DUMMY_HASH);

export const passwordSchema = z
  .string()
  .min(config.minPasswordLength, `Use at least ${config.minPasswordLength} characters`)
  .max(72, 'Use at most 72 characters');

// No 0/O, 1/l/I so the in-charge can read it out to a worker without mistakes.
const ALPHA = 'abcdefghjkmnpqrstuvwxyz';
const DIGITS = '23456789';
/** Temporary password for a new worker or a reset, e.g. "kmrt-4827" (9 characters). */
export function tempPassword(): string {
  let s = '';
  for (let i = 0; i < 4; i++) s += ALPHA[randomInt(0, ALPHA.length)];
  s += '-';
  for (let i = 0; i < 4; i++) s += DIGITS[randomInt(0, DIGITS.length)];
  return s;
}
