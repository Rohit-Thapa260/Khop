import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import 'hp_details_form.dart';

/// Register a health post (R1, in-charge), 3 steps: 1 verify the in-charge's phone by OTP ·
/// 2 health post details · 3 in-charge name and password. Creates a pending post; the admin approves it.
class RegisterHealthPostScreen extends ConsumerStatefulWidget {
  const RegisterHealthPostScreen({super.key});

  @override
  ConsumerState<RegisterHealthPostScreen> createState() => _RegisterHealthPostScreenState();
}

class _RegisterHealthPostScreenState extends ConsumerState<RegisterHealthPostScreen> {
  static const total = 3;
  int _step = 1;
  final _phone = TextEditingController();
  bool _codeSent = false;
  String? _token;
  final _post = HpDraft();
  final _postForm = GlobalKey<FormState>();
  final _icForm = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  final _scroll = ScrollController();

  bool get _hasData => _phone.text.isNotEmpty || _post.hasData || _name.text.isNotEmpty;

  @override
  void dispose() {
    for (final c in [_phone, _name, _password, _confirm]) {
      c.dispose();
    }
    _post.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _go(int s) {
    FocusScope.of(context).unfocus();
    setState(() => _step = s);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _back() async {
    if (_step > 1) return _go(_step - 1);
    if (!_hasData || await confirmDiscard(context)) {
      if (mounted) context.pop();
    }
  }

  Future<void> _submit() async {
    if (_busy || !_icForm.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).registerHealthPost({
        'verificationToken': _token,
        'inchargeName': _name.text.trim(),
        'password': _password.text,
        'post': _post.toJson(),
      });
      // The router now shows "Waiting for admin approval".
    } catch (e) {
      if (mounted) showSnack(context, authErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final v = KValidators(context);
    final Widget body = switch (_step) {
      1 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StepHeader(step: 1, total: total, title: l.regStepPhoneInCharge, subtitle: l.regStepPhoneInChargeDesc),
          const SizedBox(height: 16),
          if (_token != null) ...[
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
              onLoginInstead: () => context.pushReplacement('/login/health-post'),
            )
          else
            OtpStep(
              phone: _phone.text.trim(),
              purpose: 'register',
              onChangeNumber: () => setState(() => _codeSent = false),
              onVerified: (r) {
                _token = r['verificationToken'] as String;
                _go(2);
              },
            ),
        ],
      ),
      2 => Form(
        key: _postForm,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StepHeader(step: 2, total: total, title: l.regStepHpDetails, subtitle: l.registerIntro),
            const SizedBox(height: 16),
            HpDetailsForm(draft: _post),
          ],
        ),
      ),
      _ => Form(
        key: _icForm,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StepHeader(step: 3, total: total, title: l.regStepInCharge, subtitle: l.regStepInChargeDesc),
              const SizedBox(height: 16),
              KTextField(
                label: l.yourNameInCharge,
                controller: _name,
                hint: l.inChargeHint,
                textCapitalization: TextCapitalization.words,
                keyboardType: TextInputType.name,
                validator: v.name,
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
                onSubmitted: _submit,
                validator: v.confirm(_password),
              ),
              const SizedBox(height: 16),
              InfoBox(text: l.smsWhenApproved, icon: KIcons.message),
            ],
          ),
        ),
      ),
    };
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
                child: KHeader(title: l.registerHealthPost, subtitle: l.forInCharge, onBack: _back),
              ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  children: [body],
                ),
              ),
              if (_step > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: _step == 2
                      ? KButton(
                          label: l.next,
                          onPressed: () {
                            if (_postForm.currentState!.validate()) _go(3);
                          },
                        )
                      : KButton(label: l.submitReview, onPressed: _submit, loading: _busy),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
