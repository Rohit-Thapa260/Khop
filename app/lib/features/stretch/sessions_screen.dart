import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/format.dart';
import '../../widgets/buttons.dart';
import '../../widgets/date_field.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';

class SessionItem {
  SessionItem(this.j);
  final Map<String, dynamic> j;
  String get id => j['id'] as String;
  DateTime get date => parseDate(j['date'] as String);
  String get start => j['startTime'] as String;
  String get end => j['endTime'] as String;
  String get place => j['place'] as String;
  int? get expected => j['expectedChildren'] as int?;
}

final sessionsProvider = FutureProvider.autoDispose<List<SessionItem>>((ref) async {
  ref.watch(dataVersionProvider);
  final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/hp/sessions');
  return (r['items'] as List).map((e) => SessionItem(e as Map<String, dynamic>)).toList();
});

String _time(String hhmm, Fmt f) {
  final p = hhmm.split(':').map(int.parse).toList();
  return f.time(DateTime(2000, 1, 1, p[0], p[1]));
}

const _weekdaysEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _weekdaysNe = ['सोमबार', 'मंगलबार', 'बुधबार', 'बिहिबार', 'शुक्रबार', 'शनिबार', 'आइतबार'];

/// H12 · Vaccination sessions: next session highlighted with "SMS all parents" and the expected list.
class SessionsScreen extends ConsumerWidget {
  const SessionsScreen({super.key});

  Future<void> _notify(BuildContext context, WidgetRef ref, SessionItem s) async {
    try {
      final r = await ref.read(apiProvider).post<Map<String, dynamic>>('/hp/sessions/${s.id}/notify');
      if (context.mounted) showSnack(context, context.l10n.parentsNotified(context.fmt.n(r['notified'] ?? 0)));
    } catch (e) {
      if (context.mounted) showSnack(context, errorText(context, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final async = ref.watch(sessionsProvider);
    final s = ref.watch(sessionProvider);
    final post = s is SessionLoggedIn ? s.me.activeMembership?.healthPost.localName(context.lang) ?? '' : '';
    final t = today();
    final weekdays = context.lang == 'ne' ? _weekdaysNe : _weekdaysEn;

    return KPage(
      gap: 12,
      onRefresh: () async => ref.invalidate(sessionsProvider),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(l.sessions, style: KText.h2)),
              KIconButton(icon: KIcons.plus, semanticLabel: l.addSession, onPressed: () => _add(context, ref)),
            ],
          ),
          Text(post, style: KText.caption),
        ],
      ),
      children: async.when(
        loading: () => [const SkeletonList(count: 3, height: 110)],
        error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(sessionsProvider))],
        data: (items) {
          final upcoming = items.where((x) => !x.date.isBefore(t)).toList();
          final past = items.where((x) => x.date.isBefore(t)).toList().reversed.toList();
          if (items.isEmpty) {
            return [
              EmptyView(
                icon: KIcons.calendar,
                title: l.noSessions,
                message: l.noSessionsDesc,
                action: l.addSession,
                onAction: () => _add(context, ref),
              ),
            ];
          }
          Widget card(SessionItem x, {required bool highlight}) {
            final days = x.date.difference(t).inDays;
            return KCard(
              borderColor: highlight ? KColors.green700 : KColors.border,
              borderWidth: highlight ? 2 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${weekdays[x.date.weekday - 1]}, ${f.bs(x.date, year: false)}',
                          style: KText.bodyLargeBold,
                        ),
                      ),
                      if (!x.date.isBefore(t))
                        StatusPill(
                          label: highlight ? l.inDays(days) : l.planned,
                          tone: highlight ? PillTone.due : PillTone.done,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${_time(x.start, f)} – ${_time(x.end, f)} · ${x.place}', style: KText.caption),
                  if (x.expected != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const KIcon(KIcons.users, size: 16, color: KColors.green700),
                        const SizedBox(width: 6),
                        Text(
                          l.childrenDue(f.n(x.expected!)),
                          style: KText.labelSmall.copyWith(color: KColors.green700),
                        ),
                      ],
                    ),
                  ],
                  if (highlight) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: KButton(
                            label: l.smsAllParents,
                            icon: KIcons.message,
                            size: KButtonSize.medium,
                            onPressed: () => _notify(context, ref, x),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: KButton(
                            label: l.viewList,
                            variant: KButtonVariant.secondary,
                            size: KButtonSize.medium,
                            onPressed: () => _list(context, ref, x),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }

          return [
            for (final (i, x) in upcoming.indexed) card(x, highlight: i == 0),
            if (past.isNotEmpty) Overline(l.pastSessions),
            for (final x in past.take(5)) card(x, highlight: false),
          ];
        },
      ),
    );
  }

  Future<void> _list(BuildContext context, WidgetRef ref, SessionItem s) async {
    final l = context.l10n;
    try {
      final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/hp/sessions/${s.id}/children');
      final items = (r['items'] as List).cast<Map<String, dynamic>>();
      if (!context.mounted) return;
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: KColors.surface,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (c) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
            child: ListView(
              padding: const EdgeInsets.all(20),
              shrinkWrap: true,
              children: [
                Text(l.expectedChildren(context.fmt.n(items.length)), style: KText.h4),
                const SizedBox(height: 8),
                for (final k in items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    minTileHeight: 56,
                    title: Text(k['name'] as String, style: KText.bodyMediumBold),
                    subtitle: Text(
                      '${k['guardianName'] ?? ''} · ${context.fmt.n(k['guardianPhone'])}',
                      style: KText.caption,
                    ),
                    trailing: const KIcon(KIcons.chevronRight, size: 20, color: KColors.textSubtle),
                    onTap: () {
                      Navigator.pop(c);
                      context.push('/hp/child/${k['id']}');
                    },
                  ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (context.mounted) showSnack(context, errorText(context, e));
    }
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: KColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const _AddSessionSheet(),
    );
    if (ok == true) ref.invalidate(sessionsProvider);
  }
}

class _AddSessionSheet extends ConsumerStatefulWidget {
  const _AddSessionSheet();
  @override
  ConsumerState<_AddSessionSheet> createState() => _AddSessionSheetState();
}

class _AddSessionSheetState extends ConsumerState<_AddSessionSheet> {
  DateTime _date = today().add(const Duration(days: 1));
  String _start = '10:00';
  String _end = '14:00';
  late final _place = TextEditingController(
    text: () {
      final s = ref.read(sessionProvider);
      return s is SessionLoggedIn ? s.me.activeMembership?.healthPost.name ?? '' : '';
    }(),
  );
  bool _busy = false;

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).post('/hp/sessions', {
        'date': isoDate(_date),
        'startTime': _start,
        'endTime': _end,
        'place': _place.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final times = [for (var h = 7; h <= 18; h++) '${h.toString().padLeft(2, '0')}:00'];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.addSession, style: KText.h3),
            const SizedBox(height: 16),
            DateField(
              label: l.date,
              value: _date,
              first: today(),
              last: today().add(const Duration(days: 180)),
              onChanged: (d) => setState(() => _date = d),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: KDropdown<String>(
                    label: l.startTime,
                    value: _start,
                    items: [for (final t in times) (t, _time(t, f))],
                    onChanged: (v) => setState(() => _start = v!),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KDropdown<String>(
                    label: l.endTime,
                    value: _end,
                    items: [for (final t in times) (t, _time(t, f))],
                    onChanged: (v) => setState(() => _end = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            KTextField(label: l.place, controller: _place),
            const SizedBox(height: 16),
            KButton(label: l.save, onPressed: _save, loading: _busy),
          ],
        ),
      ),
    );
  }
}
