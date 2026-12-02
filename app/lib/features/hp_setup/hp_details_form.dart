import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n_ext.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/districts.dart';
import '../../models/models.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/form.dart';

/// Nepal's seven provinces (English, Nepali).
const nepalProvinces = <(String, String)>[
  ('Koshi', 'कोशी'),
  ('Madhesh', 'मधेश'),
  ('Bagmati', 'बागमती'),
  ('Gandaki', 'गण्डकी'),
  ('Lumbini', 'लुम्बिनी'),
  ('Karnali', 'कर्णाली'),
  ('Sudurpashchim', 'सुदूरपश्चिम'),
];

/// The fields of a health post registration (R1). Kept outside the form widget so a multi-step
/// screen keeps the values when the user goes back.
class HpDraft {
  final name = TextEditingController();
  final municipality = TextEditingController();
  final ward = TextEditingController();
  final address = TextEditingController();
  final phone = TextEditingController();
  final facilityCode = TextEditingController();
  String? type;
  String? province;
  String? district;

  HpDraft();

  factory HpDraft.from(HealthPostRef p) {
    final d = HpDraft()
      ..type = p.type
      ..province = p.province
      ..district = p.district;
    d.name.text = p.name;
    d.municipality.text = p.municipality ?? '';
    d.ward.text = p.ward?.toString() ?? '';
    d.address.text = p.address ?? '';
    d.phone.text = p.phone ?? '';
    d.facilityCode.text = p.facilityCode ?? '';
    return d;
  }

  bool get hasData => name.text.isNotEmpty || municipality.text.isNotEmpty || address.text.isNotEmpty;

  Map<String, dynamic> toJson() => {
    'name': name.text.trim(),
    'type': type,
    'province': province,
    'district': district,
    'municipality': municipality.text.trim(),
    'ward': int.tryParse(ward.text.trim()),
    'address': address.text.trim(),
    'phone': phone.text.trim(),
    if (facilityCode.text.trim().isNotEmpty) 'facilityCode': facilityCode.text.trim(),
  };

  void dispose() {
    for (final c in [name, municipality, ward, address, phone, facilityCode]) {
      c.dispose();
    }
  }
}

String hpTypeLabel(BuildContext context, String? type) {
  final l = context.l10n;
  return switch (type) {
    'phc' => l.typePhc,
    'hospital' => l.typeHospital,
    'urban_clinic' => l.typeUrbanClinic,
    _ => l.typeHealthPost,
  };
}

/// Health post name, type, province, district, municipality, ward, address and phone.
class HpDetailsForm extends StatefulWidget {
  const HpDetailsForm({super.key, required this.draft});
  final HpDraft draft;

  @override
  State<HpDetailsForm> createState() => _HpDetailsFormState();
}

class _HpDetailsFormState extends State<HpDetailsForm> {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = widget.draft;
    final v = KValidators(context);
    final ne = context.lang == 'ne';
    const gap = SizedBox(height: 16);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KTextField(
          label: l.hpName,
          controller: d.name,
          hint: l.hpNameHint,
          textCapitalization: TextCapitalization.words,
          validator: (s) => (s ?? '').trim().length < 3 ? l.required : null,
        ),
        gap,
        KDropdown<String>(
          label: l.hpType,
          value: d.type,
          hint: l.select,
          items: [
            for (final t in const ['health_post', 'phc', 'hospital', 'urban_clinic']) (t, hpTypeLabel(context, t)),
          ],
          onChanged: (s) => setState(() => d.type = s),
          validator: (s) => s == null ? l.required : null,
        ),
        gap,
        KDropdown<String>(
          label: l.province,
          value: d.province,
          hint: l.select,
          items: [for (final (en, np) in nepalProvinces) (en, ne ? np : en)],
          onChanged: (s) => setState(() => d.province = s),
          validator: (s) => s == null ? l.required : null,
        ),
        gap,
        KDropdown<String>(
          label: l.district,
          value: d.district,
          hint: l.select,
          items: [for (final (en, np) in nepalDistricts) (en, ne ? np : en)],
          onChanged: (s) => setState(() => d.district = s),
          validator: (s) => s == null ? l.required : null,
        ),
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: KTextField(
                label: l.municipality,
                controller: d.municipality,
                hint: l.municipalityHint,
                textCapitalization: TextCapitalization.words,
                validator: v.required,
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 104,
              child: KTextField(
                label: l.wardNo,
                controller: d.ward,
                hint: '5',
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                validator: (s) {
                  final n = int.tryParse((s ?? '').trim());
                  return n == null || n < 1 || n > 40 ? l.wardInvalid : null;
                },
              ),
            ),
          ],
        ),
        gap,
        KTextField(
          label: l.address,
          controller: d.address,
          hint: l.addressHint,
          keyboardType: TextInputType.streetAddress,
          validator: v.required,
        ),
        gap,
        KTextField(
          label: l.hpPhone,
          controller: d.phone,
          hint: '01-4XXXXXX',
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          validator: (s) => RegExp(r'^(0\d{6,9}|9[78]\d{8})$').hasMatch((s ?? '').trim()) ? null : l.hpPhoneInvalid,
        ),
        gap,
        KTextField(label: l.facilityCode, optional: l.optional, controller: d.facilityCode, hint: l.facilityCodeHint),
        const SizedBox(height: 8),
        Text(l.hpDetailsNote, style: KText.captionSmall),
      ],
    );
  }
}
