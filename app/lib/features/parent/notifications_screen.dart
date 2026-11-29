import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/push/push_service.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';
import '../../widgets/states.dart';

final notificationsProvider = FutureProvider.autoDispose<Cached<List<NotificationItem>>>((ref) async {
  ref.watch(dataVersionProvider);
  return cachedGet(
    ref,
    'notifications',
    '/notifications',
    (j) => ((j as Map)['items'] as List).map((e) => NotificationItem.fromJson(e as Map<String, dynamic>)).toList(),
  );
});

/// P9 · Notifications with unread dots; tapping one marks it read and opens the right screen.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, NotificationItem n) async {
    if (n.unread) {
      try {
        await ref.read(apiProvider).post('/notifications/${n.id}/read');
        ref.invalidate(notificationsProvider);
        ref.invalidate(unreadCountProvider);
      } catch (_) {}
    }
    final route = n.route;
    if (route != null && context.mounted) context.push(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final async = ref.watch(notificationsProvider);
    final s = ref.watch(sessionProvider);
    final isParent = s is SessionLoggedIn && s.me.role == 'parent';
    return KPage(
      gap: 10,
      onRefresh: () async => ref.invalidate(notificationsProvider),
      header: KHeader(
        title: l.notificationsTitle,
        trailing: isParent
            ? KButton(
                label: l.settings,
                variant: KButtonVariant.ghost,
                size: KButtonSize.medium,
                expand: false,
                onPressed: () => context.push('/reminders'),
              )
            : null,
      ),
      children: async.when(
        loading: () => [const SkeletonList(count: 4, height: 84)],
        error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(notificationsProvider))],
        data: (cached) {
          final items = cached.data;
          if (items.isEmpty) {
            return [EmptyView(icon: KIcons.bell, title: l.noNotifications, message: l.noNotificationsDesc)];
          }
          final now = DateTime.now();
          final todays = items.where((n) => DateUtils.isSameDay(n.createdAt.toLocal(), now)).toList();
          final earlier = items.where((n) => !DateUtils.isSameDay(n.createdAt.toLocal(), now)).toList();
          final unread = items.where((n) => n.unread).length;
          return [
            if (cached.stale) OfflineBanner(savedAt: cached.savedAt),
            if (unread > 0)
              Align(
                alignment: Alignment.centerRight,
                child: KButton(
                  label: l.markAllRead,
                  variant: KButtonVariant.ghost,
                  size: KButtonSize.medium,
                  expand: false,
                  onPressed: () async {
                    await ref.read(apiProvider).post('/notifications/read-all');
                    ref.invalidate(notificationsProvider);
                    ref.invalidate(unreadCountProvider);
                  },
                ),
              ),
            if (todays.isNotEmpty) Overline(l.today),
            for (final n in todays) _Tile(n: n, onTap: () => _open(context, ref, n), showTime: true),
            if (earlier.isNotEmpty) Overline(l.earlier),
            for (final n in earlier) _Tile(n: n, onTap: () => _open(context, ref, n), showTime: false),
          ];
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.n, required this.onTap, required this.showTime});
  final NotificationItem n;
  final VoidCallback onTap;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    final lang = context.lang;
    final isReminder = n.type.startsWith('reminder');
    final isMessage = n.type == 'message';
    final created = n.createdAt.toLocal();
    final when = showTime ? f.time(created) : f.bs(DateTime.utc(created.year, created.month, created.day), year: false);
    final (iconBg, iconFg, icon) = isReminder
        ? (
            n.type == 'reminder_overdue' ? KColors.redBg : KColors.saffron,
            n.type == 'reminder_overdue' ? KColors.redInk : KColors.saffronInk,
            KIcons.calendar,
          )
        : n.type == 'dose_verified'
        ? (KColors.green50, KColors.green700, KIcons.shieldCheck)
        : (KColors.green50, KColors.green700, isMessage ? KIcons.message : KIcons.message);
    return Semantics(
      label: '${n.unread ? '• ' : ''}${n.title(lang)}. ${n.body(lang)}. $when',
      button: true,
      excludeSemantics: true,
      child: KCard(
        radius: 16,
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Center(child: KIcon(icon, size: 20, color: iconFg)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.title(lang), style: KText.bodyMediumBold),
                  const SizedBox(height: 2),
                  Text(n.body(lang), style: KText.caption),
                  const SizedBox(height: 2),
                  Text(when, style: KText.captionSmall),
                ],
              ),
            ),
            if (n.unread)
              Container(
                margin: const EdgeInsets.only(left: 8, top: 6),
                width: 9,
                height: 9,
                decoration: const BoxDecoration(color: KColors.orange, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }
}
