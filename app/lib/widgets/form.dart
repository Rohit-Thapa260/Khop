import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import 'k_icon.dart';

/// Label above a field, as in the Figma form fields.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.optional});
  final String text;
  final String? optional;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text.rich(TextSpan(text: text, style: KText.labelMedium, children: [
          if (optional != null) TextSpan(text: ' · $optional', style: KText.caption),
        ])),
      );
}

class KTextField extends StatelessWidget {
  const KTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.optional,
    this.keyboardType,
    this.validator,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
    this.maxLines = 1,
    this.prefix,
    this.suffix,
    this.style,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? optional;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final Widget? prefix;
  final Widget? suffix;
  final TextStyle? style;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label, optional: optional),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            validator: validator,
            inputFormatters: inputFormatters,
            textCapitalization: textCapitalization,
            onChanged: onChanged,
            maxLines: maxLines,
            autofocus: autofocus,
            style: style ?? KText.bodyLarge,
            decoration: InputDecoration(hintText: hint, prefixIcon: prefix, suffixIcon: suffix),
          ),
        ],
      );
}

/// "+977 | 98XXXXXXXX" phone field.
class PhoneField extends StatelessWidget {
  const PhoneField({super.key, required this.controller, required this.label, this.validator, this.onSubmitted});
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label),
          TextFormField(
            controller: controller,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onSubmitted?.call(),
            validator: validator,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
            style: KText.bodyLarge,
            decoration: InputDecoration(
              hintText: '98XXXXXXXX',
              prefixIcon: Container(
                width: 64,
                margin: const EdgeInsets.only(right: 10),
                decoration: const BoxDecoration(border: Border(right: BorderSide(color: KColors.borderSoft))),
                alignment: Alignment.center,
                child: Text('+977', style: KText.bodyLarge.copyWith(color: KColors.textMuted)),
              ),
            ),
          ),
        ],
      );
}

/// Selectable card with a radio and an optional description ("Parent / guardian").
class OptionCard extends StatelessWidget {
  const OptionCard({super.key, required this.title, this.subtitle, required this.selected, required this.onTap});
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(16);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: KColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: r,
          side: BorderSide(color: selected ? KColors.green700 : KColors.borderSoft, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: subtitle == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                children: [
                  _Radio(selected: selected),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: KText.bodyMediumBold),
                        if (subtitle != null) Text(subtitle!, style: KText.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});
  final bool selected;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: selected ? KColors.green700 : KColors.borderStrong, width: 2),
          ),
          child: selected
              ? Center(child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: KColors.green700, shape: BoxShape.circle)))
              : null,
        ),
      );
}

/// Square checkbox row with title and optional caption (vaccine pick lists, "Some vaccines already given").
class CheckRow extends StatelessWidget {
  const CheckRow({super.key, required this.title, this.subtitle, required this.value, required this.onChanged, this.trailing, this.boxed = false});
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? trailing;
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    final row = InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: boxed ? 14 : 4, vertical: 8),
          child: Row(
            children: [
              _Box(value: value, enabled: onChanged != null),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: KText.bodyMediumSemibold.copyWith(color: onChanged == null ? KColors.textSubtle : KColors.ink)),
                    if (subtitle != null) Text(subtitle!, style: KText.caption),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
    final semantic = Semantics(checked: value, enabled: onChanged != null, child: row);
    if (!boxed) return semantic;
    return Container(
      decoration: BoxDecoration(color: KColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: KColors.border)),
      child: semantic,
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.value, required this.enabled});
  final bool value;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: value ? (enabled ? KColors.green700 : KColors.green300) : KColors.surface,
          borderRadius: BorderRadius.circular(6),
          border: value ? null : Border.all(color: KColors.borderStrong, width: 1.5),
        ),
        child: value ? const Center(child: KIcon(KIcons.check, size: 16, color: KColors.surface)) : null,
      );
}

/// Row with a label, optional caption and a switch (Reminder settings).
class ToggleRow extends StatelessWidget {
  const ToggleRow({super.key, required this.title, this.subtitle, required this.value, required this.onChanged});
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: InkWell(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: KText.bodyMediumSemibold),
                        if (subtitle != null) Text(subtitle!, style: KText.caption),
                      ],
                    ),
                  ),
                  Switch(value: value, onChanged: onChanged),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Figma "Segmented control": grey track, white selected segment.
class KSegmented<T> extends StatelessWidget {
  const KSegmented({super.key, required this.options, required this.value, required this.onChanged, this.height = 38});
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: KColors.segment, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            for (final (v, label) in options)
              Expanded(
                child: Semantics(
                  selected: v == value,
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(v),
                    child: Padding(
                      // keeps a 48 dp touch target around the 38 px segment
                      padding: const EdgeInsets.symmetric(vertical: 0),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: height < 48 ? 48 - 8 : height,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: v == value ? KColors.surface : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: v == value ? KText.labelMediumBold : KText.labelMedium.copyWith(color: KColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// Dropdown styled like the text fields.
class KDropdown<T> extends StatelessWidget {
  const KDropdown({super.key, required this.label, required this.items, required this.value, required this.onChanged, this.hint, this.validator, this.optional});
  final String label;
  final List<(T, String)> items;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String? hint;
  final String? optional;
  final String? Function(T?)? validator;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label, optional: optional),
          DropdownButtonFormField<T>(
            initialValue: value,
            isExpanded: true,
            validator: validator,
            menuMaxHeight: 360,
            icon: const KIcon(KIcons.chevronDown, size: 20),
            hint: hint == null ? null : Text(hint!, style: KText.bodyMedium.copyWith(color: KColors.neutral400)),
            style: KText.bodyLarge,
            borderRadius: BorderRadius.circular(12),
            items: [for (final (v, l) in items) DropdownMenuItem(value: v, child: Text(l, overflow: TextOverflow.ellipsis))],
            onChanged: onChanged,
          ),
        ],
      );
}

/// Six boxes for the OTP (P3). Uses one hidden TextField so paste and SMS autofill work.
class OtpInput extends StatefulWidget {
  const OtpInput({super.key, required this.controller, this.onCompleted, this.error = false, this.digitBuilder});
  final TextEditingController controller;
  final ValueChanged<String>? onCompleted;
  final bool error;
  final String Function(String)? digitBuilder;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _changed() {
    setState(() {});
    if (widget.controller.text.length == 6) widget.onCompleted?.call(widget.controller.text);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    return GestureDetector(
      onTap: () => _focus.requestFocus(),
      child: Stack(
        children: [
          // Invisible field receives input, autofill and paste.
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: 56,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                showCursor: false,
                enableInteractiveSelection: false,
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 48 / 56,
                    child: Container(
                      decoration: BoxDecoration(
                        color: KColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: widget.error
                              ? KColors.redInk
                              : (i == text.length && _focus.hasFocus) ? KColors.green700 : KColors.borderSoft,
                          width: (i == text.length && _focus.hasFocus) || widget.error ? 2 : 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        i < text.length ? (widget.digitBuilder?.call(text[i]) ?? text[i]) : '',
                        style: KText.h3,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
