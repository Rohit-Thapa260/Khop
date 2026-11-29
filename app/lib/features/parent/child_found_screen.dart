import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';
import 'parent_data.dart';

final matchesProvider = FutureProvider.autoDispose<List<ChildMatch>>((ref) async {
  final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/children/matches');
  return (r['items'] as List).map((e) => ChildMatch.fromJson(e as Map<String, dynamic>)).toList();
});

/// P4 · "We found your child": a health post registered a child with this phone number.
class ChildFoundScreen extends ConsumerStatefulWidget {
  const ChildFoundScreen({super.key});

  @override
  ConsumerState<ChildFoundScreen> createState() => _ChildFoundScreenState();
}

class _ChildFoundScreenState extends ConsumerState<ChildFoundScreen> {
  bool _busy = false;

  Future<void> _link(List<ChildMatch> kids) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).post('/children/link', {'childIds': kids.map((k) => k.id).toList()});
      ref.invalidate(childrenProvider);
      await ref.read(sessionProvider.notifier).refreshMe();
      if (mounted) context.go('/home');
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
    final async = ref.watch(matchesProvider);
    final me = currentMeFrom(ref);
    final phone = '+977 ${f.n(me?.phone ?? '')}';
    final kids = async.value ?? const <ChildMatch>[];
    return KPage(
      header: KHeader(title: l.yourChildsRecord, onBack: () => ref.read(sessionProvider.notifier).logout()),
      bottom: kids.isEmpty
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                KButton(label: l.yesMyChild, icon: KIcons.check, onPressed: () => _link(kids), loading: _busy),
                const SizedBox(height: 10),
                KButton(
                  label: l.noAddMyself,
                  variant: KButtonVariant.secondary,
                  onPressed: () => context.go('/add-child'),
                ),
                const SizedBox(height: 10),
                Text(l.wrongDetails, style: KText.captionSmall),
              ],
            ),
      children: [
        const HeroIcon(icon: KIcons.users),
        ...async.when(
          loading: () => [const SkeletonList(count: 1, height: 130)],
          error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(matchesProvider))],
          data: (kids) {
            if (kids.isEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) context.go('/add-child');
              });
              return [const LoadingView()];
            }
            final post = kids.first.healthPost?.name ?? '';
            return [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.weFoundYourChild, style: KText.h2),
                  const SizedBox(height: 6),
                  Text(
                    kids.length == 1 ? l.foundIntro(post, phone) : l.foundIntroMany(kids.length, phone),
                    style: KText.bodySmall,
                  ),
                ],
              ),
              for (final k in kids) _MatchCard(match: k),
              Text(l.isThisYourChild, style: KText.labelMediumBold),
            ];
          },
        ),
      ],
    );
  }
}

Me? currentMeFrom(WidgetRef ref) {
  final s = ref.watch(sessionProvider);
  return s is SessionLoggedIn ? s.me : null;
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match});
  final ChildMatch match;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    return KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(match.name, style: KText.bodyLargeBold)),
              if (match.recordedDoses > 0)
                StatusPill(
                  label: match.recordedDoses == 1 ? l.bcgRecorded : l.recordedCount(match.recordedDoses),
                  tone: PillTone.done,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text('${context.sexLabel(match.sex)} · ${l.bornOn(f.bs(match.dobAd))}', style: KText.caption),
          if (match.registeredBy != null) ...[
            const Divider(height: 20, color: KColors.border),
            Row(
              children: [
                const KIcon(KIcons.user, size: 16, color: KColors.textMuted),
                const SizedBox(width: 8),
                Expanded(child: Text(l.registeredBy(match.registeredBy!), style: KText.caption)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
