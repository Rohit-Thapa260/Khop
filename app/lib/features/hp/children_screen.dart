import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/cards.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';
import 'hp_data.dart';

/// H14 · Children registered at the health post, with search and status filter.
class HpChildrenScreen extends ConsumerStatefulWidget {
  const HpChildrenScreen({super.key});

  @override
  ConsumerState<HpChildrenScreen> createState() => _HpChildrenScreenState();
}

class _HpChildrenScreenState extends ConsumerState<HpChildrenScreen> {
  String _filter = 'all';
  String _q = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final s = ref.watch(sessionProvider);
    final post = s is SessionLoggedIn ? s.me.activeMembership?.healthPost.localName(context.lang) ?? '' : '';
    final query = HpChildrenQuery(_filter, _q);
    final async = ref.watch(hpChildrenProvider(query));
    final total = ref.watch(hpChildrenProvider(const HpChildrenQuery('all', ''))).value?.data.length;
    final dash = ref.watch(dashboardProvider).value?.data;

    return KPage(
      gap: 12,
      onRefresh: () async => ref.read(dataVersionProvider.notifier).bump(),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(l.children, style: KText.h2),
          Text(total == null ? post : l.registeredCount(post, f.n(total)), style: KText.caption),
        ],
      ),
      children: [
        TextField(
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
        KSegmented<String>(
          options: [
            ('all', l.filterAll),
            ('overdue', dash == null ? l.filterOverdue : '${l.filterOverdue} (${f.n(dash.counts['overdue'] ?? 0)})'),
            ('due', dash == null ? l.filterDue : '${l.filterDue} (${f.n(dash.counts['due'] ?? 0)})'),
          ],
          value: _filter,
          onChanged: (v) => setState(() => _filter = v),
        ),
        ...async.when(
          loading: () => [const SkeletonList(count: 4, height: 80)],
          error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(hpChildrenProvider(query)))],
          data: (cached) => [
            if (cached.stale) OfflineBanner(savedAt: cached.savedAt),
            if (cached.data.isEmpty)
              EmptyView(icon: KIcons.users, title: l.noChildrenFound, message: l.noChildrenFoundDesc)
            else
              for (final c in cached.data)
                ChildCard(
                  name: c.name,
                  meta: [
                    context.ageLabel(c.ageDays),
                    if (c.guardianName != null) l.motherOf(c.guardianName!.split(' ').first),
                  ].join(' · '),
                  pill: hpChildPill(context, c.summary, c.toVerify),
                  onTap: () => context.push('/hp/child/${c.id}'),
                ),
          ],
        ),
        KButton(label: l.registerChild, icon: KIcons.plus, onPressed: () => context.push('/hp/register-child')),
      ],
    );
  }
}

StatusPill hpChildPill(BuildContext context, Summary s, int toVerify) {
  final l = context.l10n;
  final f = context.fmt;
  final n = s.nextDue;
  if (n != null && n.daysUntil < 0) return StatusPill(label: l.daysLate(-n.daysUntil), tone: PillTone.overdue);
  if (toVerify > 0) return StatusPill(label: l.needsCheck, tone: PillTone.pending);
  if (n == null) return StatusPill(label: l.allDosesDone, tone: PillTone.done);
  return StatusPill(
    label: l.dueOn(f.bs(n.dueDate, year: false)),
    tone: n.daysUntil <= 7 ? PillTone.due : PillTone.neutral,
  );
}
