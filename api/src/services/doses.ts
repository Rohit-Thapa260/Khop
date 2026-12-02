import type { Prisma } from '@prisma/client';
import { prisma } from '../db.js';
import { badRequest } from '../lib/errors.js';
import { buildSchedule } from '../lib/schedule.js';
import { todayInNepal, toDateOnly } from '../lib/dates.js';

type Tx = Prisma.TransactionClient;

/** Creates the 18 NIP doses for a new child from the AD birth date. */
export async function createDosesForChild(tx: Tx, childId: string, dobAd: Date) {
  const vaccines = await tx.vaccine.findMany({ orderBy: { sortOrder: 'asc' } });
  const today = todayInNepal();
  const plan = buildSchedule(dobAd, vaccines);
  await tx.dose.createMany({
    data: plan.map((p) => ({
      childId,
      vaccineId: p.vaccineId,
      dueDate: p.dueDate,
      status: p.dueDate < today ? ('missed' as const) : ('due' as const),
    })),
  });
}

/** A dose cannot be given in the future or before the child was born. */
export function assertGivenDate(givenDate: Date, dobAd: Date) {
  if (givenDate > todayInNepal()) throw badRequest('future_date', 'The date given cannot be in the future.');
  if (givenDate < dobAd) {
    throw badRequest('before_birth', `The date given cannot be before the birth date (${toDateOnly(dobAd)}).`);
  }
}

/** Status a dose returns to when a mark is undone or rejected. */
export const openStatus = (dueDate: Date) => (dueDate < todayInNepal() ? ('missed' as const) : ('due' as const));

export async function guardianUserIds(childId: string) {
  const rows = await prisma.guardianship.findMany({ where: { childId }, select: { userId: true } });
  return rows.map((r) => r.userId);
}

/** After a birth date correction: new due dates (and due/missed status) for doses that are not given yet. */
export async function recomputeOpenDoses(tx: Tx, childId: string, dobAd: Date) {
  const vaccines = await tx.vaccine.findMany();
  const today = todayInNepal();
  const open = await tx.dose.findMany({ where: { childId } });
  for (const p of buildSchedule(dobAd, vaccines)) {
    const d = open.find((x) => x.vaccineId === p.vaccineId);
    if (!d) continue;
    const isOpen = d.status === 'due' || d.status === 'missed';
    await tx.dose.update({
      where: { id: d.id },
      data: { dueDate: p.dueDate, ...(isOpen ? { status: p.dueDate < today ? 'missed' : 'due' } : {}) },
    });
  }
}
