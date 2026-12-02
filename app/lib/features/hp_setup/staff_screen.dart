import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../widgets/cards.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';

String? _postId(WidgetRef ref) {
  final s = ref.watch(sessionProvider);
  return s is SessionLoggedIn ? s.me.activeMembership?.healthPost.id : null;
}

final staffListProvider = FutureProvider.autoDispose.family<List<StaffMember>, String>((ref, postId) async {
  final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/health-posts/$postId/staff');
  return (r['items'] as List).map((e) => StaffMember.fromJson(e as Map<String, dynamic>)).toList();
});

/// Staff (in-charge only): workers with phone, role title and status; add, deactivate,
/// reactivate and reset password. Replaces the old join-by-code and staff-request flow.
class StaffScreen extends ConsumerWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final postId = _postId(ref);
    if (postId == null) {
      return KPage(header: KHeader(title: l.staff), children: [EmptyView(title: l.errorGeneric)]);
    }
    final async = ref.watch(staffListProvider(postId));
    return KPage(
      header: KHeader(title: l.staff, subtitle: l.staffSubtitle),
      onRefresh: () async => ref.invalidate(staffListProvider(postId)),
      bottom: KButton(
        key: const Key('add-worker'),
        label: l.addWorker,
        icon: KIcons.plus,
        onPressed: () async {
          await context.push('/hp/staff/add');
          ref.invalidate(staffListProvider(postId));
        },
      ),
      children: [
        ...async.when(
          loading: () => [const SkeletonList(count: 3, height: 76)],
          error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(staffListProvider(postId)))],
          data: (items) {
            final workers = items.where((m) => m.role == 'worker').toList();
            if (workers.isEmpty) {
              return [EmptyView(icon: KIcons.users, title: l.noWorkersYet, message: l.noWorkersYetDesc)];
            }
            return [for (final w in workers) _WorkerTile(worker: w, postId: postId)];
          },
        ),
      ],
    );
  }
}

class _WorkerTile extends ConsumerWidget {
  const _WorkerTile({required this.worker, required this.postId});
  final StaffMember worker;
  final String postId;

  Future<void> _act(BuildContext context, WidgetRef ref, String action) async {
    final l = context.l10n;
    final (title, body, confirm) = switch (action) {
      'deactivate' => (l.deactivateQ(worker.name ?? ''), l.deactivateBody, l.deactivate),
      'reactivate' => (l.reactivateQ(worker.name ?? ''), null, l.reactivate),
      _ => (l.resetPasswordQ(worker.name ?? ''), l.resetPasswordBody, l.resetPassword),
    };
    if (!await confirmAction(context, title: title, body: body, confirm: confirm)) return;
    try {
      final r = await ref.read(apiProvider).patch<Map<String, dynamic>>(
        '/health-posts/$postId/staff/${worker.userId}',
        {'action': action},
      );
      ref.invalidate(staffListProvider(postId));
      if (!context.mounted) return;
      final temp = r['tempPassword'] as String?;
      if (temp != null) {
        await showTempPassword(
          context,
          title: l.newTempPassword,
          phone: worker.phone,
          password: temp,
          smsSent: false,
          onShareSms: (text) => openSms(worker.phone, text),
        );
      } else {
        showSnack(context, action == 'deactivate' ? l.workerDeactivated : l.workerReactivated);
      }
    } catch (e) {
      if (context.mounted) showSnack(context, authErrorText(context, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final w = worker;
    return KCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(
        children: [
          Avatar(Avatar.initials(w.name ?? '?')),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(w.name ?? '—', style: KText.bodyLargeBold),
                Text(
                  '${context.staffRoleLabel(w.title ?? 'fchv')} · +977 ${f.n(w.phone)}${w.ward != null ? ' · ${l.ward(f.n(w.ward!))}' : ''}',
                  style: KText.caption,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  children: [
                    StatusPill(
                      label: w.isActive ? l.statusActive : l.statusDisabled,
                      tone: w.isActive ? PillTone.done : PillTone.neutral,
                    ),
                    if (w.mustChangePassword) StatusPill(label: l.tempPasswordPending, tone: PillTone.pending),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: l.workerActions,
            icon: const Icon(Icons.more_vert, color: KColors.textMuted),
            onSelected: (a) => _act(context, ref, a),
            itemBuilder: (_) => [
              if (w.isActive)
                PopupMenuItem(value: 'deactivate', child: Text(l.deactivate))
              else
                PopupMenuItem(value: 'reactivate', child: Text(l.reactivate)),
              PopupMenuItem(value: 'reset_password', child: Text(l.resetPassword)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Add worker: full name, phone, role title. The server generates a temporary password that the
/// in-charge can copy or send by SMS; the worker sets their own password at first login.
class AddWorkerScreen extends ConsumerStatefulWidget {
  const AddWorkerScreen({super.key});

  @override
  ConsumerState<AddWorkerScreen> createState() => _AddWorkerScreenState();
}

class _AddWorkerScreenState extends ConsumerState<AddWorkerScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _ward = TextEditingController();
  String _title = 'fchv';
  bool _sendSms = true;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _ward]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _dirty => _name.text.isNotEmpty || _phone.text.isNotEmpty;

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final postId = ref.read(sessionProvider) is SessionLoggedIn
        ? (ref.read(sessionProvider) as SessionLoggedIn).me.activeMembership?.healthPost.id
        : null;
    if (postId == null) return;
    setState(() => _busy = true);
    try {
      final r = await ref.read(apiProvider).post<Map<String, dynamic>>('/health-posts/$postId/staff', {
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'title': _title,
        if (_ward.text.trim().isNotEmpty) 'ward': int.parse(_ward.text.trim()),
        'sendSms': _sendSms,
        'language': ref.read(localeProvider),
      });
      if (!mounted) return;
      final phone = _phone.text.trim();
      await showTempPassword(
        context,
        title: context.l10n.workerAdded(_name.text.trim()),
        phone: phone,
        password: r['tempPassword'] as String,
        smsSent: r['smsSent'] == true,
        onShareSms: (text) => openSms(phone, text),
      );
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showSnack(context, authErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final v = KValidators(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (!_dirty || await confirmDiscard(context)) {
          if (context.mounted) context.pop();
        }
      },
      child: Form(
        key: _form,
        child: KPage(
          header: KHeader(title: l.addWorker, onBack: () => Navigator.of(context).maybePop()),
          bottom: KButton(label: l.createAccountForWorker, onPressed: _save, loading: _busy),
          children: [
            Text(l.addWorkerIntro, style: KText.bodySmall),
            KTextField(
              label: l.fullName,
              controller: _name,
              textCapitalization: TextCapitalization.words,
              keyboardType: TextInputType.name,
              validator: v.name,
            ),
            PhoneField(controller: _phone, label: l.mobileNumber, validator: v.phone),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FieldLabel(l.roleTitle),
                KSegmented<String>(
                  options: [('fchv', l.roleFchv), ('health_worker', l.roleHealthWorker)],
                  value: _title,
                  onChanged: (s) => setState(() => _title = s),
                  height: 48,
                ),
              ],
            ),
            KTextField(
              label: l.wardYouCover,
              optional: l.optional,
              controller: _ward,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
            ),
            CheckRow(
              boxed: true,
              title: l.sendPasswordBySms,
              subtitle: l.sendPasswordBySmsDesc,
              value: _sendSms,
              onChanged: (s) => setState(() => _sendSms = s),
            ),
          ],
        ),
      ),
    );
  }
}
