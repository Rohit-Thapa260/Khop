/**
 * Bikram Sambat (BS) helpers for server-side text (SMS). Month lengths for 2070–2100 BS are copied
 * from the MIT-licensed nepali_utils package (the same data the Flutter app uses).
 */
const FIRST_YEAR = 2070;
const MONTH_LENGTHS: number[][] = [
  [31, 31, 31, 32, 31, 31, 29, 30, 30, 29, 30, 30], // 2070
  [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30], // 2071
  [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30], // 2072
  [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31], // 2073
  [31, 31, 31, 32, 31, 31, 30, 29, 30, 29, 30, 30], // 2074
  [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30], // 2075
  [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 30], // 2076
  [31, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31], // 2077
  [31, 31, 31, 32, 31, 31, 30, 29, 30, 29, 30, 30], // 2078
  [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30], // 2079
  [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 30], // 2080
  [31, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31], // 2081
  [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30], // 2082
  [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30], // 2083
  [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31], // 2084
  [30, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31], // 2085
  [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30], // 2086
  [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30], // 2087
  [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31], // 2088
  [30, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31], // 2089
  [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30], // 2090
  [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30], // 2091
  [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31], // 2092
  [31, 31, 31, 32, 31, 31, 29, 30, 29, 30, 29, 31], // 2093
  [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30], // 2094
  [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30], // 2095
  [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31], // 2096
  [31, 31, 31, 32, 31, 31, 29, 30, 30, 29, 30, 30], // 2097
  [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30], // 2098
  [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30], // 2099
  [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31], // 2100
];
// 1970-01-01 BS == 1913-04-13 AD; 2070-01-01 BS is 36526 days later.
const BS_2070_EPOCH = Date.UTC(1913, 3, 13) + 36526 * 86_400_000;

export const BS_MONTHS_NE = ['बैशाख', 'जेठ', 'असार', 'साउन', 'भदौ', 'असोज', 'कात्तिक', 'मंसिर', 'पुस', 'माघ', 'फागुन', 'चैत'];
export const BS_MONTHS_EN = ['Baishakh', 'Jestha', 'Asar', 'Shrawan', 'Bhadra', 'Asoj', 'Kartik', 'Mangsir', 'Poush', 'Magh', 'Falgun', 'Chaitra'];
const DIGITS_NE = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
const WEEKDAYS_NE = ['आइतबार', 'सोमबार', 'मंगलबार', 'बुधबार', 'बिहिबार', 'शुक्रबार', 'शनिबार'];

export const toNepaliDigits = (s: string | number) => String(s).replace(/\d/g, (c) => DIGITS_NE[Number(c)]);

export type BsDate = { year: number; month: number; day: number }; // month 1..12

/** Converts an AD date (UTC midnight) to BS. Throws outside 2070–2100 BS. */
export function adToBs(ad: Date): BsDate {
  let days = Math.round((Date.UTC(ad.getUTCFullYear(), ad.getUTCMonth(), ad.getUTCDate()) - BS_2070_EPOCH) / 86_400_000);
  if (days < 0) throw new RangeError('Date before 2070 BS');
  for (let y = 0; y < MONTH_LENGTHS.length; y++) {
    for (let m = 0; m < 12; m++) {
      const len = MONTH_LENGTHS[y][m];
      if (days < len) return { year: FIRST_YEAR + y, month: m + 1, day: days + 1 };
      days -= len;
    }
  }
  throw new RangeError('Date after 2100 BS');
}

export function bsToAd(bs: BsDate): Date {
  let days = 0;
  for (let y = FIRST_YEAR; y < bs.year; y++) days += MONTH_LENGTHS[y - FIRST_YEAR].reduce((a, b) => a + b, 0);
  for (let m = 1; m < bs.month; m++) days += MONTH_LENGTHS[bs.year - FIRST_YEAR][m - 1];
  days += bs.day - 1;
  return new Date(BS_2070_EPOCH + days * 86_400_000);
}

/** "पुस १५" or "Poush 15" (no year, as used in short SMS text). */
export function formatBsShort(ad: Date, lang: 'en' | 'ne'): string {
  const bs = adToBs(ad);
  return lang === 'ne' ? `${BS_MONTHS_NE[bs.month - 1]} ${toNepaliDigits(bs.day)}` : `${BS_MONTHS_EN[bs.month - 1]} ${bs.day}`;
}

export function formatBsLong(ad: Date, lang: 'en' | 'ne'): string {
  const bs = adToBs(ad);
  return lang === 'ne'
    ? `${toNepaliDigits(bs.year)} ${BS_MONTHS_NE[bs.month - 1]} ${toNepaliDigits(bs.day)}`
    : `${bs.day} ${BS_MONTHS_EN[bs.month - 1]} ${bs.year}`;
}

export const weekdayNe = (ad: Date) => WEEKDAYS_NE[ad.getUTCDay()];
