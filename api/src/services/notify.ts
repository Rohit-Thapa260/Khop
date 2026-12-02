import type { Prisma } from '@prisma/client';
import { prisma } from '../db.js';
import { pushToUser } from '../push/index.js';

export type NotificationInput = {
  userId: string;
  type: string; // reminder_due | reminder_overdue | dose_verified | staff_approved | hp_approved | ...
  titleEn: string;
  titleNe: string;
  bodyEn: string;
  bodyNe: string;
  /** `route` tells the app which screen to open when tapped. */
  data: Record<string, string>;
  push?: boolean;
};

/** Stores an in-app notification and (optionally) pushes it in the user's language. */
export async function notify(n: NotificationInput) {
  const row = await prisma.notification.create({
    data: {
      userId: n.userId, type: n.type, titleEn: n.titleEn, titleNe: n.titleNe,
      bodyEn: n.bodyEn, bodyNe: n.bodyNe, data: n.data as Prisma.InputJsonValue,
    },
  });
  if (n.push !== false) {
    const user = await prisma.user.findUnique({ where: { id: n.userId }, select: { language: true } });
    const ne = user?.language === 'ne';
    await pushToUser(n.userId, {
      title: ne ? n.titleNe : n.titleEn,
      body: ne ? n.bodyNe : n.bodyEn,
      data: { ...n.data, type: n.type, notificationId: row.id },
    });
  }
  return row;
}

/** In-app notification (and push) to every active admin. */
export async function notifyAdmins(n: Omit<NotificationInput, 'userId'>) {
  const admins = await prisma.user.findMany({ where: { role: 'admin', status: 'active' }, select: { id: true } });
  for (const a of admins) await notify({ ...n, userId: a.id });
}
