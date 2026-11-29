import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/format.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/date_field.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import 'parent_data.dart';

/// P5 · Add a child. The 18 doses are generated on the server from the birth date (BS or AD).
class AddChildScreen extends ConsumerStatefulWidget {
  const AddChildScreen({super.key});

  @override
  ConsumerState<AddChildScreen> createState() => _AddChildScreenState();
}

class _AddChildScreenState extends ConsumerState<AddChildScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _parentName = TextEditingController();
  DateTime? _dob;
  String _sex = 'boy';
  String _relation = 'mother';
  String? _postId;
  bool _someGiven = false;
  bool _busy = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(sessionProvider);
    if (s is SessionLoggedIn) _parentName.text = s.me.name ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _parentName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (!_form.currentState!.validate() || _dob == null) return;
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiProvider).post<Map<String, dynamic>>('/children', {
        'name': _name.text.trim(),
        'sex': _sex,
        'dobAd': isoDate(_dob!),
        'relation': _relation,
        'healthPostId': ?_postId,
        if (_parentName.text.trim().isNotEmpty) 'guardianName': _parentName.text.trim(),
      });
      final child = ChildModel.fromJson(res);
      ref.invalidate(childrenProvider);
      ref.read(selectedChildIdProvider.notifier).select(child.id);
      await ref.read(sessionProvider.notifier).refreshMe();
      if (!mounted) return;
      context.go(_someGiven ? '/schedule?pickGiven=1' : '/home');
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final me = currentMeOrNull(ref);
    final first = me?.childrenCount == 0;
    final posts = ref.watch(healthPostsProvider).value?.data ?? const <HealthPostItem>[];
    final now = today();
    return Form(
      key: _form,
      child: KPage(
        header: KHeader(title: l.addChild, onBack: first ? () => ref.read(sessionProvider.notifier).logout() : null),
        bottom: KButton(label: l.createCard, onPressed: _submit, loading: _busy),
        children: [
          Text(l.addChildIntro, style: KText.bodySmall),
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
          KDropdown<String?>(
            label: l.healthPost,
            value: _postId,
            hint: l.selectHealthPost,
            items: [for (final p in posts) (p.id, p.localName(context.lang)), (null, l.noHealthPostYet)],
            onChanged: (v) => setState(() => _postId = v),
          ),
          if (me?.name == null || me!.childrenCount == 0) ...[
            KTextField(
              label: l.yourName,
              optional: l.optional,
              controller: _parentName,
              textCapitalization: TextCapitalization.words,
            ),
            KSegmented<String>(
              options: [('mother', l.mother), ('father', l.father), ('guardian', l.guardian)],
              value: _relation,
              onChanged: (v) => setState(() => _relation = v),
            ),
          ],
          CheckRow(
            boxed: true,
            title: l.someGiven,
            subtitle: l.someGivenDesc,
            value: _someGiven,
            onChanged: (v) => setState(() => _someGiven = v),
          ),
        ],
      ),
    );
  }
}

Me? currentMeOrNull(WidgetRef ref) {
  final s = ref.watch(sessionProvider);
  return s is SessionLoggedIn ? s.me : null;
}
