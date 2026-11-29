/**
 * Nepal National Immunisation Programme schedule used by Khop: 18 doses over 7 visits
 * (design report, Appendix A). Re-check against current MoHP guidance before real use.
 */
export type VaccineDef = {
  id: string;
  nameEn: string;
  nameNe: string;
  shortEn: string;
  shortNe: string;
  offsetUnit: 'day' | 'month';
  offsetValue: number;
  ageLabelEn: string;
  ageLabelNe: string;
  visit: number;
  sortOrder: number;
};

const v = (
  id: string, nameEn: string, nameNe: string, shortEn: string, shortNe: string,
  offsetUnit: 'day' | 'month', offsetValue: number, ageLabelEn: string, ageLabelNe: string, visit: number,
): Omit<VaccineDef, 'sortOrder'> => ({ id, nameEn, nameNe, shortEn, shortNe, offsetUnit, offsetValue, ageLabelEn, ageLabelNe, visit });

const list = [
  v('BCG', 'BCG', 'बीसीजी', 'BCG', 'बीसीजी', 'day', 0, 'At birth', 'जन्मने बित्तिकै', 1),
  v('OPV1', 'OPV 1', 'ओपीभी १', 'OPV 1', 'ओपीभी १', 'day', 42, '6 weeks', '६ हप्ता', 2),
  v('PENTA1', 'Pentavalent 1', 'पेन्टाभ्यालेन्ट १', 'Penta 1', 'पेन्टा १', 'day', 42, '6 weeks', '६ हप्ता', 2),
  v('PCV1', 'PCV 1', 'पीसीभी १', 'PCV 1', 'पीसीभी १', 'day', 42, '6 weeks', '६ हप्ता', 2),
  v('ROTA1', 'Rota 1', 'रोटा १', 'Rota 1', 'रोटा १', 'day', 42, '6 weeks', '६ हप्ता', 2),
  v('FIPV1', 'fIPV 1', 'एफआईपीभी १', 'fIPV 1', 'एफआईपीभी १', 'day', 42, '6 weeks', '६ हप्ता', 2),
  v('OPV2', 'OPV 2', 'ओपीभी २', 'OPV 2', 'ओपीभी २', 'day', 70, '10 weeks', '१० हप्ता', 3),
  v('PENTA2', 'Pentavalent 2', 'पेन्टाभ्यालेन्ट २', 'Penta 2', 'पेन्टा २', 'day', 70, '10 weeks', '१० हप्ता', 3),
  v('PCV2', 'PCV 2', 'पीसीभी २', 'PCV 2', 'पीसीभी २', 'day', 70, '10 weeks', '१० हप्ता', 3),
  v('ROTA2', 'Rota 2', 'रोटा २', 'Rota 2', 'रोटा २', 'day', 70, '10 weeks', '१० हप्ता', 3),
  v('OPV3', 'OPV 3', 'ओपीभी ३', 'OPV 3', 'ओपीभी ३', 'day', 98, '14 weeks', '१४ हप्ता', 4),
  v('PENTA3', 'Pentavalent 3', 'पेन्टाभ्यालेन्ट ३', 'Penta 3', 'पेन्टा ३', 'day', 98, '14 weeks', '१४ हप्ता', 4),
  v('FIPV2', 'fIPV 2', 'एफआईपीभी २', 'fIPV 2', 'एफआईपीभी २', 'day', 98, '14 weeks', '१४ हप्ता', 4),
  v('PCV3', 'PCV 3', 'पीसीभी ३', 'PCV 3', 'पीसीभी ३', 'month', 9, '9 months', '९ महिना', 5),
  v('MR1', 'MR 1 (measles-rubella)', 'दादुरा-रुबेला १', 'MR 1', 'एमआर १', 'month', 9, '9 months', '९ महिना', 5),
  v('JE', 'JE (Japanese encephalitis)', 'जापानी इन्सेफलाइटिस', 'JE', 'जेई', 'month', 12, '12 months', '१२ महिना', 6),
  v('MR2', 'MR 2 (measles-rubella)', 'दादुरा-रुबेला २', 'MR 2', 'एमआर २', 'month', 15, '15 months', '१५ महिना', 7),
  v('TCV', 'TCV (typhoid)', 'टाइफाइड (टीसीभी)', 'TCV', 'टीसीभी', 'month', 15, '15 months', '१५ महिना', 7),
];

export const VACCINES: VaccineDef[] = list.map((x, i) => ({ ...x, sortOrder: i + 1 }));
