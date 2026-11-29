import { buildApp } from './app.js';
import { config } from './config.js';
import { prisma } from './db.js';
import { startReminderJobs, stopReminderJobs } from './jobs/reminders.js';

const app = await buildApp({ logger: true });
await app.listen({ port: config.PORT, host: config.HOST });
try {
  await startReminderJobs((m) => app.log.info(m));
} catch (err) {
  app.log.error({ err }, 'Could not start reminder jobs');
}

const shutdown = async () => {
  await stopReminderJobs();
  await app.close();
  await prisma.$disconnect();
  process.exit(0);
};
process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
