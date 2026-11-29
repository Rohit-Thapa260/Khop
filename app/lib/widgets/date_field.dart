import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import '../core/utils/format.dart';
import 'buttons.dart';
import 'form.dart';
import 'k_icon.dart';

/// Date input with the BS / AD toggle from the design. The value is always an AD date
/// (the API stores dob_ad); BS is converted with nepali_utils.
class DateField extends StatefulWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.first,
    required this.last,
    this.todaySuffix = false,
    this.errorText,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime first;
  final DateTime last;
  final bool todaySuffix;
  final String? errorText;

  @override
  State<DateField> createState() => _DateFieldState();
}

class _DateFieldState extends State<DateField> {
  bool _bs = true;

  Future<void> _pick() async {
    final initial = widget.value ?? widget.last;
    final DateTime? picked = _bs
        ? await showDialog<DateTime>(
            context: context,
            builder: (_) => _BsPickerDialog(initial: initial, first: widget.first, last: widget.last),
          )
        : await showDatePicker(context: context, initialDate: initial, firstDate: widget.first, lastDate: widget.last);
    if (picked != null) widget.onChanged(DateTime.utc(picked.year, picked.month, picked.day));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final v = widget.value;
    String text;
    if (v == null) {
      text = _bs ? '${l.year} / ${l.month} / ${l.day}' : 'YYYY / MM / DD';
    } else {
      text = _bs ? f.bs(v) : f.ad(v);
      if (widget.todaySuffix && v == today()) text = '$text ${l.todaySuffix}';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: FieldLabel(widget.label)),
            SizedBox(
              width: 96,
              child: KSegmented<bool>(
                height: 30,
                options: [(true, l.bs), (false, l.ad)],
                value: _bs,
                onChanged: (b) => setState(() => _bs = b),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: '${widget.label}: $text',
          excludeSemantics: true,
          child: InkWell(
            onTap: _pick,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: KColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: widget.errorText != null ? KColors.redInk : KColors.borderSoft),
              ),
              child: Row(
                children: [
                  const KIcon(KIcons.calendar, size: 20, color: KColors.textMuted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      style: KText.bodyLarge.copyWith(color: v == null ? KColors.neutral400 : KColors.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(widget.errorText!, style: KText.captionSmall.copyWith(color: KColors.redInk)),
          ),
      ],
    );
  }
}

/// Year / month / day picker in Bikram Sambat.
class _BsPickerDialog extends StatefulWidget {
  const _BsPickerDialog({required this.initial, required this.first, required this.last});
  final DateTime initial;
  final DateTime first;
  final DateTime last;

  @override
  State<_BsPickerDialog> createState() => _BsPickerDialogState();
}

class _BsPickerDialogState extends State<_BsPickerDialog> {
  late int _y, _m, _d;
  late final int _minY = Fmt.toBs(widget.first).year;
  late final int _maxY = Fmt.toBs(widget.last).year;

  @override
  void initState() {
    super.initState();
    final b = Fmt.toBs(widget.initial);
    _y = b.year;
    _m = b.month;
    _d = b.day;
  }

  DateTime get _ad => Fmt.bsToAd(_y, _m, _d.clamp(1, Fmt.daysInBsMonth(_y, _m)));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final months = Fmt.monthNames(context.lang);
    final days = Fmt.daysInBsMonth(_y, _m);
    final ad = _ad;
    final outOfRange = ad.isBefore(widget.first) || ad.isAfter(widget.last);
    return AlertDialog(
      backgroundColor: KColors.surface,
      title: Text(l.pickDate, style: KText.h4),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          KDropdown<int>(
            label: l.year,
            value: _y,
            items: [for (var y = _maxY; y >= _minY; y--) (y, f.n(y))],
            onChanged: (v) => setState(() => _y = v ?? _y),
          ),
          const SizedBox(height: 12),
          KDropdown<int>(
            label: l.month,
            value: _m,
            items: [for (var i = 1; i <= 12; i++) (i, months[i - 1])],
            onChanged: (v) => setState(() => _m = v ?? _m),
          ),
          const SizedBox(height: 12),
          KDropdown<int>(
            key: ValueKey('d$_y-$_m'),
            label: l.day,
            value: _d.clamp(1, days),
            items: [for (var i = 1; i <= days; i++) (i, f.n(i))],
            onChanged: (v) => setState(() => _d = v ?? _d),
          ),
          const SizedBox(height: 10),
          Text(
            '${l.ad}: ${f.ad(ad)}',
            style: KText.caption.copyWith(color: outOfRange ? KColors.redInk : KColors.textMuted),
          ),
        ],
      ),
      actions: [
        KButton(
          label: l.cancel,
          variant: KButtonVariant.ghost,
          size: KButtonSize.medium,
          expand: false,
          onPressed: () => Navigator.pop(context),
        ),
        KButton(
          label: l.done,
          size: KButtonSize.medium,
          expand: false,
          onPressed: outOfRange ? null : () => Navigator.pop(context, ad),
        ),
      ],
    );
  }
}
