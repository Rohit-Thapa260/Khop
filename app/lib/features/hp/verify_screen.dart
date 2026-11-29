import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';
import 'hp_data.dart';

/// H8 · Verify a parent's report: light green doses become solid green (or go back with "Not given").
class VerifyScreen extends ConsumerStatefulWidget {
  const VerifyScreen({super.key, required this.childId});
  final String childId;

  @override
  ConsumerState<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends ConsumerState<VerifyScreen> {
  final _lot = TextEditingController();
  Set<String>? _selected;
  bool _busy = false;

  @override
  void dispose() {
    _lot.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final ids = _selected!.toList();
    if (ids.isEmpty) return showSnack(context, context.l10n.selectAtLeastOne);
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).post('/doses/verify', {
        'childId': widget.childId,
        'vaccineIds': ids,
        if (_lot.text.trim().isNotEmpty) 'lotNumber': _lot.text.trim(),
      });
      ref.read(dataVersionProvider.notifier).bump();
      if (!mounted) return;
      showSnack(context, context.l10n.verified);
      context.pop();
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject() async {
    final l = context.l10n;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.notGiven, style: KText.h4),
        content: TextField(
          controller: reason,
          decoration: InputDecoration(hintText: l.notGivenReason),
          maxLines: 2,
        ),
        actions: [
          KButton(
            label: l.cancel,
            variant: KButtonVariant.ghost,
            size: KButtonSize.medium,
            expand: false,
            onPressed: () => Navigator.pop(c, false),
          ),
          KButton(label: l.notGiven, size: KButtonSize.medium, expand: false, onPressed: () => Navigator.pop(c, true)),
        ],
      ),
    );
    final text = reason.text.trim();
    reason.dispose();
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).post('/doses/reject', {
        'childId': widget.childId,
        'vaccineIds': _selected!.toList(),
        if (text.isNotEmpty) 'reason': text,
      });
      ref.read(dataVersionProvider.notifier).bump();
      if (!mounted) return;
      showSnack(context, l.reportRejected);
      context.pop();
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
    final async = ref.watch(hpChildProvider(widget.childId));
    return async.when(
      loading: () => KPage(
        header: KHeader(title: l.verifyReport),
        children: const [SkeletonList(count: 3, height: 90)],
      ),
      error: (e, _) => KPage(
        header: KHeader(title: l.verifyReport),
        children: [ErrorView(error: e, onRetry: () => ref.invalidate(hpChildProvider(widget.childId)))],
      ),
      data: (cached) {
        final c = cached.data;
        final reported = c.doses.where((d) => d.status == DoseStatus.givenByParent).toList();
        _selected ??= reported.map((d) => d.vaccineId).toSet();
        final given = reported.isEmpty ? null : reported.first.givenDate;
        final place = reported.isEmpty ? null : reported.first.givenPlace;
        final reporter = reported.isEmpty ? null : reported.first.recordedBy;
        final reportedAt = reported.isEmpty ? null : reported.first.recordedAt?.toLocal();
        return KPage(
          header: KHeader(
            title: l.verifyReport,
            subtitle: reportedAt != null
                ? l.reportedOn(
                    DateUtils.isSameDay(reportedAt, DateTime.now())
                        ? '${l.today}, ${f.time(reportedAt)}'
                        : f.bs(DateTime.utc(reportedAt.year, reportedAt.month, reportedAt.day)),
                  )
                : (reporter == null ? null : l.reportedBy(reporter)),
          ),
          bottom: reported.isEmpty
              ? null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.onceVerified, style: KText.captionSmall),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: KButton(
                            label: l.notGiven,
                            variant: KButtonVariant.secondary,
                            onPressed: _busy ? null : _reject,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: KButton(label: l.verify, icon: KIcons.check, loading: _busy, onPressed: _verify),
                        ),
                      ],
                    ),
                  ],
                ),
          children: [
            KCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name, style: KText.bodyLargeBold),
                        Text(
                          [
                            context.ageLabel(c.ageDays),
                            if (c.guardianName != null) l.motherOf(c.guardianName!),
                            f.n(c.guardianPhone),
                          ].join(' · '),
                          style: KText.caption,
                        ),
                      ],
                    ),
                  ),
                  if (reported.isNotEmpty) StatusPill(label: l.needsCheck, tone: PillTone.pending),
                ],
              ),
            ),
            if (reported.isEmpty)
              EmptyView(icon: KIcons.check, title: l.nothingToVerify)
            else ...[
              KCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Overline(l.reportedAsGiven),
                    const SizedBox(height: 6),
                    for (final d in reported)
                      CheckRow(
                        title: d.name(lang).split(' (').first,
                        value: _selected!.contains(d.vaccineId),
                        onChanged: (on) =>
                            setState(() => on ? _selected!.add(d.vaccineId) : _selected!.remove(d.vaccineId)),
                      ),
                    const Divider(height: 20, color: KColors.border),
                    _kv(l.dateGiven, given == null ? '—' : f.bs(given)),
                    const Divider(height: 20, color: KColors.border),
                    _kv(l.where, place ?? '—'),
                  ],
                ),
              ),
              KTextField(label: l.lotNumber, optional: l.optional, controller: _lot, hint: l.lotHint),
              InfoBox(text: l.checkCard, icon: KIcons.camera),
            ],
          ],
        );
      },
    );
  }

  Widget _kv(String k, String v) => Row(
    children: [
      Expanded(child: Text(k, style: KText.bodySmall)),
      Text(v, style: KText.labelMediumBold),
    ],
  );
}
