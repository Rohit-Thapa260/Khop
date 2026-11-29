import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/format.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';
import 'hp_data.dart';

/// H9 · Record a dose given at the health post: pick the child, due doses are pre-ticked,
/// lot number is optional. Saved doses are verified straight away (solid green).
class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key, this.childId});
  final String? childId;

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends ConsumerState<RecordScreen> {
  final _search = TextEditingController();
  final _lot = TextEditingController();
  String _q = '';
  String? _childId;
  Set<String>? _selected;
  bool _busy = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _childId = widget.childId;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _lot.dispose();
    super.dispose();
  }

  Future<void> _save(ChildModel c) async {
    final ids = _selected!.toList();
    if (ids.isEmpty) return showSnack(context, context.l10n.selectAtLeastOne);
    setState(() => _busy = true);
    try {
      await recordDoses(ref, childId: c.id, vaccineIds: ids, lot: _lot.text);
      if (!mounted) return;
      showSnack(context, '${context.l10n.recorded} · ${c.name}');
      context.pop();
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
    final childAsync = _childId == null ? null : ref.watch(hpChildProvider(_childId!));
    final child = childAsync?.value?.data;
    final open = child?.doses.where((d) => d.status != DoseStatus.verified).toList() ?? const <Dose>[];
    if (child != null && _selected == null) {
      // Pre-tick the doses of the next visit that are due now or overdue.
      final nextVisit = child.summary.nextDue?.visit;
      _selected = open
          .where((d) => d.visit == nextVisit && !d.dueDate.isAfter(today().add(const Duration(days: 7))))
          .map((d) => d.vaccineId)
          .toSet();
    }
    final count = _selected?.length ?? 0;

    return KPage(
      header: KHeader(title: l.recordADose, subtitle: post == null ? l.today : '$post · ${l.today.toLowerCase()}'),
      bottom: child == null
          ? null
          : KButton(
              label: l.saveDoses(count),
              icon: KIcons.check,
              loading: _busy,
              onPressed: count == 0 ? null : () => _save(child),
            ),
      children: [
        if (child == null) ...[
          TextField(
            controller: _search,
            autofocus: widget.childId == null,
            style: KText.bodyLarge,
            decoration: InputDecoration(
              hintText: l.searchChildParent,
              prefixIcon: const Padding(
                padding: EdgeInsets.all(12),
                child: KIcon(KIcons.search, size: 20, color: KColors.textMuted),
              ),
            ),
            onChanged: (v) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 300), () => setState(() => _q = v.trim()));
            },
          ),
          _SearchResults(
            q: _q,
            onPick: (id) => setState(() {
              _childId = id;
              _selected = null;
            }),
          ),
        ] else ...[
          KCard(
            borderColor: KColors.green700,
            borderWidth: 2,
            onTap: widget.childId != null
                ? null
                : () => setState(() {
                    _childId = null;
                    _selected = null;
                  }),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(child.name, style: KText.bodyLargeBold),
                      Text(
                        [
                          context.ageLabel(child.ageDays),
                          if (child.guardianName != null) l.motherOf(child.guardianName!),
                        ].join(' · '),
                        style: KText.caption,
                      ),
                    ],
                  ),
                ),
                _duePill(context, child.summary),
              ],
            ),
          ),
          Overline(l.dosesGivenToday),
          if (open.isEmpty)
            EmptyView(icon: KIcons.shieldCheck, title: l.allDosesDone)
          else
            KCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Column(
                children: [
                  for (final d in open)
                    CheckRow(
                      title: d.name(context.lang).split(' (').first,
                      subtitle: d.status == DoseStatus.givenByParent ? l.markedByParent : d.ageLabel(context.lang),
                      value: _selected!.contains(d.vaccineId),
                      onChanged: (on) =>
                          setState(() => on ? _selected!.add(d.vaccineId) : _selected!.remove(d.vaccineId)),
                    ),
                ],
              ),
            ),
          KTextField(label: l.lotNumber, optional: l.optional, controller: _lot, hint: l.lotHint),
        ],
        if (childAsync?.hasError == true)
          ErrorView(error: childAsync!.error!, onRetry: () => ref.invalidate(hpChildProvider(_childId!))),
      ],
    );
  }

  Widget _duePill(BuildContext context, Summary s) {
    final l = context.l10n;
    final n = s.nextDue;
    if (n == null) return StatusPill(label: l.allDosesDone, tone: PillTone.done);
    if (n.daysUntil < 0) return StatusPill(label: l.daysLate(-n.daysUntil), tone: PillTone.overdue);
    return StatusPill(label: n.daysUntil == 0 ? l.dueToday : l.inDays(n.daysUntil), tone: PillTone.due);
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.q, required this.onPick});
  final String q;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final async = ref.watch(hpChildrenProvider(HpChildrenQuery('all', q)));
    return async.when(
      loading: () => const SkeletonList(count: 3, height: 64),
      error: (e, _) =>
          ErrorView(error: e, onRetry: () => ref.invalidate(hpChildrenProvider(HpChildrenQuery('all', q)))),
      data: (cached) {
        final items = cached.data.take(20).toList();
        if (items.isEmpty) {
          return EmptyView(icon: KIcons.search, title: l.noChildrenFound, message: l.noChildrenFoundDesc);
        }
        return Column(
          children: [
            for (final c in items) ...[
              KCard(
                radius: 14,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => onPick(c.id),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.name, style: KText.bodyMediumBold),
                          Text(
                            [
                              context.ageLabel(c.ageDays),
                              if (c.guardianName != null) l.motherOf(c.guardianName!),
                            ].join(' · '),
                            style: KText.caption,
                          ),
                        ],
                      ),
                    ),
                    const KIcon(KIcons.chevronRight, size: 20, color: KColors.textSubtle),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}
