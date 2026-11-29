import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n_ext.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/format.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/date_field.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import 'parent_data.dart';

/// P8 · Mark as given (bottom sheet). Due doses are pre-ticked, today's date is pre-filled.
/// Saved doses show as "Marked by you" (light green) and can be undone from the snackbar.
Future<void> showMarkGivenSheet(BuildContext context, {required ChildModel child, required Visit visit}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: KColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _MarkGivenSheet(child: child, visit: visit, messenger: ScaffoldMessenger.of(context)),
  );
}

class _MarkGivenSheet extends ConsumerStatefulWidget {
  const _MarkGivenSheet({required this.child, required this.visit, required this.messenger});
  final ChildModel child;
  final Visit visit;
  final ScaffoldMessengerState messenger;

  @override
  ConsumerState<_MarkGivenSheet> createState() => _MarkGivenSheetState();
}

class _MarkGivenSheetState extends ConsumerState<_MarkGivenSheet> {
  late final Set<String> _selected = widget.visit.doses.where((d) => d.isOpen).map((d) => d.vaccineId).toSet();
  DateTime _date = today();
  late String? _place = widget.child.healthPost?.name;
  bool _busy = false;

  Future<void> _save() async {
    if (_selected.isEmpty) return showSnack(context, context.l10n.selectAtLeastOne);
    setState(() => _busy = true);
    final l = context.l10n;
    final ids = _selected.toList();
    try {
      final online = await markDoses(ref, childId: widget.child.id, vaccineIds: ids, givenDate: _date, place: _place);
      if (!mounted) return;
      Navigator.pop(context);
      widget.messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(online ? l.savedAsGiven(ids.length) : l.savedOffline),
            duration: const Duration(seconds: 6),
            action: SnackBarAction(
              label: l.undo,
              onPressed: () async {
                await unmarkDoses(ref, childId: widget.child.id, vaccineIds: ids);
                widget.messenger.showSnackBar(SnackBar(content: Text(l.undone)));
              },
            ),
          ),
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
    final v = widget.visit;
    final posts = ref.watch(healthPostsProvider).value?.data ?? const <HealthPostItem>[];
    final placeItems = <(String?, String)>[
      for (final p in posts) (p.name, p.localName(lang)),
      if (_place != null && posts.every((p) => p.name != _place)) (_place, _place!),
      (null, l.otherPlace),
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: KColors.borderStrong, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            Text(l.markTitle(v.ageLabel(lang)), style: KText.h3),
            Text(l.markSubtitle(widget.child.firstName, f.bs(v.dueDate)), style: KText.caption),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: KColors.ground, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  for (final d in v.doses)
                    CheckRow(
                      title: d.name(lang).split(' (').first,
                      subtitle: d.isDone ? (d.status == DoseStatus.verified ? l.verified : l.markedByYou) : null,
                      value: d.isDone || _selected.contains(d.vaccineId),
                      onChanged: d.isDone
                          ? null
                          : (on) => setState(() => on ? _selected.add(d.vaccineId) : _selected.remove(d.vaccineId)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            DateField(
              label: l.dateGiven,
              value: _date,
              todaySuffix: true,
              first: widget.child.dobAd,
              last: today(),
              onChanged: (d) => setState(() => _date = d),
            ),
            const SizedBox(height: 16),
            KDropdown<String?>(
              label: l.whereGiven,
              value: _place,
              items: placeItems,
              onChanged: (p) => setState(() => _place = p),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () => showSnack(context, l.photoNotAvailable),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: KColors.borderSoft),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: KColors.green50, borderRadius: BorderRadius.circular(10)),
                      child: const Center(child: KIcon(KIcons.camera, size: 20, color: KColors.green700)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.addPhoto, style: KText.bodyMediumBold),
                          Text(l.addPhotoDesc, style: KText.caption),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            InfoBox(text: l.markNote),
            const SizedBox(height: 16),
            KButton(
              label: l.saveAsGiven,
              icon: KIcons.check,
              onPressed: _selected.isEmpty ? null : _save,
              loading: _busy,
            ),
            const SizedBox(height: 6),
            KButton(label: l.cancel, variant: KButtonVariant.ghost, onPressed: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }
}
