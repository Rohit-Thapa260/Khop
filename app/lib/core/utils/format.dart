import 'package:nepali_utils/nepali_utils.dart';

/// Formatting helpers that follow the app language: Bikram Sambat dates and Devanagari numerals
/// in Nepali, BS dates with Latin numerals in English (the design shows BS dates in both).
class Fmt {
  const Fmt(this.lang);
  final String lang; // 'en' | 'ne'

  bool get ne => lang == 'ne';

  static const _monthsEn = [
    'Baisakh',
    'Jestha',
    'Asar',
    'Shrawan',
    'Bhadra',
    'Asoj',
    'Kartik',
    'Mangsir',
    'Poush',
    'Magh',
    'Falgun',
    'Chaitra',
  ];
  static const _monthsNe = [
    'बैशाख',
    'जेठ',
    'असार',
    'साउन',
    'भदौ',
    'असोज',
    'कात्तिक',
    'मंसिर',
    'पुस',
    'माघ',
    'फागुन',
    'चैत',
  ];

  static List<String> monthNames(String lang) => lang == 'ne' ? _monthsNe : _monthsEn;

  /// Latin digits to Devanagari when the language is Nepali.
  String n(Object value) => ne ? Devanagari.toNepaliDigits('$value') : '$value';

  static NepaliDateTime toBs(DateTime ad) => NepaliDateTime.fromDateTime(DateTime.utc(ad.year, ad.month, ad.day));

  static DateTime bsToAd(int year, int month, int day) {
    final d = NepaliDateTime.utc(year, month, day).toDateTime();
    return DateTime.utc(d.year, d.month, d.day);
  }

  static int daysInBsMonth(int year, int month) {
    final first = bsToAd(year, month, 1);
    final next = month == 12 ? bsToAd(year + 1, 1, 1) : bsToAd(year, month + 1, 1);
    return next.difference(first).inDays;
  }

  /// "Asoj 22, 2083" / "असोज २२, २०८३"
  String bs(DateTime ad, {bool year = true}) {
    final b = toBs(ad);
    final m = monthNames(lang)[b.month - 1];
    return year ? '$m ${n(b.day)}, ${n(b.year)}' : '$m ${n(b.day)}';
  }

  /// "Baisakh 2084" (month + year only), used for far-away milestones.
  String bsMonthYear(DateTime ad) {
    final b = toBs(ad);
    return '${monthNames(lang)[b.month - 1]} ${n(b.year)}';
  }

  /// "29 Nov 2026" in AD for the secondary line.
  String ad(DateTime d) {
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${n(d.day)} ${m[d.month - 1]} ${n(d.year)}';
  }

  String time(DateTime t) {
    final l = t.toLocal();
    final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
    final mm = l.minute.toString().padLeft(2, '0');
    final ap = l.hour < 12 ? (ne ? 'बिहान' : 'AM') : (ne ? 'बेलुका' : 'PM');
    return ne ? '$ap ${n(h)}:${n(mm)}' : '$h:$mm $ap';
  }
}

/// Parses "YYYY-MM-DD" into a UTC date.
DateTime parseDate(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Today's date (local calendar day) as UTC midnight, to compare with API dates.
DateTime today() {
  final n = DateTime.now();
  return DateTime.utc(n.year, n.month, n.day);
}
