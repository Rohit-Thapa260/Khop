import Fastify, { type FastifyError } from 'fastify';
import { prisma } from './db.js';
import { HttpError } from './lib/errors.js';
import authPlugin from './plugins/auth.js';
import authRoutes from './routes/auth.js';
import childRoutes from './routes/children.js';
import doseRoutes from './routes/doses.js';
import healthPostRoutes, { publicHealthPostRoutes } from './routes/healthPosts.js';
import meRoutes, { publicVaccineRoutes } from './routes/me.js';
import notificationRoutes from './routes/notifications.js';
import extraRoutes from './routes/extras.js';

export async function buildApp(opts: { logger?: boolean } = {}) {
  const app = Fastify({
    logger: opts.logger ? { level: 'info', redact: ['req.headers.authorization'] } : false,
    bodyLimit: 256 * 1024,
    trustProxy: true,
  });

  app.setErrorHandler((err: FastifyError | HttpError, req, reply) => {
    if (err instanceof HttpError) {
      return reply.status(err.statusCode).send({
        error: err.code,
        message: err.message,
        details: (err as HttpError & { details?: unknown }).details,
      });
    }
    if ((err as FastifyError).validation || (err as FastifyError).statusCode === 400) {
      return reply.status(400).send({ error: 'bad_request', message: err.message });
    }
    if ((err as FastifyError).statusCode === 415 || (err as FastifyError).statusCode === 413) {
      return reply.status((err as FastifyError).statusCode!).send({ error: 'bad_request', message: err.message });
    }
    req.log.error(err);
    return reply.status(500).send({ error: 'internal', message: 'Something went wrong. Please try again.' });
  });

  app.get('/health', async () => {
    await prisma.$queryRaw`SELECT 1`;
    return { status: 'ok', time: new Date().toISOString() };
  });

  await app.register(authPlugin);
  await app.register(authRoutes);
  await app.register(publicHealthPostRoutes);
  await app.register(publicVaccineRoutes);
  await app.register(meRoutes);
  await app.register(healthPostRoutes);
  await app.register(childRoutes);
  await app.register(doseRoutes);
  await app.register(notificationRoutes);
  await app.register(extraRoutes);
  return app;
}
