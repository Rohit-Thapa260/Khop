import 'package:flutter/widgets.dart';

import '../l10n/gen/app_localizations.dart';
import 'utils/format.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  String get lang => Localizations.localeOf(this).languageCode;
  Fmt get fmt => Fmt(lang);

  /// "9 wks", "4 months", "2 yrs" from an age in days (as in the child switcher chips).
  String ageLabel(int days) {
    final l = l10n;
    if (days < 14) return l.ageDays(days < 0 ? 0 : days);
    // As in the design: weeks for the first 3 months, then months, then years from 1 year.
    if (days < 91) return l.ageWeeks(days ~/ 7);
    if (days < 365) return l.ageMonths((days / 30.44).round());
    return l.ageYears((days / 365.25).round());
  }

  String sexLabel(String sex) => sex == 'girl' ? l10n.girl : l10n.boy;

  String relationLabel(String? r) => switch (r) {
    'father' => l10n.father,
    'guardian' => l10n.guardian,
    'other' => l10n.relationOther,
    _ => l10n.mother,
  };

  /// "In-charge", "FCHV" or "Health worker" from a membership role or title.
  String staffRoleLabel(String role) => switch (role) {
    'in_charge' || 'incharge' => l10n.roleInCharge,
    'health_worker' => l10n.roleHealthWorker,
    _ => l10n.roleFchv,
  };

  /// Title of a visit's vaccines, e.g. "10-week vaccines" / "Birth vaccines".
  String visitTitle(String ageLabelEn, String ageLabelLocal) {
    if (ageLabelEn == 'At birth') return l10n.birthVaccines;
    if (lang == 'en') {
      final m = RegExp(r'^(\d+) (week|month)s?$').firstMatch(ageLabelEn);
      if (m != null) return '${m[1]}-${m[2]} vaccines';
    }
    return l10n.visitVaccines(ageLabelLocal);
  }
}
