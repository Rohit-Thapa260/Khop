import type { Prisma, User } from '@prisma/client';
import { z } from 'zod';
import { conflict } from '../lib/errors.js';
import { daysBetween, parseDateOnly, todayInNepal } from '../lib/dates.js';
import { assertGivenDate, createDosesForChild } from './doses.js';

type Tx = Prisma.TransactionClient;

export const dateOnly = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Use YYYY-MM-DD')
  .transform((s) => parseDateOnly(s));

/** A dose the parent says was already given (from the paper card), optionally with the date. */
export const givenDoseSchema = z.object({ vaccineId: z.string().min(2).max(10), givenDate: dateOnly.optional() });

export const newChildSchema = z.object({
  name: z.string().trim().min(1, 'Enter the child\'s name').max(80),
  sex: z.enum(['boy', 'girl']),
  dobAd: dateOnly,
  givenDoses: z.array(givenDoseSchema).max(18).default([]),
});
export type NewChild = z.infer<typeof newChildSchema>;

export function assertDob(dob: Date) {
  const today = todayInNepal();
  if (dob > today) throw conflict('future_dob', 'The birth date cannot be in the future.');
  if (daysBetween(dob, today) > 5 * 366) throw conflict('too_old', 'Khop tracks children under 5 years old.');
}

/**
 * Creates a child for a parent with the 18 NIP doses. Doses the parent ticked are saved as
 * given_by_parent (light green) with the date they entered, so the health post can verify them later.
 * Only doses due on or before today can be ticked.
 */
export async function createChildForParent(
  tx: Tx,
  parent: Pick<User, 'id' | 'phone' | 'name'>,
  c: NewChild,
  o: { relation: string; healthPostId?: string | null; guardianName?: string | null },
) {
  assertDob(c.dobAd);
  const dup = await tx.child.findFirst({
    where: { guardianPhone: parent.phone, dobAd: c.dobAd, name: { equals: c.name.trim(), mode: 'insensitive' } },
  });
  if (dup) throw conflict('duplicate_child', `${c.name} is already registered with your number.`);
  const child = await tx.child.create({
    data: {
      name: c.name.trim(),
      sex: c.sex,
      dobAd: c.dobAd,
      guardianPhone: parent.phone,
      guardianName: o.guardianName ?? parent.name,
      guardianRelation: o.relation,
      healthPostId: o.healthPostId ?? undefined,
      guardianships: { create: { userId: parent.id, relation: o.relation } },
    },
  });
  await createDosesForChild(tx, child.id, c.dobAd);
  await markPastDoses(tx, child.id, c.dobAd, parent.id, c.givenDoses);
  return child;
}

/** Marks doses from the paper card as given by the parent (only open doses due on or before today). */
export async function markPastDoses(
  tx: Tx,
  childId: string,
  dobAd: Date,
  userId: string,
  doses: { vaccineId: string; givenDate?: Date }[],
) {
  if (!doses.length) return 0;
  const today = todayInNepal();
  const rows = await tx.dose.findMany({
    where: { childId, vaccineId: { in: doses.map((d) => d.vaccineId) }, status: { in: ['due', 'missed'] }, dueDate: { lte: today } },
  });
  for (const row of rows) {
    const d = doses.find((x) => x.vaccineId === row.vaccineId)!;
    if (d.givenDate) assertGivenDate(d.givenDate, dobAd);
    await tx.dose.update({
      where: { id: row.id },
      data: {
        status: 'given_by_parent', givenDate: d.givenDate ?? null, givenPlace: null,
        recordedById: userId, recordedAt: new Date(),
      },
    });
  }
  return rows.length;
}
