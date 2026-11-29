import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/districts.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// R1 · Register your health post (in-charge). Reviewed by the Khop admin before going live.
class RegisterPostScreen extends ConsumerStatefulWidget {
  const RegisterPostScreen({super.key});

  @override
  ConsumerState<RegisterPostScreen> createState() => _RegisterPostScreenState();
}

class _RegisterPostScreenState extends ConsumerState<RegisterPostScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _municipality = TextEditingController();
  final _ward = TextEditingController();
  final _facility = TextEditingController();
  final _incharge = TextEditingController();
  final _phone = TextEditingController();
  final _days = TextEditingController();
  String? _district;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(sessionProvider);
    if (s is SessionLoggedIn) _incharge.text = s.me.name ?? '';
  }

  @override
  void dispose() {
    for (final c in [_name, _municipality, _ward, _facility, _incharge, _phone, _days]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).post('/health-posts', {
        'name': _name.text.trim(),
        'inchargeName': _incharge.text.trim(),
        'district': _district,
        'municipality': _municipality.text.trim(),
        if (_ward.text.isNotEmpty) 'ward': int.parse(_ward.text),
        if (_facility.text.trim().isNotEmpty) 'facilityCode': _facility.text.trim(),
        if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
        if (_days.text.trim().isNotEmpty) 'vaccinationDays': _days.text.trim(),
      });
      await ref.read(sessionProvider.notifier).refreshMe();
      if (mounted) context.go('/hp/review');
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String? req(String? v) => (v ?? '').trim().isEmpty ? l.required : null;
    return Form(
      key: _form,
      child: KPage(
        header: KHeader(title: l.registerHealthPost, subtitle: l.forInCharge),
        bottom: KButton(label: l.submitReview, onPressed: _submit, loading: _busy),
        children: [
          Text(l.registerIntro, style: KText.bodySmall),
          KTextField(
            label: l.hpName,
            controller: _name,
            hint: l.hpNameHint,
            textCapitalization: TextCapitalization.words,
            validator: req,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: KDropdown<String>(
                  label: l.district,
                  value: _district,
                  hint: l.select,
                  items: [for (final (en, ne) in nepalDistricts) (en, context.lang == 'ne' ? ne : en)],
                  onChanged: (v) => setState(() => _district = v),
                  validator: (v) => v == null ? l.required : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: KTextField(
                  label: l.municipality,
                  controller: _municipality,
                  hint: l.municipalityHint,
                  textCapitalization: TextCapitalization.words,
                  validator: req,
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 110,
                child: KTextField(
                  label: l.wardNo,
                  controller: _ward,
                  hint: '5',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: KTextField(label: l.facilityCode, controller: _facility, hint: l.facilityCodeHint),
              ),
            ],
          ),
          KTextField(
            label: l.yourNameInCharge,
            controller: _incharge,
            hint: l.inChargeHint,
            textCapitalization: TextCapitalization.words,
            validator: req,
          ),
          KTextField(
            label: l.hpPhone,
            optional: l.optional,
            controller: _phone,
            hint: '01-4XXXXXX',
            keyboardType: TextInputType.phone,
          ),
          KTextField(label: l.vaccinationDays, optional: l.optional, controller: _days, hint: l.vaccinationDaysHint),
          _PhotoTile(onTap: () => showSnack(context, l.photoNotAvailable)),
        ],
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: CustomPaint(
        painter: _DashedBorder(),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: KColors.green50, borderRadius: BorderRadius.circular(10)),
                child: const Center(child: KIcon(KIcons.camera, size: 20, color: KColors.green700)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.photoLetter, style: KText.bodyMediumBold),
                    Text(l.photoLetterDesc, style: KText.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dashed rounded border (Figma uses a dashed stroke for upload tiles).
class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = KColors.neutral400
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
