import type { FastifyInstance } from 'fastify';

/** Minimal fastify-plugin replacement: marks a plugin so its decorators are not encapsulated. */
export default function fp<T extends (app: FastifyInstance) => Promise<void>>(fn: T): T {
  (fn as unknown as Record<symbol, boolean>)[Symbol.for('skip-override')] = true;
  return fn;
}
