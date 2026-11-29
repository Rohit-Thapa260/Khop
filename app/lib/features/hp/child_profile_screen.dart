import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/format.dart';
import '../../core/utils/links.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';
import '../../widgets/schedule_row.dart';
import '../../widgets/states.dart';
import 'children_screen.dart';
import 'contact_sheet.dart';
import 'hp_data.dart';

/// H15 · Child profile for staff: guardian contact, full schedule, record a dose.
class ChildProfileScreen extends ConsumerWidget {
  const ChildProfileScreen({super.key, required this.childId});
  final String childId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final async = ref.watch(hpChildProvider(childId));
    return async.when(
      loading: () => KPage(
        header: KHeader(title: l.childProfile),
        children: const [SkeletonList(count: 5, height: 70)],
      ),
      error: (e, _) => KPage(
        header: KHeader(title: l.childProfile),
        children: [ErrorView(error: e, onRetry: () => ref.invalidate(hpChildProvider(childId)))],
      ),
      data: (cached) {
        final c = cached.data;
        final t = today();
        final next = c.summary.nextDue?.visit;
        final hasReports = c.doses.any((d) => d.status == DoseStatus.givenByParent);
        return KPage(
          gap: 12,
          onRefresh: () async => ref.invalidate(hpChildProvider(childId)),
          header: KHeader(
            title: c.name,
            subtitle: '${context.sexLabel(c.sex)} · ${context.ageLabel(c.ageDays)} · ${l.bornOn(f.bs(c.dobAd))}',
          ),
          bottom: KButton(
            label: l.recordDose,
            icon: KIcons.plus,
            onPressed: () => context.push('/hp/record?child=${c.id}'),
          ),
          children: [
            if (cached.stale) OfflineBanner(savedAt: cached.savedAt),
            KCard(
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
                            Text(
                              '${c.guardianName ?? '—'} · ${context.relationLabel(c.guardianRelation)}',
                              style: KText.bodyMediumBold,
                            ),
                            Text(
                              [
                                '+977 ${f.n(c.guardianPhone)}',
                                if (c.guardianUsesApp != null) c.guardianUsesApp! ? l.usesApp : l.noApp,
                              ].join(' · '),
                              style: KText.caption,
                            ),
                          ],
                        ),
                      ),
                      hpChildPill(
                        context,
                        c.summary,
                        c.doses.where((d) => d.status == DoseStatus.givenByParent).length,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: KButton(
                          label: l.call,
                          icon: KIcons.phone,
                          variant: KButtonVariant.secondary,
                          size: KButtonSize.medium,
                          onPressed: () => callPhone(c.guardianPhone),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: KButton(
                          label: l.sms,
                          icon: KIcons.message,
                          variant: KButtonVariant.secondary,
                          size: KButtonSize.medium,
                          onPressed: () => showContactSheet(context, childId: c.id),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: hasReports
                            ? KButton(
                                label: l.verify,
                                icon: KIcons.check,
                                size: KButtonSize.medium,
                                onPressed: () => context.push('/hp/verify/${c.id}'),
                              )
                            : KButton(
                                label: l.chat,
                                icon: KIcons.send,
                                size: KButtonSize.medium,
                                onPressed: () => context.push('/hp/chat-child/${c.id}'),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              l.dosesSummary(f.n(c.summary.done), f.n(c.summary.total), f.n(c.summary.verified)),
              style: KText.caption,
            ),
            Overline(l.vaccineSchedule),
            for (final v in c.visits)
              ScheduleRow(
                visit: v,
                state: v.state(t, isNext: v.number == next),
                parentView: false,
                onTap: v.doses.any((d) => d.status == DoseStatus.givenByParent)
                    ? () => context.push('/hp/verify/${c.id}')
                    : v.doses.any((d) => d.isOpen)
                    ? () => context.push('/hp/record?child=${c.id}')
                    : null,
              ),
          ],
        );
      },
    );
  }
}
