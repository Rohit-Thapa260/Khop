import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../models/models.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import 'parent_data.dart';
import 'profile_screen.dart' show reminderSettingsProvider;

final smsPreviewProvider = FutureProvider.autoDispose.family<String, String>((ref, lang) async {
  ref.watch(reminderSettingsProvider);
  final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/reminder-settings/preview', query: {'lang': lang});
  return r['text'] as String;
});

/// P10 · Reminder settings, with a live preview of the SMS (Nepali by default).
class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  ReminderSettings? _local;

  Future<void> _update(ReminderSettings next) async {
    final prev = _local;
    setState(() => _local = next);
    try {
      await ref.read(apiProvider).put('/reminder-settings', next.toJson());
      ref.invalidate(reminderSettingsProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() => _local = prev);
      showSnack(context, errorText(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final async = ref.watch(reminderSettingsProvider);
    final kids = ref.watch(childrenProvider).value?.data ?? const <ChildModel>[];
    final s = ref.watch(sessionProvider);
    final phone = s is SessionLoggedIn ? s.me.phone : '';
    final names = kids.map((k) => k.firstName).toList();
    final subtitle = names.isEmpty
        ? null
        : names.length == 1
        ? names.first
        : l.remindersSubtitle(names.sublist(0, names.length - 1).join(', '), names.last);

    return KPage(
      header: KHeader(title: l.reminders, subtitle: subtitle),
      children: async.when(
        loading: () => [const SkeletonList(count: 5, height: 56)],
        error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(reminderSettingsProvider))],
        data: (server) {
          final r = _local ?? server;
          final preview = ref.watch(smsPreviewProvider(r.smsLanguage));
          return [
            Overline(l.whenToRemind),
            _Group(
              children: [
                ToggleRow(
                  title: l.daysBefore(3),
                  value: r.daysBefore == 3,
                  onChanged: (v) => _update(r.copyWith(daysBefore: v ? 3 : 0)),
                ),
                ToggleRow(
                  title: l.daysBefore(1),
                  value: r.dayBeforeOn,
                  onChanged: (v) => _update(r.copyWith(dayBeforeOn: v)),
                ),
                ToggleRow(
                  title: l.onTheDay,
                  subtitle: l.atTime,
                  value: r.onDayOn,
                  onChanged: (v) => _update(r.copyWith(onDayOn: v)),
                ),
              ],
            ),
            Overline(l.howToRemind),
            _Group(
              children: [
                ToggleRow(
                  title: l.appNotification,
                  value: r.pushOn,
                  onChanged: (v) => _update(r.copyWith(pushOn: v)),
                ),
                ToggleRow(
                  title: l.smsTo(f.n(phone)),
                  subtitle: l.smsWorksOffline,
                  value: r.smsOn,
                  onChanged: (v) => _update(r.copyWith(smsOn: v)),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(child: Text(l.reminderLanguage, style: KText.labelMedium)),
                SizedBox(
                  width: 150,
                  child: KSegmented<String>(
                    height: 30,
                    options: [('ne', 'नेपाली'), ('en', 'English')],
                    value: r.smsLanguage,
                    onChanged: (v) => _update(r.copyWith(smsLanguage: v)),
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: KColors.green50, borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.smsPreview, style: KText.tag.copyWith(color: KColors.green700)),
                  const SizedBox(height: 4),
                  Text(
                    preview.value ?? (preview.hasError ? l.errorOffline : '…'),
                    style: KText.bodyMedium.copyWith(color: KColors.ink),
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => KCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: KColors.border),
          children[i],
        ],
      ],
    ),
  );
}
