import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/utils/format.dart';
import '../../widgets/buttons.dart';
import '../../widgets/date_field.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import '../../widgets/auth_widgets.dart' show isValidPhone;

/// H10 · Register a child. The parent gets an SMS invite and sees "We found your child" (P4).
class RegisterChildScreen extends ConsumerStatefulWidget {
  const RegisterChildScreen({super.key});

  @override
  ConsumerState<RegisterChildScreen> createState() => _RegisterChildScreenState();
}

class _RegisterChildScreenState extends ConsumerState<RegisterChildScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _parent = TextEditingController();
  final _phone = TextEditingController();
  DateTime? _dob;
  String _sex = 'girl';
  String _relation = 'mother';
  bool _busy = false;
  bool _submitted = false;

  @override
  void dispose() {
    _name.dispose();
    _parent.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (!_form.currentState!.validate() || _dob == null) return;
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiProvider).post<Map<String, dynamic>>('/hp/children', {
        'name': _name.text.trim(),
        'sex': _sex,
        'dobAd': isoDate(_dob!),
        'guardianName': _parent.text.trim(),
        'guardianPhone': _phone.text,
        'relation': _relation,
      });
      ref.read(dataVersionProvider.notifier).bump();
      if (!mounted) return;
      showSnack(context, context.l10n.childRegistered(_name.text.trim()));
      context.pushReplacement('/hp/child/${res['id']}');
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = ref.watch(sessionProvider);
    final post = s is SessionLoggedIn ? s.me.activeMembership?.healthPost.localName(context.lang) : null;
    final now = today();
    return Form(
      key: _form,
      child: KPage(
        header: KHeader(title: l.registerChild, subtitle: post),
        bottom: KButton(label: l.registerSendInvite, onPressed: _submit, loading: _busy),
        children: [
          KTextField(
            label: l.childsName,
            controller: _name,
            hint: l.childsNameHint,
            textCapitalization: TextCapitalization.words,
            validator: (v) => (v ?? '').trim().isEmpty ? l.required : null,
          ),
          DateField(
            label: l.dateOfBirth,
            value: _dob,
            first: DateTime.utc(now.year - 5, now.month, now.day),
            last: now,
            onChanged: (d) => setState(() => _dob = d),
            errorText: _submitted && _dob == null ? l.required : null,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FieldLabel(l.sex),
              Row(
                children: [
                  Expanded(
                    child: OptionCard(title: l.boy, selected: _sex == 'boy', onTap: () => setState(() => _sex = 'boy')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OptionCard(
                      title: l.girl,
                      selected: _sex == 'girl',
                      onTap: () => setState(() => _sex = 'girl'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          KTextField(
            label: l.parentName,
            controller: _parent,
            textCapitalization: TextCapitalization.words,
            validator: (v) => (v ?? '').trim().isEmpty ? l.required : null,
          ),
          KSegmented<String>(
            options: [('mother', l.mother), ('father', l.father), ('guardian', l.guardian)],
            value: _relation,
            onChanged: (v) => setState(() => _relation = v),
          ),
          PhoneField(
            controller: _phone,
            label: l.parentPhone,
            validator: (v) => isValidPhone(v ?? '') ? null : l.phoneInvalid,
          ),
          InfoBox(text: l.numberLinksInfo, icon: KIcons.message),
        ],
      ),
    );
  }
}
