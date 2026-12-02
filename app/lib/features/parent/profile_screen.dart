import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/push/push_service.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/cards.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import 'parent_data.dart';

final reminderSettingsProvider = FutureProvider<ReminderSettings>((ref) async {
  ref.watch(dataVersionProvider);
  final r = await cachedGet(
    ref,
    'reminder-settings',
    '/reminder-settings',
    (j) => ReminderSettings.fromJson(j as Map<String, dynamic>),
  );
  return r.data;
});

/// P13 · Profile (parent) with the language switch. Staff reuse it with their own menu.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final s = ref.watch(sessionProvider);
    if (s is! SessionLoggedIn) return const SizedBox.shrink();
    final me = s.me;
    final isStaff = me.isStaff;
    final isAdmin = me.isAdmin;
    final isParent = me.isParent;
    final lang = ref.watch(localeProvider);
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    final kids = isParent ? ref.watch(childrenProvider).value?.data : null;
    final settings = isParent ? ref.watch(reminderSettingsProvider).value : null;
    final post = isStaff
        ? me.membership?.healthPost.localName(context.lang)
        : (me.preferredHealthPost ?? kids?.map((c) => c.healthPost).whereType<HealthPostRef>().firstOrNull)?.localName(
            context.lang,
          );

    String reminderValue(ReminderSettings r) {
      final parts = <String>[
        if (r.daysBefore > 0) l.daysBefore(r.daysBefore),
        if (r.dayBeforeOn && r.daysBefore != 1) l.daysBefore(1),
        if (r.onDayOn) l.onTheDay,
      ];
      final ch = [if (r.pushOn) l.appNotification, if (r.smsOn) 'SMS'].join(' + ');
      return [parts.join(', '), ch].where((e) => e.isNotEmpty).join(' · ');
    }

    final roleLabel = isAdmin
        ? l.admin
        : isStaff
        ? context.staffRoleLabel(me.isInCharge ? 'in_charge' : (me.membership?.title ?? 'fchv'))
        : l.parentLabel;

    final canPop = Navigator.canPop(context);
    return KPage(
      header: canPop
          ? KHeader(title: l.profile)
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l.profile, style: KText.h2),
            ),
      children: [
        KCard(
          onTap: () => _editName(context, ref, me.name),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(color: KColors.green700, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(Avatar.initials(me.name ?? '?'), style: KText.h4.copyWith(color: KColors.surface)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(me.name ?? l.editName, style: KText.bodyLargeBold),
                    Text('$roleLabel · +977 ${f.n(me.phone)}', style: KText.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
        KCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (isParent)
                MenuRow(
                  icon: KIcons.users,
                  label: l.myChildren,
                  value: l.childrenCount(kids?.length ?? me.childrenCount),
                  onTap: () => context.go('/children'),
                ),
              if (!isAdmin)
                MenuRow(
                  icon: KIcons.mapPin,
                  label: l.myHealthPost,
                  value: post ?? '—',
                  onTap: isParent ? () => context.push('/health-posts') : null,
                ),
              if (isStaff && me.activeMembership?.isInCharge == true)
                MenuRow(icon: KIcons.users, label: l.staff, onTap: () => context.push('/hp/staff')),
              if (isParent)
                MenuRow(
                  icon: KIcons.bell,
                  label: l.remindersMenu,
                  value: settings == null ? null : reminderValue(settings),
                  onTap: () => context.push('/reminders'),
                ),
              MenuRow(
                icon: KIcons.message,
                label: l.notifications,
                value: unread > 0 ? '${f.n(unread)} ${l.pending.toLowerCase()}' : null,
                onTap: () => context.push('/notifications'),
              ),
              MenuRow(
                key: const Key('profile-change-password'),
                icon: KIcons.shieldCheck,
                label: l.changePassword,
                onTap: () => context.push('/change-password'),
              ),
              MenuRow(
                icon: KIcons.info,
                label: l.language,
                value: lang == 'ne' ? 'नेपाली' : 'English',
                onTap: () => _pickLanguage(context, ref, lang),
              ),
              MenuRow(
                icon: KIcons.shieldCheck,
                label: l.privacyData,
                value: l.privacyDataValue,
                last: true,
                onTap: null,
                trailing: const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        KButton(
          label: l.logout,
          variant: KButtonVariant.secondary,
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text(l.logoutConfirm, style: KText.h4),
                actions: [
                  KButton(
                    label: l.cancel,
                    variant: KButtonVariant.ghost,
                    size: KButtonSize.medium,
                    expand: false,
                    onPressed: () => Navigator.pop(c, false),
                  ),
                  KButton(
                    label: l.logout,
                    size: KButtonSize.medium,
                    expand: false,
                    onPressed: () => Navigator.pop(c, true),
                  ),
                ],
              ),
            );
            if (ok == true) {
              await ref.read(sessionProvider.notifier).logout(fcmToken: ref.read(pushServiceProvider).token);
            }
          },
        ),
        Center(child: Text(l.appVersion(AppConfig.version), style: KText.captionSmall)),
      ],
    );
  }

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref, String current) async {
    final l = context.l10n;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: KColors.surface,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.language, style: KText.h4),
              const SizedBox(height: 12),
              OptionCard(title: 'नेपाली', selected: current == 'ne', onTap: () => Navigator.pop(c, 'ne')),
              const SizedBox(height: 10),
              OptionCard(title: 'English', selected: current == 'en', onTap: () => Navigator.pop(c, 'en')),
            ],
          ),
        ),
      ),
    );
    if (picked != null) await ref.read(localeProvider.notifier).set(picked);
  }

  Future<void> _editName(BuildContext context, WidgetRef ref, String? name) async {
    final value = await showDialog<String>(
      context: context,
      builder: (c) => _EditNameDialog(initialName: name),
    );
    if (value == null || value.isEmpty) return;
    try {
      final me = await ref.read(apiProvider).patch<Map<String, dynamic>>('/me', {'name': value});
      ref.read(sessionProvider.notifier).setMe(Me.fromJson(me));
    } catch (e) {
      if (context.mounted) showSnack(context, errorText(context, e));
    }
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({this.initialName});
  final String? initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialName ?? '');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.editName, style: KText.h4),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        style: KText.bodyLarge,
      ),
      actions: [
        KButton(
          label: l.cancel,
          variant: KButtonVariant.ghost,
          size: KButtonSize.medium,
          expand: false,
          onPressed: () => Navigator.pop(context),
        ),
        KButton(
          label: l.save,
          size: KButtonSize.medium,
          expand: false,
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
        ),
      ],
    );
  }
}
