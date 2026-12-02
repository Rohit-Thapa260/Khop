import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/format.dart';
import '../../models/models.dart';
import '../../widgets/date_field.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// One child being entered (registration step 4 + 5, Add child). Kept in the parent widget's state
/// so going back a step never loses what was typed.
class ChildDraft {
  ChildDraft();
  final name = TextEditingController();
  String sex = 'boy';
  DateTime? dob;

  /// Ticked doses (vaccine ids) and an optional date given per visit.
  final ticked = <String>{};
  final visitDates = <int, DateTime>{};

  bool get hasData => name.text.trim().isNotEmpty || dob != null || ticked.isNotEmpty;

  /// Payload for the API: `{name, sex, dobAd, givenDoses: [{vaccineId, givenDate?}]}`.
  Map<String, dynamic> toJson(List<PlanItem> plan) => {
    'name': name.text.trim(),
    'sex': sex,
    'dobAd': isoDate(dob!),
    'givenDoses': givenDoses(plan),
  };

  List<Map<String, dynamic>> givenDoses(List<PlanItem> plan) => [
    for (final p in plan)
      if (ticked.contains(p.vaccineId))
        {'vaccineId': p.vaccineId, if (visitDates[p.visit] != null) 'givenDate': isoDate(visitDates[p.visit]!)},
  ];

  void dispose() => name.dispose();
}

/// The 18-dose plan for a birth date (public endpoint, also works before the account exists).
final planProvider = FutureProvider.family<List<PlanItem>, String>((ref, dobIso) async {
  final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/vaccines/plan', query: {'dob': dobIso});
  return (r['items'] as List).map((e) => PlanItem.fromJson(e as Map<String, dynamic>)).toList();
});

/// Name, sex and date of birth (BS/AD picker; future dates are not allowed).
class ChildDetailsForm extends StatefulWidget {
  const ChildDetailsForm({super.key, required this.draft, required this.showErrors, this.onChanged});
  final ChildDraft draft;
  final bool showErrors;
  final VoidCallback? onChanged;

  @override
  State<ChildDetailsForm> createState() => _ChildDetailsFormState();
}

class _ChildDetailsFormState extends State<ChildDetailsForm> {
  void _set(VoidCallback f) {
    setState(f);
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = widget.draft;
    final now = today();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KTextField(
          label: l.childsName,
          controller: d.name,
          hint: l.childsNameHint,
          textCapitalization: TextCapitalization.words,
          validator: (v) => (v ?? '').trim().isEmpty ? l.required : null,
          onChanged: (_) => widget.onChanged?.call(),
        ),
        const SizedBox(height: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FieldLabel(l.sex),
            Row(
              children: [
                Expanded(
                  child: OptionCard(title: l.boy, selected: d.sex == 'boy', onTap: () => _set(() => d.sex = 'boy')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OptionCard(title: l.girl, selected: d.sex == 'girl', onTap: () => _set(() => d.sex = 'girl')),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        DateField(
          label: l.dateOfBirth,
          value: d.dob,
          // Khop follows children under 5; the picker never offers a future date.
          first: DateTime.utc(now.year - 5, now.month, now.day),
          last: now,
          onChanged: (v) => _set(() {
            if (d.dob != v) {
              d.ticked.clear(); // the plan changes with the birth date
              d.visitDates.clear();
            }
            d.dob = v;
          }),
          errorText: widget.showErrors && d.dob == null ? l.required : null,
        ),
        const SizedBox(height: 8),
        Text(l.dobBsAdHint, style: KText.captionSmall),
      ],
    );
  }
}

/// Doses due on or before today, grouped by age, to tick the ones already given (from the paper card).
/// Ticked doses are saved as "marked by parent" (light green) for the health post to verify.
class PastDosesChecklist extends ConsumerWidget {
  const PastDosesChecklist({super.key, required this.draft, required this.onChanged, this.alreadyRecorded = const {}});
  final ChildDraft draft;
  final VoidCallback onChanged;

  /// Doses that are already given/verified (child profile): shown as done, not tickable.
  final Set<String> alreadyRecorded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = context.lang;
    final dob = draft.dob;
    if (dob == null) return const SizedBox.shrink();
    final async = ref.watch(planProvider(isoDate(dob)));
    return async.when(
      loading: () => const SkeletonList(count: 3, height: 120),
      error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(planProvider(isoDate(dob)))),
      data: (plan) {
        final due = plan.where((p) => p.isDue).toList();
        if (due.isEmpty) return EmptyView(title: l.noPastDoses, message: l.noPastDosesDesc);
        final visits = <int, List<PlanItem>>{};
        for (final p in due) {
          visits.putIfAbsent(p.visit, () => []).add(p);
        }
        final now = today();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final entry in visits.entries) ...[
              _VisitGroup(
                title: context.visitTitle(entry.value.first.ageLabelEn, entry.value.first.ageLabel(lang)),
                doses: entry.value,
                draft: draft,
                alreadyRecorded: alreadyRecorded,
                first: dob,
                last: now,
                onChanged: onChanged,
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

class _VisitGroup extends StatelessWidget {
  const _VisitGroup({
    required this.title,
    required this.doses,
    required this.draft,
    required this.alreadyRecorded,
    required this.first,
    required this.last,
    required this.onChanged,
  });
  final String title;
  final List<PlanItem> doses;
  final ChildDraft draft;
  final Set<String> alreadyRecorded;
  final DateTime first, last;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lang = context.lang;
    final open = doses.where((d) => !alreadyRecorded.contains(d.vaccineId)).toList();
    final allTicked = open.isNotEmpty && open.every((d) => draft.ticked.contains(d.vaccineId));
    final anyTicked = open.any((d) => draft.ticked.contains(d.vaccineId));
    final visit = doses.first.visit;
    return KCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: KText.bodyLargeBold)),
              if (open.isNotEmpty)
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () {
                    if (allTicked) {
                      draft.ticked.removeAll(open.map((d) => d.vaccineId));
                    } else {
                      draft.ticked.addAll(open.map((d) => d.vaccineId));
                    }
                    onChanged();
                  },
                  child: Text(
                    allTicked ? l.clearAll : l.selectAllForAge,
                    style: KText.caption.copyWith(color: KColors.green700, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          Text(l.wasDue(context.fmt.bs(doses.first.dueDate)), style: KText.captionSmall),
          for (final d in doses)
            alreadyRecorded.contains(d.vaccineId)
                ? CheckRow(title: d.short(lang), subtitle: l.alreadyRecorded, value: true, onChanged: null)
                : CheckRow(
                    title: d.short(lang),
                    value: draft.ticked.contains(d.vaccineId),
                    onChanged: (v) {
                      v ? draft.ticked.add(d.vaccineId) : draft.ticked.remove(d.vaccineId);
                      onChanged();
                    },
                  ),
          if (anyTicked) ...[
            const SizedBox(height: 8),
            DateField(
              label: '${l.dateGiven} (${l.optional})',
              value: draft.visitDates[visit],
              first: first,
              last: last,
              onChanged: (v) {
                draft.visitDates[visit] = v;
                onChanged();
              },
            ),
          ],
        ],
      ),
    );
  }
}
