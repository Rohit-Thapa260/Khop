import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';
import '../../widgets/states.dart';

final pendingPostsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/admin/health-posts', query: {'status': 'pending'});
  return (r['items'] as List).cast<Map<String, dynamic>>();
});

/// Khop admin: approves health post registrations (moves R2 to R3 for the in-charge).
/// Not in the Figma file; kept deliberately simple and only reachable by the admin role.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  Future<void> _decide(BuildContext context, WidgetRef ref, String id, String decision) async {
    try {
      await ref.read(apiProvider).post('/admin/health-posts/$id/$decision');
      ref.invalidate(pendingPostsProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, errorText(context, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final async = ref.watch(pendingPostsProvider);
    return KPage(
      header: KHeader(
        title: l.adminApprovals,
        subtitle: l.admin,
        showBack: false,
        trailing: KIconButton(
          icon: KIcons.chevronRight,
          semanticLabel: l.logout,
          onPressed: () => ref.read(sessionProvider.notifier).logout(),
        ),
      ),
      onRefresh: () async => ref.invalidate(pendingPostsProvider),
      children: [
        const Align(alignment: Alignment.centerLeft, child: LanguageSwitch()),
        ...async.when(
          loading: () => [const SkeletonList(count: 2, height: 140)],
          error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(pendingPostsProvider))],
          data: (items) => items.isEmpty
              ? [EmptyView(icon: KIcons.shieldCheck, title: l.noPendingPosts)]
              : [
                  for (final p in items)
                    KCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p['name'] as String, style: KText.bodyLargeBold),
                          Text(
                            '${p['municipality']}, ${p['district']}${p['ward'] != null ? ' · ${l.ward('${p['ward']}')}' : ''}',
                            style: KText.caption,
                          ),
                          if (p['facilityCode'] != null)
                            Text('${l.facilityCode}: ${p['facilityCode']}', style: KText.caption),
                          Text(
                            '${(p['createdBy'] as Map)['name'] ?? ''} · +977 ${(p['createdBy'] as Map)['phone']}',
                            style: KText.captionSmall,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: KButton(
                                  label: l.decline,
                                  variant: KButtonVariant.secondary,
                                  size: KButtonSize.medium,
                                  onPressed: () => _decide(context, ref, p['id'] as String, 'reject'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: KButton(
                                  label: l.approve,
                                  icon: KIcons.check,
                                  size: KButtonSize.medium,
                                  onPressed: () => _decide(context, ref, p['id'] as String, 'approve'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
        ),
      ],
    );
  }
}
