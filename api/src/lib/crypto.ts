import { createHmac, randomBytes, randomInt, timingSafeEqual } from 'node:crypto';

export const hmac = (pepper: string, value: string) =>
  createHmac('sha256', pepper).update(value).digest('hex');

export function safeEqualHex(a: string, b: string): boolean {
  const ab = Buffer.from(a, 'hex');
  const bb = Buffer.from(b, 'hex');
  return ab.length === bb.length && timingSafeEqual(ab, bb);
}

export const randomOtp = () => randomInt(0, 1_000_000).toString().padStart(6, '0');
export const randomToken = () => randomBytes(32).toString('base64url');

// Unambiguous characters (no 0/O, 1/I/L) for codes people read aloud.
const CODE_ALPHABET = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
export function randomJoinCode(len = 6): string {
  let s = '';
  for (let i = 0; i < len; i++) s += CODE_ALPHABET[randomInt(0, CODE_ALPHABET.length)];
  return s;
}
