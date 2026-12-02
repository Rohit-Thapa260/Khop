import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/format.dart';
import '../../models/models.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/buttons.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import 'child_forms.dart';
import 'parent_data.dart';

/// P5 · Add a child (after registration): the same two steps as registration steps 4 and 5 —
/// child details, then vaccines already given. The 18 doses are generated on the server.
class AddChildScreen extends ConsumerStatefulWidget {
  const AddChildScreen({super.key});

  @override
  ConsumerState<AddChildScreen> createState() => _AddChildScreenState();
}

class _AddChildScreenState extends ConsumerState<AddChildScreen> {
  final _form = GlobalKey<FormState>();
  final _draft = ChildDraft();
  int _step = 1;
  bool _errors = false;
  bool _busy = false;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _back() async {
    if (_step == 2) return setState(() => _step = 1);
    if (!_draft.hasData || await confirmDiscard(context)) {
      if (mounted) context.pop();
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final plan = await ref.read(planProvider(isoDate(_draft.dob!)).future);
      final res = await ref.read(apiProvider).post<Map<String, dynamic>>('/children', _draft.toJson(plan));
      final child = ChildModel.fromJson(res);
      ref.invalidate(childrenProvider);
      ref.read(selectedChildIdProvider.notifier).select(child.id);
      await ref.read(sessionProvider.notifier).refreshMe();
      if (!mounted) return;
      showSnack(context, context.l10n.childAdded(child.firstName));
      context.go('/home');
    } catch (e) {
      if (mounted) showSnack(context, authErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Form(
        key: _form,
        child: KPage(
          header: KHeader(title: l.addChild, onBack: _back),
          bottom: _step == 1
              ? KButton(
                  label: l.next,
                  onPressed: () {
                    setState(() => _errors = true);
                    if (_form.currentState!.validate() && _draft.dob != null) setState(() => _step = 2);
                  },
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KButton(label: l.createCard, onPressed: _save, loading: _busy),
                    const SizedBox(height: 8),
                    KButton(
                      label: l.skipForNow,
                      variant: KButtonVariant.ghost,
                      onPressed: _busy
                          ? null
                          : () {
                              _draft.ticked.clear();
                              _save();
                            },
                    ),
                  ],
                ),
          children: [
            if (_step == 1) ...[
              StepHeader(step: 1, total: 2, title: l.regStepChild, subtitle: l.addChildIntro),
              ChildDetailsForm(draft: _draft, showErrors: _errors, onChanged: () => setState(() {})),
            ] else ...[
              StepHeader(
                step: 2,
                total: 2,
                title: l.regStepPastDoses(_draft.name.text.trim()),
                subtitle: l.regStepPastDosesDesc,
              ),
              PastDosesChecklist(draft: _draft, onChanged: () => setState(() {})),
            ],
          ],
        ),
      ),
    );
  }
}

/// Edit a child's name, sex or date of birth. A new birth date moves the due dates of open doses.
class EditChildScreen extends ConsumerStatefulWidget {
  const EditChildScreen({super.key, required this.childId});
  final String childId;

  @override
  ConsumerState<EditChildScreen> createState() => _EditChildScreenState();
}

class _EditChildScreenState extends ConsumerState<EditChildScreen> {
  final _form = GlobalKey<FormState>();
  final _draft = ChildDraft();
  ChildModel? _child;
  bool _dirty = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final kids = ref.read(childrenProvider).value?.data ?? const <ChildModel>[];
    _child = kids.where((c) => c.id == widget.childId).firstOrNull;
    if (_child != null) {
      _draft.name.text = _child!.name;
      _draft.sex = _child!.sex;
      _draft.dob = _child!.dobAd;
    }
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate() || _draft.dob == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).patch('/children/${widget.childId}', {
        'name': _draft.name.text.trim(),
        'sex': _draft.sex,
        'dobAd': isoDate(_draft.dob!),
      });
      ref.invalidate(childrenProvider);
      if (!mounted) return;
      showSnack(context, context.l10n.childUpdated);
      context.pop();
    } catch (e) {
      if (mounted) showSnack(context, authErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (_child == null) {
      return KPage(
        header: KHeader(title: l.editChild),
        children: [EmptyView(title: l.errorGeneric)],
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (!_dirty || await confirmDiscard(context)) {
          if (context.mounted) context.pop();
        }
      },
      child: Form(
        key: _form,
        child: KPage(
          header: KHeader(title: l.editChild, onBack: () => Navigator.of(context).maybePop()),
          bottom: KButton(label: l.save, onPressed: _save, loading: _busy),
          children: [
            ChildDetailsForm(draft: _draft, showErrors: true, onChanged: () => setState(() => _dirty = true)),
            if (_draft.dob != _child!.dobAd) InfoBox(text: l.dobChangeNote, tone: InfoTone.amber),
          ],
        ),
      ),
    );
  }
}

/// Mark vaccines already given (from the paper card) from the child's profile, same checklist as registration.
class PastDosesScreen extends ConsumerStatefulWidget {
  const PastDosesScreen({super.key, required this.childId});
  final String childId;

  @override
  ConsumerState<PastDosesScreen> createState() => _PastDosesScreenState();
}

class _PastDosesScreenState extends ConsumerState<PastDosesScreen> {
  final _draft = ChildDraft();
  ChildModel? _child;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final kids = ref.read(childrenProvider).value?.data ?? const <ChildModel>[];
    _child = kids.where((c) => c.id == widget.childId).firstOrNull;
    if (_child != null) {
      _draft.name.text = _child!.name;
      _draft.dob = _child!.dobAd;
    }
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_draft.ticked.isEmpty) return showSnack(context, context.l10n.selectAtLeastOne);
    setState(() => _busy = true);
    try {
      final plan = await ref.read(planProvider(isoDate(_draft.dob!)).future);
      await ref.read(apiProvider).post('/children/${widget.childId}/past-doses', {
        'givenDoses': _draft.givenDoses(plan),
      });
      ref.invalidate(childrenProvider);
      if (!mounted) return;
      showSnack(context, context.l10n.savedAsGiven(_draft.ticked.length));
      context.pop();
    } catch (e) {
      if (mounted) showSnack(context, authErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = _child;
    if (c == null) {
      return KPage(header: KHeader(title: l.markPastDoses), children: [EmptyView(title: l.errorGeneric)]);
    }
    final recorded = {
      for (final d in c.doses)
        if (d.status == DoseStatus.givenByParent || d.status == DoseStatus.verified) d.vaccineId,
    };
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_draft.ticked.isEmpty || await confirmDiscard(context)) {
          if (context.mounted) context.pop();
        }
      },
      child: KPage(
        header: KHeader(title: l.markPastDoses, subtitle: c.name, onBack: () => Navigator.of(context).maybePop()),
        bottom: KButton(label: l.saveAsGiven, onPressed: _save, loading: _busy),
        children: [
          InfoBox(text: l.regStepPastDosesDesc, tone: InfoTone.green),
          PastDosesChecklist(draft: _draft, alreadyRecorded: recorded, onChanged: () => setState(() {})),
          const SizedBox(height: 4, child: ColoredBox(color: KColors.ground)),
        ],
      ),
    );
  }
}
