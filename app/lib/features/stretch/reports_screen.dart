import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/format.dart';
import '../../widgets/buttons.dart';
import '../../widgets/cards.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';

/// (BS year, BS month) of this month or last month.
(int, int) _bsMonth(int offset) {
  final b = Fmt.toBs(today());
  var y = b.year, m = b.month + offset;
  if (m < 1) {
    m += 12;
    y--;
  }
  return (y, m);
}

final reportProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>((ref, offset) async {
  ref.watch(dataVersionProvider);
  final (y, m) = _bsMonth(offset);
  return ref.read(apiProvider).get<Map<String, dynamic>>('/hp/reports', query: {'year': y, 'month': m});
});

/// H13 · Monthly reports for the health post, with a PDF to download / share.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  int _offset = 0;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final async = ref.watch(reportProvider(_offset));
    return KPage(
      gap: 12,
      onRefresh: () async => ref.invalidate(reportProvider(_offset)),
      header: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(l.reports, style: KText.h2),
      ),
      children: [
        KSegmented<int>(
          options: [(0, l.thisMonth), (-1, l.lastMonth)],
          value: _offset,
          onChanged: (v) => setState(() => _offset = v),
        ),
        ...async.when(
          loading: () => [const SkeletonList(count: 3, height: 90)],
          error: (e, _) => [ErrorView(error: e, onRetry: () => ref.invalidate(reportProvider(_offset)))],
          data: (r) {
            final month = Fmt.monthNames(context.lang)[(r['month'] as int) - 1];
            final hp = r['healthPost'] as Map<String, dynamic>;
            final by = (r['byVaccine'] as List).cast<Map<String, dynamic>>();
            return [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: KColors.ink, borderRadius: BorderRadius.circular(18)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$month ${f.n(r['year'])}${hp['ward'] != null ? ' · ${l.ward(f.n(hp['ward']))}' : ''}',
                      style: KText.labelSmall.copyWith(color: const Color(0xFFB9C7C0)),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: StatTile(value: f.n(r['dosesGiven']), label: l.dosesGiven, tone: PillTone.done),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatTile(value: f.n(r['overdue']), label: l.statOverdue, tone: PillTone.overdue),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatTile(value: f.n(r['completed']), label: l.completed, tone: PillTone.done),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Overline(l.byVaccine),
              if (by.isEmpty)
                EmptyView(title: l.nothingHere)
              else
                KCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, v) in by.indexed) ...[
                        if (i > 0) const Divider(height: 1, color: KColors.border),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  (context.lang == 'ne' ? v['nameNe'] : v['nameEn']) as String,
                                  style: KText.bodyMedium,
                                ),
                              ),
                              Text(f.n(v['count']), style: KText.bodyMediumBold),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              KCard(
                child: Column(
                  children: [
                    _kv(l.childrenRegistered, f.n(r['childrenRegistered'])),
                    const Divider(height: 20, color: KColors.border),
                    _kv(l.dropout, r['dropoutPercent'] == null ? '—' : '${f.n(r['dropoutPercent'])}%'),
                  ],
                ),
              ),
              KButton(
                label: l.downloadReport,
                variant: KButtonVariant.secondary,
                loading: _busy,
                onPressed: () => _pdf(r),
              ),
            ];
          },
        ),
      ],
    );
  }

  Widget _kv(String k, String v) => Row(
    children: [
      Expanded(child: Text(k, style: KText.bodySmall)),
      Text(v, style: KText.labelMediumBold),
    ],
  );

  Future<void> _pdf(Map<String, dynamic> r) async {
    setState(() => _busy = true);
    try {
      final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Mukta-Regular.ttf'));
      final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Mukta-Bold.ttf'));
      final month = Fmt.monthNames('en')[(r['month'] as int) - 1];
      final hp = r['healthPost'] as Map<String, dynamic>;
      final doc = pw.Document(title: 'Khop monthly report $month ${r['year']}');
      pw.Widget row(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: pw.Text(k, style: pw.TextStyle(font: regular)),
            ),
            pw.Text(v, style: pw.TextStyle(font: bold)),
          ],
        ),
      );
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Khop · Monthly immunisation report',
                style: pw.TextStyle(font: bold, fontSize: 18, color: const PdfColor.fromInt(0xFF1F5E4A)),
              ),
              pw.Text('${hp['name']} · $month ${r['year']} BS', style: pw.TextStyle(font: regular, fontSize: 11)),
              pw.SizedBox(height: 16),
              row('Doses given (verified)', '${r['dosesGiven']}'),
              row('Children overdue today', '${r['overdue']}'),
              row('Children completing the schedule', '${r['completed']}'),
              row('Children registered', '${r['childrenRegistered']}'),
              row('Penta 1 to Penta 3 dropout', r['dropoutPercent'] == null ? '-' : '${r['dropoutPercent']}%'),
              pw.SizedBox(height: 16),
              pw.Text('Doses by vaccine', style: pw.TextStyle(font: bold, fontSize: 13)),
              for (final v in (r['byVaccine'] as List).cast<Map<String, dynamic>>())
                row(v['nameEn'] as String, '${v['count']}'),
              pw.Spacer(),
              pw.Text(
                'Generated by Khop on ${const Fmt('en').ad(today())}.',
                style: pw.TextStyle(font: regular, fontSize: 9),
              ),
            ],
          ),
        ),
      );
      await Printing.sharePdf(
        bytes: Uint8List.fromList(await doc.save()),
        filename: 'khop-report-$month-${r['year']}.pdf',
      );
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
