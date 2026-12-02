import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/push/push_service.dart';
import '../../core/theme/typography.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/buttons.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// Forgot password (parent and health post login pages): phone → OTP → new password.
/// This is a reset, not a login: afterwards the user logs in with the new password.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.portal = 'parent'});
  final String portal;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _form = GlobalKey<FormState>();
  int _step = 1;
  String? _token;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _back() {
    if (_step > 1) {
      setState(() => _step = _step == 3 ? 1 : _step - 1); // a used code cannot be entered again
    } else {
      context.pop();
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).resetPassword(verificationToken: _token!, password: _password.text);
      if (!mounted) return;
      showSnack(context, context.l10n.passwordResetDone);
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
    final v = KValidators(context);
    return PopScope(
      canPop: _step == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Form(
        key: _form,
        child: KPage(
          header: KHeader(title: l.forgotPasswordTitle, onBack: _back),
          children: [
            switch (_step) {
              1 => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StepHeader(step: 1, total: 3, title: l.resetStepPhone, subtitle: l.resetIntro),
                  const SizedBox(height: 16),
                  PhoneStep(controller: _phone, purpose: 'reset_password', onSent: () => setState(() => _step = 2)),
                ],
              ),
              2 => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StepHeader(step: 2, total: 3, title: l.verifyNumber),
                  const SizedBox(height: 16),
                  OtpStep(
                    phone: _phone.text.trim(),
                    purpose: 'reset_password',
                    onChangeNumber: () => setState(() => _step = 1),
                    onVerified: (r) => setState(() {
                      _token = r['verificationToken'] as String;
                      _step = 3;
                    }),
                  ),
                ],
              ),
              _ => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StepHeader(step: 3, total: 3, title: l.setNewPassword),
                  const SizedBox(height: 16),
                  PasswordField(
                    label: l.newPassword,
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
                    onSubmitted: _save,
                    validator: v.confirm(_password),
                  ),
                  const SizedBox(height: 20),
                  KButton(label: l.savePassword, onPressed: _save, loading: _busy),
                ],
              ),
            },
          ],
        ),
      ),
    );
  }
}

/// Change password (profile, every role). With [forced] it is the first-login screen for a worker
/// whose in-charge gave them a temporary password: no back, only Save or Log out.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key, this.forced = false});
  final bool forced;

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_current, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).changePassword(current: _current.text, next: _password.text);
      if (!mounted) return;
      showSnack(context, context.l10n.passwordChanged);
      // Forced: the router now allows the home screen. Otherwise go back to the profile.
      if (!widget.forced && context.canPop()) context.pop();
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
    return PopScope(
      canPop: !widget.forced,
      child: Form(
        key: _form,
        child: KPage(
          header: KHeader(title: l.changePassword, showBack: !widget.forced),
          bottom: KButton(label: l.savePassword, onPressed: _save, loading: _busy),
          children: [
            if (widget.forced) ...[
              const HeroIcon(icon: KIcons.shieldCheck),
              Text(l.setOwnPasswordTitle, style: KText.h3),
              Text(l.setOwnPasswordIntro, style: KText.bodySmall),
            ],
            PasswordField(
              label: widget.forced ? l.temporaryPassword : l.currentPassword,
              controller: _current,
              autofillHints: const [AutofillHints.password],
              validator: v.required,
            ),
            PasswordField(
              label: l.newPassword,
              hint: l.passwordHint(kMinPasswordLength),
              controller: _password,
              autofillHints: const [AutofillHints.newPassword],
              validator: v.newPassword,
            ),
            PasswordField(
              label: l.confirmPassword,
              controller: _confirm,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              onSubmitted: _save,
              validator: v.confirm(_password),
            ),
            if (widget.forced)
              Center(
                child: TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () =>
                      ref.read(sessionProvider.notifier).logout(fcmToken: ref.read(pushServiceProvider).token),
                  child: Text(l.logout),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
