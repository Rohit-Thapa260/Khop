import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/push/push_service.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/format.dart';
import '../../models/models.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import '../parent/child_forms.dart';
import '../parent/health_post_picker.dart';

/// Parent or guardian registration, 6 steps with "Step X of 6":
/// 1 phone + OTP · 2 name, relationship, password · 3 health post · 4 child · 5 vaccines already given ·
/// 6 summary (add another child, then create the account).
/// The account is created only at the end, after the OTP was verified and the password set.
/// Going back keeps everything that was entered; leaving asks "Discard changes?".
class RegisterParentScreen extends ConsumerStatefulWidget {
  const RegisterParentScreen({super.key});

  @override
  ConsumerState<RegisterParentScreen> createState() => _RegisterParentScreenState();
}

class _RegisterParentScreenState extends ConsumerState<RegisterParentScreen> {
  static const total = 6;
  int _step = 1;

  // Step 1
  final _phone = TextEditingController();
  bool _codeSent = false;
  String? _token;
  List<Map<String, dynamic>> _matches = const [];

  // Step 2
  final _detailsForm = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _relationship = 'mother';

  // Step 3
  HealthPostRef? _post;

  // Steps 4-5
  final _childForm = GlobalKey<FormState>();
  final List<ChildDraft> _children = [ChildDraft()];
  int _current = 0;
  bool _childErrors = false;

  bool _busy = false;
  final _scroll = ScrollController();

  ChildDraft get _child => _children[_current];

  bool get _hasData =>
      _phone.text.isNotEmpty || _name.text.isNotEmpty || _password.text.isNotEmpty || _children.any((c) => c.hasData);

  @override
  void dispose() {
    for (final c in [_phone, _name, _password, _confirm]) {
      c.dispose();
    }
    for (final c in _children) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _go(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _back() async {
    if (_step > 1) {
      // Step 4 for a second child goes back to the summary instead of the health post.
      if (_step == 4 && _current > 0) return _go(6);
      return _go(_step - 1);
    }
    if (!_hasData || await confirmDiscard(context)) {
      if (mounted) context.pop();
    }
  }

  void _next() {
    switch (_step) {
      case 2:
        if (!_detailsForm.currentState!.validate()) return;
        _go(3);
      case 3:
        _go(4);
      case 4:
        setState(() => _childErrors = true);
        if (!_childForm.currentState!.validate() || _child.dob == null) return;
        _go(5);
      case 5:
        _go(6);
    }
  }

  void _addAnotherChild() {
    setState(() {
      _children.add(ChildDraft());
      _current = _children.length - 1;
      _childErrors = false;
    });
    _go(4);
  }

  void _editChild(int i) {
    setState(() => _current = i);
    _go(4);
  }

  void _removeChild(int i) {
    setState(() {
      _children.removeAt(i).dispose();
      if (_children.isEmpty) _children.add(ChildDraft());
      _current = 0;
    });
  }

  /// Children that are complete enough to save (a skipped empty child is ignored).
  List<ChildDraft> get _completeChildren =>
      _children.where((c) => c.name.text.trim().isNotEmpty && c.dob != null).toList();

  Future<void> _create() async {
    if (_busy) return;
    final l = context.l10n;
    final f = context.fmt;
    if (_completeChildren.isEmpty && _matches.isEmpty) {
      showSnack(context, l.addOneChild);
      return _editChild(0);
    }
    setState(() => _busy = true);
    try {
      final kids = <Map<String, dynamic>>[];
      for (final c in _completeChildren) {
        final plan = await ref.read(planProvider(isoDate(c.dob!)).future);
        kids.add(c.toJson(plan));
      }
      final res = await ref.read(sessionProvider.notifier).registerParent({
        'verificationToken': _token,
        'name': _name.text.trim(),
        'relationship': _relationship,
        'password': _password.text,
        'healthPostId': ?_post?.id,
        'children': kids,
      });
      final linked = (res['linkedChildren'] as List?)?.length ?? 0;
      // The router opens Home now; the snackbar survives the navigation.
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(content: Text(linked > 0 ? l.welcomeLinked(f.n(linked)) : l.welcomeToKhop)),
      );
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
      child: Scaffold(
        backgroundColor: KColors.ground,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: KHeader(title: l.registerParentTitle, onBack: _back),
              ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  children: [_body(context)],
                ),
              ),
              if (_bottom(context) case final b?) Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: b),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _bottom(BuildContext context) {
    final l = context.l10n;
    return switch (_step) {
      1 => null, // the phone / OTP widgets have their own buttons
      2 || 3 || 4 => KButton(key: Key('reg-next-$_step'), label: l.next, onPressed: _next),
      5 => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          KButton(key: const Key('reg-next-5'), label: l.next, onPressed: _next),
          const SizedBox(height: 8),
          KButton(
            label: l.skipForNow,
            variant: KButtonVariant.ghost,
            onPressed: () {
              _child.ticked.clear();
              _go(6);
            },
          ),
        ],
      ),
      _ => KButton(key: const Key('reg-create'), label: l.createAccount, onPressed: _create, loading: _busy),
    };
  }

  Widget _body(BuildContext context) {
    final l = context.l10n;
    final v = KValidators(context);
    switch (_step) {
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StepHeader(step: 1, total: total, title: l.regStepPhone, subtitle: l.regStepPhoneDesc),
            const SizedBox(height: 16),
            if (_token != null) ...[
              // Already verified (came back from step 2): keep it, or change the number.
              InfoBox(text: l.phoneVerifiedAs('+977 ${context.fmt.n(_phone.text)}'), icon: KIcons.check),
              const SizedBox(height: 12),
              KButton(label: l.next, onPressed: () => _go(2)),
              TextButton(
                onPressed: () => setState(() {
                  _token = null;
                  _codeSent = false;
                }),
                child: Text(l.changeNumber),
              ),
            ] else if (!_codeSent)
              PhoneStep(
                controller: _phone,
                purpose: 'register',
                onSent: () => setState(() => _codeSent = true),
                onLoginInstead: () => context.pushReplacement('/login/parent'),
              )
            else
              OtpStep(
                phone: _phone.text.trim(),
                purpose: 'register',
                showCodeOnScreen: true,
                onChangeNumber: () => setState(() => _codeSent = false),
                onVerified: (r) {
                  _token = r['verificationToken'] as String;
                  _matches = ((r['matchedChildren'] as List?) ?? const []).cast<Map<String, dynamic>>();
                  _go(2);
                },
              ),
          ],
        );
      case 2:
        return Form(
          key: _detailsForm,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StepHeader(step: 2, total: total, title: l.regStepDetails),
                const SizedBox(height: 16),
                KTextField(
                  label: l.yourFullName,
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  keyboardType: TextInputType.name,
                  validator: v.name,
                ),
                const SizedBox(height: 16),
                FieldLabel(l.relationshipToChild),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final r in const ['mother', 'father', 'guardian', 'other'])
                      ChoiceChip(
                        label: Text(context.relationLabel(r)),
                        selected: _relationship == r,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) => setState(() => _relationship = r),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                PasswordField(
                  label: l.password,
                  hint: l.passwordHint(kMinPasswordLength),
                  controller: _password,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: v.newPassword,
                ),
                const SizedBox(height: 16),
                PasswordField(
                  label: l.confirmPassword,
                  controller: _confirm,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: v.confirm(_password),
                ),
              ],
            ),
          ),
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StepHeader(step: 3, total: total, title: l.regStepHealthPost, subtitle: l.regStepHealthPostDesc),
            const SizedBox(height: 16),
            HealthPostPicker(selected: _post, onSelected: (p) => setState(() => _post = p)),
          ],
        );
      case 4:
        return Form(
          key: _childForm,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StepHeader(
                step: 4,
                total: total,
                title: _current == 0 ? l.regStepChild : l.regStepAnotherChild,
                subtitle: _matches.isNotEmpty ? l.matchesWillLink(context.fmt.n(_matches.length)) : null,
              ),
              const SizedBox(height: 16),
              ChildDetailsForm(draft: _child, showErrors: _childErrors, onChanged: () => setState(() {})),
              if (_matches.isNotEmpty && _current == 0) ...[
                const SizedBox(height: 12),
                KButton(
                  label: l.skipNoOtherChild,
                  variant: KButtonVariant.ghost,
                  onPressed: () {
                    _child.name.clear();
                    _child.dob = null;
                    _go(6);
                  },
                ),
              ],
            ],
          ),
        );
      case 5:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StepHeader(
              step: 5,
              total: total,
              title: l.regStepPastDoses(_child.name.text.trim()),
              subtitle: l.regStepPastDosesDesc,
            ),
            const SizedBox(height: 16),
            PastDosesChecklist(draft: _child, onChanged: () => setState(() {})),
          ],
        );
      default:
        return _summary(context);
    }
  }

  Widget _summary(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepHeader(step: 6, total: total, title: l.regStepSummary, subtitle: l.regStepSummaryDesc),
        const SizedBox(height: 16),
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Overline(l.you),
              const SizedBox(height: 6),
              Text(_name.text.trim(), style: KText.bodyLargeBold),
              Text('${context.relationLabel(_relationship)} · +977 ${f.n(_phone.text)}', style: KText.caption),
              const SizedBox(height: 10),
              Overline(l.healthPost),
              const SizedBox(height: 6),
              Text(_post?.localName(context.lang) ?? l.noHealthPostYet, style: KText.bodyMediumBold),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Overline(l.children),
        const SizedBox(height: 8),
        for (final m in _matches) ...[
          KCard(
            color: KColors.green50,
            child: Row(
              children: [
                const KIcon(KIcons.check, size: 20, color: KColors.green700),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m['name'] as String, style: KText.bodyLargeBold),
                      Text(
                        l.foundAtHealthPost(
                          (context.lang == 'ne' ? m['healthPostNe'] : null) as String? ??
                              m['healthPost'] as String? ??
                              '—',
                        ),
                        style: KText.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        for (final (i, c) in _children.indexed)
          if (c.name.text.trim().isNotEmpty && c.dob != null) ...[
            KCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name.text.trim(), style: KText.bodyLargeBold),
                        Text(
                          '${context.sexLabel(c.sex)} · ${l.bornOn(f.bs(c.dob!))} · ${l.dosesMarkedCount(f.n(c.ticked.length))}',
                          style: KText.caption,
                        ),
                      ],
                    ),
                  ),
                  TextButton(onPressed: () => _editChild(i), child: Text(l.edit)),
                  if (_completeChildren.length > 1 || _matches.isNotEmpty)
                    IconButton(
                      tooltip: l.remove,
                      icon: const Icon(Icons.close, color: KColors.textMuted),
                      onPressed: () => _removeChild(i),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        KButton(
          key: const Key('reg-add-another'),
          label: l.addAnotherChild,
          icon: KIcons.plus,
          variant: KButtonVariant.secondary,
          onPressed: _addAnotherChild,
        ),
      ],
    );
  }
}
