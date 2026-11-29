import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n_ext.dart';
import '../core/providers.dart';
import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import 'k_icon.dart';
import 'pills.dart';

class NavItem {
  const NavItem(this.icon, this.label);
  final KIcons icon;
  final String label;
}

/// Figma "Bottom Nav": 76 px white bar, active tab in green-700 bold.
class KBottomNav extends StatelessWidget {
  const KBottomNav({super.key, required this.items, required this.index, required this.onTap});
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: KColors.surface,
        border: Border(top: BorderSide(color: KColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    label: items[i].label,
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: () => onTap(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          KIcon(items[i].icon, color: i == index ? KColors.green700 : KColors.textSubtle),
                          const SizedBox(height: 2),
                          Text(
                            items[i].label,
                            style: i == index ? KText.navActive : KText.nav,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The always-visible English / नेपाली switch (two chips), as on the login screen.
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(localeProvider);
    final l = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KChip(
          label: l.languageNepali,
          selected: lang == 'ne',
          onTap: () => ref.read(localeProvider.notifier).set('ne'),
        ),
        const SizedBox(width: 4),
        KChip(
          label: l.languageEnglish,
          selected: lang == 'en',
          onTap: () => ref.read(localeProvider.notifier).set('en'),
        ),
      ],
    );
  }
}

/// Thin banner shown when data comes from the offline cache or writes are waiting to sync.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key, this.savedAt});
  final DateTime? savedAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncProvider);
    final l = context.l10n;
    final pending = sync.pending.length;
    if (savedAt == null && pending == 0) return const SizedBox.shrink();
    final text = [
      if (savedAt != null) l.showingSaved(context.fmt.time(savedAt!)),
      if (pending > 0) l.pendingSync(pending),
    ].join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: KColors.amberBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KColors.amberBorder),
      ),
      child: Row(
        children: [
          const KIcon(KIcons.info, size: 18, color: KColors.amberInk),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: KText.caption.copyWith(color: KColors.amberInk)),
          ),
        ],
      ),
    );
  }
}
