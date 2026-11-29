import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { prisma } from '../db.js';
import { parseDateOnly, todayInNepal } from '../lib/dates.js';
import { badRequest, forbidden } from '../lib/errors.js';
import { parse } from '../lib/validate.js';
import { childAccess, requireStaffForChild } from '../services/access.js';
import { childInclude, serializeChild } from '../services/childView.js';
import { assertGivenDate, guardianUserIds, openStatus } from '../services/doses.js';
import { notify } from '../services/notify.js';

const dateOnly = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Use YYYY-MM-DD')
  .transform((s) => parseDateOnly(s));

const vaccineIds = z.array(z.string().min(2).max(10)).min(1).max(18);

async function childResponse(childId: string, forStaff: boolean) {
  const c = await prisma.child.findUniqueOrThrow({ where: { id: childId }, include: childInclude });
  return serializeChild(c, { forStaff });
}

export default async function doseRoutes(app: FastifyInstance) {
  app.addHook('onRequest', app.authenticate);

  /**
   * P8: a parent marks doses as given ("Marked by you", light green). Idempotent so the offline
   * queue can safely retry: doses already marked or verified are left as they are.
   */
  app.post('/doses/mark', async (req) => {
    const body = parse(
      z.object({
        childId: z.string().uuid(),
        vaccineIds,
        givenDate: dateOnly.optional(),
        place: z.string().trim().max(120).optional(),
      }),
      req.body,
    );
    const access = await childAccess(req.auth, body.childId);
    if (access.kind !== 'guardian') throw forbidden('Only the child\'s parent or guardian can mark doses as given.');
    const child = await prisma.child.findUniqueOrThrow({ where: { id: body.childId } });
    const givenDate = body.givenDate ?? todayInNepal();
    assertGivenDate(givenDate, child.dobAd);
    const res = await prisma.dose.updateMany({
      where: { childId: body.childId, vaccineId: { in: body.vaccineIds }, status: { in: ['due', 'missed'] } },
      data: {
        status: 'given_by_parent', givenDate, givenPlace: body.place ?? null,
        recordedById: req.auth.id, recordedAt: new Date(),
      },
    });
    if (res.count > 0 && child.healthPostId) {
      // Let the health post staff know there is a report to verify (in-app only, no push spam).
      const staff = await prisma.staffMembership.findMany({
        where: { healthPostId: child.healthPostId, status: 'approved' }, select: { userId: true },
      });
      for (const s of staff) {
        await notify({
          userId: s.userId, type: 'report_to_verify', push: false,
          titleEn: 'Parent report to verify', titleNe: 'प्रमाणित गर्न बाँकी अभिभावक रिपोर्ट',
          bodyEn: `${child.name}: ${res.count} dose${res.count > 1 ? 's' : ''} marked as given.`,
          bodyNe: `${child.name}: ${res.count} खोप लगाएको भनी चिन्ह लगाइयो।`,
          data: { route: `/hp/verify/${child.id}` },
        });
      }
    }
    return { updated: res.count, child: await childResponse(body.childId, false) };
  });

  // P8 undo: only parent marks can be undone, never verified records.
  app.post('/doses/unmark', async (req) => {
    const body = parse(z.object({ childId: z.string().uuid(), vaccineIds }), req.body);
    const access = await childAccess(req.auth, body.childId);
    if (access.kind !== 'guardian') throw forbidden();
    const doses = await prisma.dose.findMany({
      where: { childId: body.childId, vaccineId: { in: body.vaccineIds }, status: 'given_by_parent' },
    });
    for (const d of doses) {
      await prisma.dose.update({
        where: { id: d.id },
        data: { status: openStatus(d.dueDate), givenDate: null, givenPlace: null, recordedById: null, recordedAt: null },
      });
    }
    return { updated: doses.length, child: await childResponse(body.childId, false) };
  });

  // H8: staff verify a parent's report (solid green). Lot number and date can be corrected.
  app.post('/doses/verify', async (req) => {
    const body = parse(
      z.object({
        childId: z.string().uuid(),
        vaccineIds,
        givenDate: dateOnly.optional(),
        lotNumber: z.string().trim().max(40).optional(),
      }),
      req.body,
    );
    await requireStaffForChild(req.auth, body.childId);
    const child = await prisma.child.findUniqueOrThrow({ where: { id: body.childId }, include: { healthPost: true } });
    if (body.givenDate) assertGivenDate(body.givenDate, child.dobAd);
    const res = await prisma.dose.updateMany({
      where: { childId: body.childId, vaccineId: { in: body.vaccineIds }, status: 'given_by_parent' },
      data: {
        status: 'verified', verifiedById: req.auth.id, verifiedAt: new Date(),
        ...(body.givenDate ? { givenDate: body.givenDate } : {}),
        ...(body.lotNumber ? { lotNumber: body.lotNumber } : {}),
      },
    });
    if (res.count === 0) throw badRequest('nothing_to_verify', 'There are no parent reports to verify for these vaccines.');
    await notifyVerified(body.childId, child.name, child.healthPost?.name ?? 'Health post', res.count);
    return { updated: res.count, child: await childResponse(body.childId, true) };
  });

  // H8 "Not given": staff reject a parent report; the dose goes back to due/missed.
  app.post('/doses/reject', async (req) => {
    const body = parse(z.object({ childId: z.string().uuid(), vaccineIds, reason: z.string().trim().max(200).optional() }), req.body);
    await requireStaffForChild(req.auth, body.childId);
    const child = await prisma.child.findUniqueOrThrow({ where: { id: body.childId }, include: { healthPost: true } });
    const doses = await prisma.dose.findMany({
      where: { childId: body.childId, vaccineId: { in: body.vaccineIds }, status: 'given_by_parent' },
      include: { vaccine: true },
    });
    for (const d of doses) {
      await prisma.dose.update({
        where: { id: d.id },
        data: { status: openStatus(d.dueDate), givenDate: null, givenPlace: null, recordedById: null, recordedAt: null },
      });
    }
    if (doses.length) {
      const names = doses.map((d) => d.vaccine.shortEn).join(', ');
      const namesNe = doses.map((d) => d.vaccine.shortNe).join(', ');
      for (const uid of await guardianUserIds(body.childId)) {
        await notify({
          userId: uid, type: 'report_rejected',
          titleEn: 'Please check your report', titleNe: 'कृपया आफ्नो रिपोर्ट जाँच गर्नुहोस्',
          bodyEn: `${child.healthPost?.name ?? 'Your health post'} could not confirm ${names} for ${child.name}.${body.reason ? ` ${body.reason}` : ''}`,
          bodyNe: `${child.healthPost?.nameNe ?? child.healthPost?.name ?? 'स्वास्थ्य चौकी'}ले ${child.name}को ${namesNe} पुष्टि गर्न सकेन।${body.reason ? ` ${body.reason}` : ''}`,
          data: { route: `/schedule/${child.id}` },
        });
      }
    }
    return { updated: doses.length, child: await childResponse(body.childId, true) };
  });

  // H9: staff record doses given at the health post (verified straight away).
  app.post('/doses/record', async (req) => {
    const body = parse(
      z.object({
        childId: z.string().uuid(),
        vaccineIds,
        givenDate: dateOnly.optional(),
        lotNumber: z.string().trim().max(40).optional(),
        place: z.string().trim().max(120).optional(),
      }),
      req.body,
    );
    await requireStaffForChild(req.auth, body.childId);
    const child = await prisma.child.findUniqueOrThrow({ where: { id: body.childId }, include: { healthPost: true } });
    const givenDate = body.givenDate ?? todayInNepal();
    assertGivenDate(givenDate, child.dobAd);
    const now = new Date();
    const res = await prisma.dose.updateMany({
      where: { childId: body.childId, vaccineId: { in: body.vaccineIds }, status: { not: 'verified' } },
      data: {
        status: 'verified', givenDate, lotNumber: body.lotNumber ?? null,
        givenPlace: body.place ?? child.healthPost?.name ?? null,
        recordedById: req.auth.id, recordedAt: now, verifiedById: req.auth.id, verifiedAt: now,
      },
    });
    if (res.count > 0) await notifyVerified(body.childId, child.name, child.healthPost?.name ?? 'Health post', res.count);
    return { updated: res.count, child: await childResponse(body.childId, true) };
  });
}

async function notifyVerified(childId: string, childName: string, hpName: string, count: number) {
  for (const uid of await guardianUserIds(childId)) {
    await notify({
      userId: uid, type: 'dose_verified',
      titleEn: `${hpName} verified ${childName}'s vaccines`,
      titleNe: `${hpName}ले ${childName}को खोप प्रमाणित गर्यो`,
      bodyEn: `${count} dose${count > 1 ? 's are' : ' is'} now on the official record.`,
      bodyNe: `${count} वटा खोप अब आधिकारिक रेकर्डमा छ।`,
      data: { route: `/schedule/${childId}` },
    });
  }
}
