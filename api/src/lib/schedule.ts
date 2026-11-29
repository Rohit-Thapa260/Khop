import { addDays, addMonths } from './dates.js';

export type ScheduleVaccine = { id: string; offsetUnit: 'day' | 'month'; offsetValue: number };

/** Due date of a vaccine for a child born on `dobAd` (AD, UTC-midnight). */
export function dueDateFor(dobAd: Date, v: ScheduleVaccine): Date {
  return v.offsetUnit === 'day' ? addDays(dobAd, v.offsetValue) : addMonths(dobAd, v.offsetValue);
}

/** The full dose plan for a child: one row per vaccine. */
export function buildSchedule(dobAd: Date, vaccines: ScheduleVaccine[]) {
  return vaccines.map((v) => ({ vaccineId: v.id, dueDate: dueDateFor(dobAd, v) }));
}
