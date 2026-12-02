import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/links.dart';
import '../../models/models.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';
import '../hp_setup/hp_details_form.dart';

const adminStatuses = ['pending', 'approved', 'rejected', 'suspended'];

final adminPostsProvider = FutureProvider.autoDispose
    .family<({List<AdminPost> items, Map<String, int> counts}), String>((ref, status) async {
      ref.watch(dataVersionProvider);
      final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/admin/health-posts', query: {'status': status});
      return (
        items: (r['items'] as List).map((e) => AdminPost.fromJson(e as Map<String, dynamic>)).toList(),
        counts: (r['counts'] as Map).map((k, v) => MapEntry(k as String, v as int)),
      );
    });

final adminPostProvider = FutureProvider.autoDispose.family<AdminPost, String>((ref, id) async {
  ref.watch(dataVersionProvider);
  return AdminPost.fromJson(await ref.read(apiProvider).get<Map<String, dynamic>>('/admin/health-posts/$id'));
});

String statusLabel(BuildContext context, String? s) {
  final l = context.l10n;
  return switch (s) {
    'approved' => l.statusApproved,
    'rejected' => l.statusRejected,
    'suspended' => l.statusSuspended,
    _ => l.statusPending,
  };
}

PillTone statusTone(String? s) => switch (s) {
  'approved' => PillTone.done,
  'rejected' || 'suspended' => PillTone.overdue,
  _ => PillTone.pending,
};

/// Khop admin home: Pending, Approved, Rejected and Suspended health posts with counts.
/// Not in Figma; built from the Figma components and only reachable by the admin role.
class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  String _status = 'pending';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final async = ref.watch(adminPostsProvider(_status));
    final counts = async.value?.counts ?? const <String, int>{};
    return ExitGuard(
      child: KPage(
        header: KHeader(
          title: l.adminHome,
          subtitle: l.admin,
          showBack: false,
          trailing: KIconButton(
            icon: KIcons.user,
            semanticLabel: l.profile,
            onPressed: () => context.push('/admin/profile'),
          ),
        ),
        onRefresh: () async => ref.invalidate(adminPostsProvider(_status)),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final s in adminStatuses) ...[
                  ChoiceChip(
                    key: Key('admin-tab-$s'),
                    label: Text('${statusLabel(context, s)} (${context.fmt.n(counts[s] ?? 0)})'),
                    selected: _status == s,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() => _status = s),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          ...async.when(
            loading: () => [const SkeletonList(count: 3, height: 96)],
            error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(adminPostsProvider(_status)))],
            data: (d) => d.items.isEmpty
                ? [EmptyView(icon: KIcons.shieldCheck, title: l.noPostsInTab(statusLabel(context, _status)))]
                : [for (final p in d.items) _PostCard(item: p)],
          ),
        ],
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.item});
  final AdminPost item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final p = item.post;
    return KCard(
      onTap: () => context.push('/admin/posts/${p.id}'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: KText.bodyLargeBold),
                Text(
                  [
                    hpTypeLabel(context, p.type),
                    if (p.ward != null) l.ward(f.n(p.ward!)),
                    ?p.municipality,
                    ?p.district,
                  ].join(' · '),
                  style: KText.caption,
                ),
                if (item.inChargeName != null)
                  Text('${item.inChargeName} · +977 ${f.n(item.inChargePhone ?? '')}', style: KText.captionSmall),
              ],
            ),
          ),
          StatusPill(label: statusLabel(context, p.status), tone: statusTone(p.status)),
          const SizedBox(width: 4),
          const KIcon(KIcons.chevronRight, size: 20, color: KColors.textMuted),
        ],
      ),
    );
  }
}

/// Health post detail for the admin: every registration field, the in-charge, and Approve /
/// Reject (with a reason) / Suspend / Reinstate / Reset in-charge password, each confirmed.
class AdminPostScreen extends ConsumerStatefulWidget {
  const AdminPostScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<AdminPostScreen> createState() => _AdminPostScreenState();
}

class _AdminPostScreenState extends ConsumerState<AdminPostScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      ref.read(dataVersionProvider.notifier).bump();
      if (mounted) showSnack(context, done);
    } catch (e) {
      if (mounted) showSnack(context, authErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approve(AdminPost p, {bool reinstate = false}) async {
    final l = context.l10n;
    if (!await confirmAction(
      context,
      title: reinstate ? l.reinstateQ(p.post.name) : l.approveQ(p.post.name),
      body: l.approveBody,
      confirm: reinstate ? l.reinstate : l.approve,
    )) {
      return;
    }
    await _run(() => ref.read(apiProvider).post('/admin/health-posts/${p.post.id}/approve'), l.postApproved);
  }

  Future<void> _reject(AdminPost p) async {
    final l = context.l10n;
    final reason = await _askReason(context, title: l.rejectQ(p.post.name), required: true);
    if (reason == null) return;
    await _run(
      () => ref.read(apiProvider).post('/admin/health-posts/${p.post.id}/reject', {'reason': reason}),
      l.postRejected,
    );
  }

  Future<void> _suspend(AdminPost p) async {
    final l = context.l10n;
    final reason = await _askReason(context, title: l.suspendQ(p.post.name), required: false, body: l.suspendBody);
    if (reason == null) return;
    await _run(
      () => ref.read(apiProvider).post('/admin/health-posts/${p.post.id}/suspend', {
        if (reason.isNotEmpty) 'reason': reason,
      }),
      l.postSuspended,
    );
  }

  Future<void> _resetInCharge(AdminPost p) async {
    final l = context.l10n;
    if (p.inChargeId == null) return;
    if (!await confirmAction(
      context,
      title: l.resetPasswordQ(p.inChargeName ?? ''),
      body: l.resetPasswordBody,
      confirm: l.resetPassword,
    )) {
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await ref.read(apiProvider).post<Map<String, dynamic>>('/admin/users/${p.inChargeId}/reset-password');
      if (!mounted) return;
      await showTempPassword(
        context,
        title: l.newTempPassword,
        phone: p.inChargePhone ?? '',
        password: r['tempPassword'] as String,
        smsSent: false,
        onShareSms: (text) => openSms(p.inChargePhone ?? '', text),
      );
    } catch (e) {
      if (mounted) showSnack(context, authErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final async = ref.watch(adminPostProvider(widget.id));
    return async.when(
      loading: () => KPage(
        header: KHeader(title: l.healthPost),
        children: const [SkeletonList(count: 4, height: 64)],
      ),
      error: (e, _) => KPage(
        header: KHeader(title: l.healthPost),
        children: [ErrorView(error: e, onRetry: () => ref.invalidate(adminPostProvider(widget.id)))],
      ),
      data: (d) {
        final p = d.post;
        final rows = <(String, String?)>[
          (l.hpType, hpTypeLabel(context, p.type)),
          (l.province, p.province),
          (l.district, p.district),
          (l.municipality, p.municipality),
          (l.wardNo, p.ward == null ? null : f.n(p.ward!)),
          (l.address, p.address),
          (l.hpPhone, p.phone),
          (l.facilityCode, p.facilityCode),
          (l.submittedOn, f.bs(d.createdAt)),
        ];
        return KPage(
          header: KHeader(title: p.name, subtitle: statusLabel(context, p.status)),
          onRefresh: () async => ref.invalidate(adminPostProvider(widget.id)),
          bottom: _actions(context, d),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: StatusPill(label: statusLabel(context, p.status), tone: statusTone(p.status)),
            ),
            if ((p.rejectionReason ?? '').isNotEmpty)
              InfoBox(text: l.rejectionReason(p.rejectionReason!), tone: InfoTone.red),
            KCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Overline(l.registrationDetails),
                  const SizedBox(height: 8),
                  for (final (k, v) in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 120, child: Text(k, style: KText.caption)),
                          Expanded(child: Text(v == null || v.isEmpty ? '—' : v, style: KText.bodyMedium)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            KCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Overline(l.roleInCharge),
                  const SizedBox(height: 8),
                  Text(d.inChargeName ?? '—', style: KText.bodyLargeBold),
                  if (d.inChargePhone != null) ...[
                    Text('+977 ${f.n(d.inChargePhone!)}', style: KText.caption),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: KButton(
                            label: l.call,
                            icon: KIcons.phone,
                            size: KButtonSize.medium,
                            variant: KButtonVariant.secondary,
                            onPressed: () => callPhone(d.inChargePhone!),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: KButton(
                            label: l.resetPassword,
                            size: KButtonSize.medium,
                            variant: KButtonVariant.secondary,
                            onPressed: _busy ? null : () => _resetInCharge(d),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (d.approvedBy != null) Text(l.approvedByAdmin(d.approvedBy!), style: KText.captionSmall),
          ],
        );
      },
    );
  }

  Widget? _actions(BuildContext context, AdminPost d) {
    final l = context.l10n;
    switch (d.post.status) {
      case 'pending':
        return Row(
          children: [
            Expanded(
              child: KButton(
                key: const Key('admin-reject'),
                label: l.reject,
                variant: KButtonVariant.secondary,
                onPressed: _busy ? null : () => _reject(d),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KButton(
                key: const Key('admin-approve'),
                label: l.approve,
                icon: KIcons.check,
                loading: _busy,
                onPressed: () => _approve(d),
              ),
            ),
          ],
        );
      case 'approved':
        return KButton(
          label: l.suspend,
          variant: KButtonVariant.secondary,
          loading: _busy,
          onPressed: () => _suspend(d),
        );
      case 'suspended':
        return KButton(label: l.reinstate, loading: _busy, onPressed: () => _approve(d, reinstate: true));
      default:
        return null; // rejected: waiting for the in-charge to resubmit
    }
  }
}

/// Asks for a reason (required for Reject). Returns null when cancelled.
Future<String?> _askReason(BuildContext context, {required String title, required bool required, String? body}) {
  final l = context.l10n;
  final c = TextEditingController();
  final form = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: KText.h4),
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (body != null) ...[Text(body, style: KText.bodySmall), const SizedBox(height: 12)],
            KTextField(
              label: required ? l.reason : '${l.reason} (${l.optional})',
              controller: c,
              maxLines: 3,
              hint: l.reasonHint,
              validator: (v) => required && (v ?? '').trim().length < 3 ? l.reasonRequired : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
        TextButton(
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(ctx, c.text.trim());
          },
          child: Text(l.confirm),
        ),
      ],
    ),
  );
}
