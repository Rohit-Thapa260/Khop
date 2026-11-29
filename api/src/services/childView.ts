import type { Child, Dose, HealthPost, User, Vaccine } from '@prisma/client';
import { daysBetween, toDateOnly, todayInNepal } from '../lib/dates.js';

type DoseRow = Dose & {
  vaccine: Vaccine;
  recordedBy?: Pick<User, 'name'> | null;
  verifiedBy?: Pick<User, 'name'> | null;
};
type ChildRow = Child & { doses: DoseRow[]; healthPost?: HealthPost | null };

/** A due dose whose date has passed is shown as missed even before the nightly job updates it. */
export function effectiveStatus(d: Pick<Dose, 'status' | 'dueDate'>, today = todayInNepal()) {
  return d.status === 'due' && d.dueDate < today ? 'missed' : d.status;
}

export function serializeDose(d: DoseRow, today = todayInNepal()) {
  return {
    id: d.id,
    vaccineId: d.vaccineId,
    nameEn: d.vaccine.nameEn,
    nameNe: d.vaccine.nameNe,
    shortEn: d.vaccine.shortEn,
    shortNe: d.vaccine.shortNe,
    ageLabelEn: d.vaccine.ageLabelEn,
    ageLabelNe: d.vaccine.ageLabelNe,
    visit: d.vaccine.visit,
    sortOrder: d.vaccine.sortOrder,
    dueDate: toDateOnly(d.dueDate),
    status: effectiveStatus(d, today),
    givenDate: d.givenDate ? toDateOnly(d.givenDate) : null,
    givenPlace: d.givenPlace,
    recordedAt: d.recordedAt,
    lotNumber: d.lotNumber,
    recordedBy: d.recordedBy?.name ?? null,
    verifiedBy: d.verifiedBy?.name ?? null,
    verifiedAt: d.verifiedAt,
  };
}

/** Summary used by Home, My children and the FCHV lists. */
export function summarize(doses: DoseRow[], today = todayInNepal()) {
  const sorted = [...doses].sort((a, b) => a.vaccine.sortOrder - b.vaccine.sortOrder);
  const open = sorted.filter((d) => d.status === 'due' || d.status === 'missed');
  const overdue = open.filter((d) => d.dueDate < today);
  const next = open[0];
  const nextVisit = next ? open.filter((d) => d.vaccine.visit === next.vaccine.visit) : [];
  return {
    total: doses.length,
    verified: doses.filter((d) => d.status === 'verified').length,
    givenByParent: doses.filter((d) => d.status === 'given_by_parent').length,
    done: doses.filter((d) => d.status === 'verified' || d.status === 'given_by_parent').length,
    overdueCount: overdue.length,
    nextDue: next
      ? {
          visit: next.vaccine.visit,
          ageLabelEn: next.vaccine.ageLabelEn,
          ageLabelNe: next.vaccine.ageLabelNe,
          dueDate: toDateOnly(next.dueDate),
          daysUntil: daysBetween(today, next.dueDate),
          vaccines: nextVisit.map((d) => ({ id: d.vaccineId, shortEn: d.vaccine.shortEn, shortNe: d.vaccine.shortNe })),
        }
      : null,
  };
}

export function ageInDays(dob: Date, today = todayInNepal()) {
  return daysBetween(dob, today);
}

export function serializeChild(c: ChildRow, _opts: { forStaff: boolean }) {
  const today = todayInNepal();
  return {
    id: c.id,
    name: c.name,
    sex: c.sex,
    dobAd: toDateOnly(c.dobAd),
    ageDays: ageInDays(c.dobAd, today),
    guardianName: c.guardianName,
    guardianRelation: c.guardianRelation,
    guardianPhone: c.guardianPhone,
    ward: c.ward,
    healthPost: c.healthPost
      ? {
          id: c.healthPost.id,
          name: c.healthPost.name,
          nameNe: c.healthPost.nameNe,
          phone: c.healthPost.phone,
          vaccinationDays: c.healthPost.vaccinationDays,
          latitude: c.healthPost.latitude,
          longitude: c.healthPost.longitude,
        }
      : null,
    summary: summarize(c.doses, today),
    doses: [...c.doses].sort((a, b) => a.vaccine.sortOrder - b.vaccine.sortOrder).map((d) => serializeDose(d, today)),
  };
}

export const childInclude = {
  healthPost: true,
  doses: {
    include: {
      vaccine: true,
      recordedBy: { select: { name: true } },
      verifiedBy: { select: { name: true } },
    },
  },
} as const;
