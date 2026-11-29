import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/links.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/cards.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';
import 'home_screen.dart' show openDirections;
import 'parent_data.dart';

/// P12 · Health posts near you: the parent's own post first (directions, call, next session),
/// then other approved posts. Without GPS, posts are ordered by the parent's ward/municipality.
class HealthPostsScreen extends ConsumerWidget {
  const HealthPostsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final lang = context.lang;
    final async = ref.watch(healthPostsProvider);
    final kids = ref.watch(childrenProvider).value?.data ?? const <ChildModel>[];

    String meta(HealthPostItem p) => [
      if (p.distanceKm != null) l.kmAway(f.n(p.distanceKm!.toStringAsFixed(1))),
      if (p.ward != null) l.ward(f.n(p.ward!)),
      if (p.ward == null) ?p.municipality,
    ].join(' · ');

    return KPage(
      gap: 12,
      onRefresh: () async => ref.invalidate(healthPostsProvider),
      header: KHeader(title: l.healthPostsNear, subtitle: l.basedOnLocation),
      children: async.when(
        loading: () => [const SkeletonList(count: 4, height: 80)],
        error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(healthPostsProvider))],
        data: (cached) {
          final posts = cached.data;
          final mine = posts.where((p) => p.isMine).firstOrNull;
          final others = posts.where((p) => !p.isMine).toList();
          final kidForMine = mine == null ? null : kids.where((k) => k.healthPost?.id == mine.id).firstOrNull;
          return [
            if (cached.stale) OfflineBanner(savedAt: cached.savedAt),
            // Map tile: opens all health posts in the maps app (no map SDK in the app).
            Semantics(
              button: true,
              label: 'Map',
              child: InkWell(
                onTap: () => launchUrl(
                  Uri.parse(
                    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('health post ${posts.firstOrNull?.municipality ?? 'Nepal'}')}',
                  ),
                  mode: LaunchMode.externalApplication,
                ),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: 110,
                  decoration: BoxDecoration(
                    color: KColors.green50,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: KColors.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const KIcon(KIcons.mapPin, size: 28, color: KColors.green700),
                      const SizedBox(height: 6),
                      Text('Map', style: KText.captionSmall.copyWith(color: KColors.green700)),
                    ],
                  ),
                ),
              ),
            ),
            if (mine != null) ...[
              Overline(l.yourHealthPost),
              KCard(
                borderColor: KColors.green700,
                borderWidth: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(mine.localName(lang), style: KText.bodyLargeBold)),
                        StatusPill(label: l.registered, tone: PillTone.done),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      [meta(mine), if (mine.vaccinationDays != null) l.vaccination(mine.vaccinationDays!)].join(' · '),
                      style: KText.caption,
                    ),
                    if (mine.nextSessionDate != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        [
                          l.nextSession(f.bs(mine.nextSessionDate!, year: false)),
                          if (kidForMine?.summary.nextDue != null)
                            '${kidForMine!.firstName}: ${context.visitTitle(kidForMine.summary.nextDue!.ageLabelEn, kidForMine.summary.nextDue!.ageLabel(lang))}',
                        ].join(' · '),
                        style: KText.labelSmall.copyWith(color: KColors.green700),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: KButton(
                            label: l.getDirections,
                            icon: KIcons.mapPin,
                            size: KButtonSize.medium,
                            onPressed: () => openDirections(mine),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: KButton(
                            label: l.call,
                            icon: KIcons.phone,
                            variant: KButtonVariant.secondary,
                            size: KButtonSize.medium,
                            onPressed: mine.phone == null ? null : () => callPhone(mine.phone!),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            Overline(l.otherHealthPosts),
            for (final p in others)
              HealthPostCard(
                name: p.localName(lang),
                meta: meta(p),
                hours: p.vaccinationDays == null ? null : l.vaccination(p.vaccinationDays!),
                onTap: () => _details(context, ref, p, kids),
              ),
          ];
        },
      ),
    );
  }

  void _details(BuildContext context, WidgetRef ref, HealthPostItem p, List<ChildModel> kids) {
    final l = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: KColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(p.localName(context.lang), style: KText.h3),
              if (p.vaccinationDays != null) Text(l.vaccination(p.vaccinationDays!), style: KText.caption),
              const SizedBox(height: 16),
              KButton(label: l.getDirections, icon: KIcons.mapPin, onPressed: () => openDirections(p)),
              const SizedBox(height: 10),
              if (p.phone != null)
                KButton(
                  label: l.call,
                  icon: KIcons.phone,
                  variant: KButtonVariant.secondary,
                  onPressed: () => callPhone(p.phone!),
                ),
              if (kids.isNotEmpty) ...[
                const SizedBox(height: 10),
                KButton(
                  label: l.useMyHealthPost,
                  variant: KButtonVariant.ghost,
                  onPressed: () async {
                    Navigator.pop(c);
                    try {
                      for (final k in kids) {
                        await ref.read(apiProvider).patch('/children/${k.id}', {'healthPostId': p.id});
                      }
                      ref.invalidate(childrenProvider);
                      ref.invalidate(healthPostsProvider);
                    } catch (e) {
                      if (context.mounted) showSnack(context, errorText(context, e));
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
