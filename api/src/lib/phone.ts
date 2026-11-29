import { z } from 'zod';

/**
 * Normalises a Nepali mobile number to its 10-digit national form (98XXXXXXXX).
 * Accepts "+977-98...", "977 98...", "98..." and strips spaces/dashes.
 */
export function normalizePhone(input: string): string | null {
  let digits = input.replace(/[\s\-()]/g, '');
  if (digits.startsWith('+')) digits = digits.slice(1);
  if (digits.startsWith('977') && digits.length === 13) digits = digits.slice(3);
  return /^9[678]\d{8}$/.test(digits) ? digits : null;
}

export const phoneSchema = z
  .string()
  .transform((v, ctx) => {
    const n = normalizePhone(v);
    if (!n) {
      ctx.addIssue({ code: z.ZodIssueCode.custom, message: 'Enter a valid Nepali mobile number (98XXXXXXXX)' });
      return z.NEVER;
    }
    return n;
  });

export const maskPhone = (p: string) => `+977 ${p.slice(0, 3)}XXXX${p.slice(-3)}`;
