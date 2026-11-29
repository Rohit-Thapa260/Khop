import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../db.js';
import { addDays, todayInNepal } from '../lib/dates.js';
import { notFound } from '../lib/errors.js';
import { parse } from '../lib/validate.js';
import { reminderSms } from '../sms/templates.js';

export default async function notificationRoutes(app: FastifyInstance) {
  app.addHook('onRequest', app.authenticate);

  // P9: newest first, with an unread count for the badge.
  app.get('/notifications', async (req) => {
    const { cursor } = parse(z.object({ cursor: z.string().uuid().optional() }), req.query);
    const items = await prisma.notification.findMany({
      where: { userId: req.auth.id },
      orderBy: { createdAt: 'desc' },
      take: 50,
      ...(cursor ? { cursor: { id: cursor }, skip: 1 } : {}),
    });
    const unread = await prisma.notification.count({ where: { userId: req.auth.id, readAt: null } });
    return { items, unread, nextCursor: items.length === 50 ? items[items.length - 1].id : null };
  });

  app.get('/notifications/unread-count', async (req) => ({
    unread: await prisma.notification.count({ where: { userId: req.auth.id, readAt: null } }),
  }));

  app.post('/notifications/:id/read', async (req) => {
    const { id } = parse(z.object({ id: z.string().uuid() }), req.params);
    const r = await prisma.notification.updateMany({ where: { id, userId: req.auth.id, readAt: null }, data: { readAt: new Date() } });
    if (r.count === 0 && !(await prisma.notification.findFirst({ where: { id, userId: req.auth.id } }))) throw notFound();
    return { ok: true };
  });

  app.post('/notifications/read-all', async (req) => {
    await prisma.notification.updateMany({ where: { userId: req.auth.id, readAt: null }, data: { readAt: new Date() } });
    return { ok: true };
  });

  // P10: reminder settings.
  app.get('/reminder-settings', async (req) => {
    return prisma.reminderSetting.upsert({ where: { userId: req.auth.id }, create: { userId: req.auth.id }, update: {} });
  });

  app.put('/reminder-settings', async (req) => {
    const body = parse(
      z.object({
        pushOn: z.boolean().optional(),
        smsOn: z.boolean().optional(),
        daysBefore: z.number().int().min(0).max(14).optional(),
        dayBeforeOn: z.boolean().optional(),
        onDayOn: z.boolean().optional(),
        smsLanguage: z.enum(['en', 'ne']).optional(),
      }),
      req.body,
    );
    return prisma.reminderSetting.upsert({
      where: { userId: req.auth.id },
      create: { userId: req.auth.id, ...body },
      update: body,
    });
  });

  // P10: preview of the SMS the parent will receive, using their real next dose when there is one.
  app.get('/reminder-settings/preview', async (req) => {
    const { lang } = parse(z.object({ lang: z.enum(['en', 'ne']).default('ne') }), req.query);
    const settings = await prisma.reminderSetting.findUnique({ where: { userId: req.auth.id } });
    const daysBefore = settings?.daysBefore ?? 3;
    const today = todayInNepal();
    const dose = await prisma.dose.findFirst({
      where: { status: 'due', dueDate: { gte: today }, child: { guardianships: { some: { userId: req.auth.id } } } },
      include: { child: { include: { healthPost: true } }, vaccine: true },
      orderBy: { dueDate: 'asc' },
    });
    let text: string;
    if (dose) {
      const sameVisit = await prisma.dose.findMany({
        where: { childId: dose.childId, status: 'due', vaccine: { visit: dose.vaccine.visit } },
        include: { vaccine: true },
        orderBy: { vaccine: { sortOrder: 'asc' } },
      });
      text = reminderSms({
        lang,
        childName: dose.child.name,
        vaccines: sameVisit.map((d) => (lang === 'ne' ? d.vaccine.shortNe : d.vaccine.shortEn)),
        dueDate: dose.dueDate,
        healthPost: lang === 'ne' ? dose.child.healthPost?.nameNe ?? dose.child.healthPost?.name : dose.child.healthPost?.name,
        daysLeft: daysBefore,
      });
    } else {
      text = reminderSms({
        lang, childName: lang === 'ne' ? 'आरव' : 'Aarav', vaccines: lang === 'ne' ? ['ओपीभी २', 'पेन्टा २'] : ['OPV 2', 'Penta 2'],
        dueDate: addDays(today, daysBefore), healthPost: lang === 'ne' ? 'वडा ५ स्वास्थ्य चौकी' : 'Ward 5 Health Post', daysLeft: daysBefore,
      });
    }
    return { text, lang };
  });
}
