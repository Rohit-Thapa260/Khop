import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/links.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/pills.dart';
import '../../widgets/states.dart';
import 'hp_data.dart';

/// H7 · Contact parent: a Call button and ready-made Nepali / English SMS templates.
Future<void> showContactSheet(BuildContext context, {required String childId}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: KColors.surface,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  builder: (_) => _ContactSheet(childId: childId, messenger: ScaffoldMessenger.of(context)),
);

class _ContactSheet extends ConsumerStatefulWidget {
  const _ContactSheet({required this.childId, required this.messenger});
  final String childId;
  final ScaffoldMessengerState messenger;

  @override
  ConsumerState<_ContactSheet> createState() => _ContactSheetState();
}

enum _Tpl { overdue, session, own }

class _ContactSheetState extends ConsumerState<_ContactSheet> {
  String _lang = 'ne'; // FCHVs and most parents prefer Nepali
  _Tpl _tpl = _Tpl.overdue;
  final _text = TextEditingController();
  bool _busy = false;
  bool _filled = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _fill(ContactInfo c) {
    _text.text = _tpl == _Tpl.own ? '' : c.template(_tpl == _Tpl.overdue ? 'overdue' : 'session', _lang);
  }

  Future<void> _send(ContactInfo c) async {
    if (_text.text.trim().length < 5) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).post('/hp/children/${widget.childId}/sms', {'body': _text.text.trim()});
      if (!mounted) return;
      Navigator.pop(context);
      widget.messenger.showSnackBar(SnackBar(content: Text(context.l10n.smsSent)));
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
    final async = ref.watch(contactProvider(widget.childId));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: async.when(
          loading: () => const SizedBox(height: 300, child: LoadingView()),
          error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(contactProvider(widget.childId))),
          data: (c) {
            if (!_filled) {
              _filled = true;
              _fill(c);
            }
            final first = (c.guardianName ?? '').split(' ').first;
            final rel = context.relationLabel(c.guardianRelation);
            return Column(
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
                Text('${l.contactParent}${first.isEmpty ? '' : ' · $first'}', style: KText.h3),
                Text('$rel · ${c.childName} · +977 ${f.n(c.phone)}', style: KText.caption),
                const SizedBox(height: 16),
                KButton(
                  label: l.callParent(first.isEmpty ? rel : first),
                  icon: KIcons.phone,
                  variant: KButtonVariant.secondary,
                  onPressed: () => launchUrl(Uri(scheme: 'tel', path: c.phone)),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Text(l.smsTemplate, style: KText.labelMedium)),
                    SizedBox(
                      width: 150,
                      child: KSegmented<String>(
                        height: 30,
                        options: [('ne', 'नेपाली'), ('en', 'English')],
                        value: _lang,
                        onChanged: (v) => setState(() {
                          _lang = v;
                          _fill(c);
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (t, label) in [
                      (_Tpl.overdue, l.tplOverdue),
                      (_Tpl.session, l.tplSession),
                      (_Tpl.own, l.tplOwn),
                    ])
                      KChip(
                        label: label,
                        selected: _tpl == t,
                        onTap: () => setState(() {
                          _tpl = t;
                          _fill(c);
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _text,
                  maxLines: 5,
                  minLines: 3,
                  maxLength: 480,
                  style: KText.bodyMedium,
                  decoration: InputDecoration(fillColor: KColors.ground, hintText: l.typeMessage),
                ),
                if (c.lastSmsAt != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: StatusPill(label: l.lastContacted(f.time(c.lastSmsAt!)), tone: PillTone.neutral),
                  ),
                KButton(label: l.sendSms, icon: KIcons.message, onPressed: () => _send(c), loading: _busy),
                const SizedBox(height: 6),
                KButton(
                  label: l.openSmsApp,
                  variant: KButtonVariant.ghost,
                  size: KButtonSize.medium,
                  onPressed: () => openSms(c.phone, _text.text),
                ),
                Text(l.onlyStaffSee, style: KText.captionSmall, textAlign: TextAlign.center),
              ],
            );
          },
        ),
      ),
    );
  }
}
