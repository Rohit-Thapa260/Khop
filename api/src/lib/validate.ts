import type { ZodTypeAny, z } from 'zod';
import { HttpError } from './errors.js';

export function parse<S extends ZodTypeAny>(schema: S, data: unknown): z.infer<S> {
  const r = schema.safeParse(data ?? {});
  if (!r.success) {
    const first = r.error.issues[0];
    const err = new HttpError(400, 'validation_error', first ? `${first.path.join('.') || 'input'}: ${first.message}` : 'Invalid input');
    (err as HttpError & { details?: unknown }).details = r.error.flatten();
    throw err;
  }
  return r.data;
}
