import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../core/l10n_ext.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/format.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';
import '../../widgets/schedule_row.dart';
import '../../widgets/states.dart';
import 'parent_data.dart';
import 'vaccine_card_pdf.dart';

/// P16 · Digital vaccine card: mirrors the paper card, exports and shares a PDF. Works offline.
class VaccineCardScreen extends ConsumerStatefulWidget {
  const VaccineCardScreen({super.key, required this.childId});
  final String childId;

  @override
  ConsumerState<VaccineCardScreen> createState() => _VaccineCardScreenState();
}

class _VaccineCardScreenState extends ConsumerState<VaccineCardScreen> {
  bool _busy = false;

  Future<void> _share(ChildModel c) async {
    setState(() => _busy = true);
    try {
      final bytes = await buildVaccineCardPdf(c);
      await Printing.sharePdf(
        bytes: Uint8List.fromList(bytes),
        filename: 'khop-${c.firstName.toLowerCase()}-vaccine-card.pdf',
      );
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
    final lang = context.lang;
    final async = ref.watch(childrenProvider);
    return async.when(
      loading: () => KPage(
        header: KHeader(title: l.vaccineCard),
        children: const [SkeletonList(count: 6, height: 64)],
      ),
      error: (e, _) => KPage(
        header: KHeader(title: l.vaccineCard),
        children: [ErrorView(error: e, onRetry: () => ref.invalidate(childrenProvider))],
      ),
      data: (cached) {
        final c = cached.data.where((k) => k.id == widget.childId).firstOrNull;
        if (c == null) {
          return KPage(
            header: KHeader(title: l.vaccineCard),
            children: [EmptyView(title: l.nothingHere)],
          );
        }
        final t = today();
        final visits = c.visits;
        final doneVisits = visits.where((v) => v.doses.every((d) => d.isDone)).toList();
        final lastDone = doneVisits.isEmpty ? null : doneVisits.last;
        final allVerified = c.summary.verified == c.summary.total;
        final next = c.summary.nextDue?.visit;
        return KPage(
          gap: 8,
          header: KHeader(
            title: l.vaccineCardOf(c.firstName),
            subtitle: [context.sexLabel(c.sex), l.bornOn(f.bs(c.dobAd)), ?c.healthPost?.localName(lang)].join(' · '),
          ),
          bottom: KButton(
            label: l.shareCard,
            variant: KButtonVariant.secondary,
            loading: _busy,
            onPressed: () => _share(c),
          ),
          children: [
            if (cached.stale) OfflineBanner(savedAt: cached.savedAt),
            if (lastDone != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: KColors.green700, borderRadius: BorderRadius.circular(18)),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(color: KColors.surface, shape: BoxShape.circle),
                      child: const Center(child: KIcon(KIcons.check, size: 22, color: KColors.green700)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.allUpToDate(lastDone.ageLabel(lang)),
                            style: KText.bodyMediumBold.copyWith(color: KColors.surface),
                          ),
                          Text(
                            allVerified
                                ? '${l.dosesOf(f.n(c.summary.done), f.n(c.summary.total))} · ${l.verified}'
                                : l.verifiedCount(f.n(c.summary.verified), f.n(c.summary.givenByParent)),
                            style: KText.caption.copyWith(color: KColors.green100),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            for (final v in visits)
              ScheduleRow(
                visit: v,
                state: v.state(t, isNext: v.number == next),
              ),
          ],
        );
      },
    );
  }
}
