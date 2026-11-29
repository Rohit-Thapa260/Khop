import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/typography.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';

final staffListProvider = FutureProvider.autoDispose<List<StaffItem>>((ref) async {
  ref.watch(dataVersionProvider);
  final me = currentMe(ref);
  final postId = me?.activeMembership?.healthPost.id;
  if (postId == null) return [];
  final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/health-posts/$postId/staff');
  return (r['items'] as List).map((e) => StaffItem.fromJson(e as Map<String, dynamic>)).toList();
});

/// H11 · Staff requests (in-charge): approve or decline people who joined with the code.
class StaffRequestsScreen extends ConsumerStatefulWidget {
  const StaffRequestsScreen({super.key});

  @override
  ConsumerState<StaffRequestsScreen> createState() => _StaffRequestsScreenState();
}

class _StaffRequestsScreenState extends ConsumerState<StaffRequestsScreen> {
  bool _showActive = false;
  final _busy = <String>{};

  Future<void> _decide(StaffItem s, String decision) async {
    setState(() => _busy.add(s.id));
    try {
      await ref.read(apiProvider).post('/staff/${s.id}/$decision');
      if (!mounted) return;
      showSnack(
        context,
        decision == 'approve' ? context.l10n.approvedMsg(s.userName ?? s.userPhone) : context.l10n.declinedMsg,
      );
      ref.invalidate(staffListProvider);
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy.remove(s.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final me = currentMeOf(ref);
    final post = me?.activeMembership?.healthPost.localName(context.lang) ?? '';
    final async = ref.watch(staffListProvider);
    final items = async.value ?? const <StaffItem>[];
    final pending = items.where((s) => s.status == 'pending').toList();
    final active = items.where((s) => s.status == 'approved').toList();
    final shown = _showActive ? active : pending;

    return KPage(
      header: KHeader(title: l.staffRequests, subtitle: l.staffRequestsSubtitle(post)),
      onRefresh: () async => ref.invalidate(staffListProvider),
      children: [
        KSegmented<bool>(
          options: [(false, l.pendingTab(f.n(pending.length))), (true, l.activeTab(f.n(active.length)))],
          value: _showActive,
          onChanged: (v) => setState(() => _showActive = v),
        ),
        if (async.isLoading && !async.hasValue)
          const SkeletonList(count: 2, height: 150)
        else if (async.hasError && !async.hasValue)
          ErrorView(error: async.error!, onRetry: () => ref.invalidate(staffListProvider))
        else if (shown.isEmpty)
          EmptyView(icon: KIcons.users, title: l.noPendingRequests, message: l.noPendingDesc)
        else
          for (final s in shown)
            _StaffCard(
              item: s,
              busy: _busy.contains(s.id),
              onDecide: (d) => _decide(s, d),
              isSelf: s.userPhone == me?.phone,
            ),
        InfoBox(text: l.staffInfo),
      ],
    );
  }
}

Me? currentMeOf(WidgetRef ref) {
  final s = ref.watch(sessionProvider);
  return s is SessionLoggedIn ? s.me : null;
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({required this.item, required this.busy, required this.onDecide, required this.isSelf});
  final StaffItem item;
  final bool busy;
  final ValueChanged<String> onDecide;
  final bool isSelf;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final meta = [
      context.staffRoleLabel(item.role),
      if (item.ward != null) l.ward(f.n(item.ward!)),
      '+977 ${f.n(item.userPhone)}',
    ].join(' · ');
    final when = item.createdAt.toLocal();
    final isToday = DateUtils.isSameDay(when, DateTime.now());
    final whenText = isToday
        ? '${l.today}, ${f.time(when)}'
        : '${f.bs(DateTime.utc(when.year, when.month, when.day), year: false)}, ${f.time(when)}';
    return KCard(
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.userName ?? '—', style: KText.bodyLargeBold),
                    Text(meta, style: KText.caption),
                    Text(l.requestedAt(whenText), style: KText.captionSmall),
                  ],
                ),
              ),
              if (item.status == 'pending') StatusPill(label: l.pending, tone: PillTone.pending),
              if (item.role == 'incharge') StatusPill(label: l.roleInCharge, tone: PillTone.done),
            ],
          ),
          if (item.status == 'pending') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: KButton(
                    label: l.decline,
                    variant: KButtonVariant.secondary,
                    size: KButtonSize.medium,
                    onPressed: busy ? null : () => onDecide('reject'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: KButton(
                    label: l.approve,
                    icon: KIcons.check,
                    size: KButtonSize.medium,
                    loading: busy,
                    onPressed: () => onDecide('approve'),
                  ),
                ),
              ],
            ),
          ] else if (!isSelf && item.role != 'incharge') ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: KButton(
                label: l.removeAccess,
                variant: KButtonVariant.ghost,
                size: KButtonSize.medium,
                expand: false,
                onPressed: busy ? null : () => onDecide('reject'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
