import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/config.dart';
import '../core/l10n_ext.dart';
import '../core/providers.dart';
import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import 'buttons.dart';
import 'form.dart';
import 'layout.dart';
import 'states.dart';

/// Nepali mobile number: 98 or 97 followed by 8 digits.
bool isValidPhone(String s) => RegExp(r'^9[78]\d{8}$').hasMatch(s);

const kMinPasswordLength = 8;

/// Password field with a show/hide toggle (every password field in the app uses this).
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.hint,
    this.onSubmitted,
    this.textInputAction = TextInputAction.next,
    this.autofillHints = const [AutofillHints.password],
  });
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final String? hint;
  final VoidCallback? onSubmitted;
  final TextInputAction textInputAction;
  final Iterable<String> autofillHints;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(widget.label),
        TextFormField(
          controller: widget.controller,
          obscureText: _hidden,
          enableSuggestions: false,
          autocorrect: false,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          onFieldSubmitted: (_) => widget.onSubmitted?.call(),
          validator: widget.validator,
          style: KText.bodyLarge,
          decoration: InputDecoration(
            hintText: widget.hint,
            suffixIcon: IconButton(
              tooltip: _hidden ? l.showPassword : l.hidePassword,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: KColors.textMuted),
              onPressed: () => setState(() => _hidden = !_hidden),
            ),
          ),
        ),
      ],
    );
  }
}

/// Validators shared by every form, with messages in the current language.
class KValidators {
  KValidators(this.context);
  final BuildContext context;

  String? phone(String? v) => isValidPhone((v ?? '').trim()) ? null : context.l10n.phoneInvalid;
  String? required(String? v) => (v ?? '').trim().isEmpty ? context.l10n.required : null;
  String? newPassword(String? v) =>
      (v ?? '').length < kMinPasswordLength ? context.l10n.passwordTooShort(kMinPasswordLength) : null;
  String? Function(String?) confirm(TextEditingController other) =>
      (v) => (v ?? '') != other.text ? context.l10n.passwordsDontMatch : null;
  String? name(String? v) => (v ?? '').trim().length < 2 ? context.l10n.nameTooShort : null;
}

/// "Step 2 of 6" with a progress bar, shown on every multi-step form.
class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.step, required this.total, required this.title, this.subtitle});
  final int step;
  final int total;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Overline(context.l10n.stepOf(f.n(step), f.n(total))),
        const SizedBox(height: 8),
        Semantics(
          label: context.l10n.stepOf('$step', '$total'),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: step / total,
              minHeight: 6,
              backgroundColor: KColors.green50,
              color: KColors.green700,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(title, style: KText.h3),
        if (subtitle != null) ...[const SizedBox(height: 4), Text(subtitle!, style: KText.bodySmall)],
      ],
    );
  }
}

/// Enter the 6-digit code sent to [phone]; calls [onVerified] with the server response
/// (`verificationToken`, and for registration `matchedChildren`).
/// Resend is enabled after 60 seconds. Used by registration and Forgot password.
class OtpStep extends ConsumerStatefulWidget {
  const OtpStep({
    super.key,
    required this.phone,
    required this.purpose,
    required this.onVerified,
    required this.onChangeNumber,
    this.resendAfter = 60,
    this.showCodeOnScreen = false,
  });
  final String phone;
  final String purpose; // register | reset_password
  final ValueChanged<Map<String, dynamic>> onVerified;
  final VoidCallback onChangeNumber;
  final int resendAfter;

  /// Shows the code the API returned (development only) above the input, like a worker's temporary password.
  final bool showCodeOnScreen;

  @override
  ConsumerState<OtpStep> createState() => _OtpStepState();
}

class _OtpStepState extends ConsumerState<OtpStep> {
  final _code = TextEditingController();
  Timer? _timer;
  late int _left = widget.resendAfter;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _left = widget.resendAfter);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left <= 1) t.cancel();
      if (mounted) setState(() => _left--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.text.length != 6 || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await ref
          .read(sessionProvider.notifier)
          .verifyOtp(phone: widget.phone, purpose: widget.purpose, code: _code.text);
      if (mounted) widget.onVerified(res);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = authErrorText(context, e);
        _code.clear();
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    try {
      await ref.read(sessionProvider.notifier).sendOtp(widget.phone, widget.purpose);
      if (!mounted) return;
      showSnack(context, context.l10n.codeResent);
      _startTimer();
    } catch (e) {
      if (mounted) showSnack(context, authErrorText(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final masked = '+977 ${f.n(widget.phone)}';
    final shownCode =
        widget.showCodeOnScreen ? ref.read(sessionProvider.notifier).devCodeFor(widget.phone, widget.purpose) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.enterCode, style: KText.h4),
        const SizedBox(height: 4),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('${l.sentTo(masked)} · ', style: KText.caption),
            InkWell(
              onTap: widget.onChangeNumber,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  l.changeNumber,
                  style: KText.caption.copyWith(color: KColors.green700, decoration: TextDecoration.underline),
                ),
              ),
            ),
          ],
        ),
        if (shownCode != null) ...[
          const SizedBox(height: 8),
          KCard(
            borderColor: KColors.green700,
            borderWidth: 2,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.yourCode, style: KText.caption),
                      SelectableText(
                        f.n(shownCode),
                        style: KText.h2.copyWith(color: KColors.green700, letterSpacing: 4),
                      ),
                      Text(l.codeAlsoSentBySms, style: KText.captionSmall),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    _code.text = shownCode;
                    setState(() {});
                    _verify();
                  },
                  child: Text(l.useCode),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        OtpInput(controller: _code, error: _error != null, digitBuilder: f.n, onCompleted: (_) => _verify()),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: KText.caption.copyWith(color: KColors.redInk)),
        ],
        const SizedBox(height: 12),
        if (_left > 0)
          Text(l.resendIn('${f.n(0)}:${f.n(_left.toString().padLeft(2, "0"))}'), style: KText.captionSmall)
        else
          Align(
            alignment: Alignment.centerLeft,
            child: KButton(
              label: l.resendNow,
              variant: KButtonVariant.ghost,
              size: KButtonSize.medium,
              expand: false,
              onPressed: _resend,
            ),
          ),
        const SizedBox(height: 12),
        KButton(label: l.verifyContinue, onPressed: _code.text.length == 6 ? _verify : null, loading: _busy),
        if (AppConfig.showDemoHint) ...[const SizedBox(height: 12), InfoBox(text: l.demoHint)],
      ],
    );
  }
}

/// Phone number entry that sends the OTP; handles "already registered" with a Log in instead button.
class PhoneStep extends ConsumerStatefulWidget {
  const PhoneStep({
    super.key,
    required this.controller,
    required this.purpose,
    required this.onSent,
    this.onLoginInstead,
    this.intro,
  });
  final TextEditingController controller;
  final String purpose;
  final VoidCallback onSent;
  final VoidCallback? onLoginInstead;
  final String? intro;

  @override
  ConsumerState<PhoneStep> createState() => _PhoneStepState();
}

class _PhoneStepState extends ConsumerState<PhoneStep> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  bool _registered = false;

  Future<void> _send() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _registered = false;
    });
    try {
      await ref.read(sessionProvider.notifier).sendOtp(widget.controller.text.trim(), widget.purpose);
      if (mounted) widget.onSent();
    } catch (e) {
      if (!mounted) return;
      if (ApiException.from(e).code == 'phone_registered') {
        setState(() => _registered = true);
      } else {
        showSnack(context, authErrorText(context, e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.intro != null) ...[Text(widget.intro!, style: KText.bodySmall), const SizedBox(height: 16)],
          PhoneField(
            controller: widget.controller,
            label: l.mobileNumber,
            validator: KValidators(context).phone,
            onSubmitted: _send,
          ),
          if (_registered) ...[
            const SizedBox(height: 12),
            InfoBox(text: l.errPhoneRegistered, tone: InfoTone.amber),
            if (widget.onLoginInstead != null) ...[
              const SizedBox(height: 8),
              KButton(label: l.loginInstead, variant: KButtonVariant.secondary, onPressed: widget.onLoginInstead),
            ],
          ],
          const SizedBox(height: 16),
          KButton(label: l.sendOtp, onPressed: _send, loading: _busy),
        ],
      ),
    );
  }
}

/// Server error in the current language (known codes are translated; others use the server text).
String authErrorText(BuildContext context, Object error) {
  final l = context.l10n;
  final e = ApiException.from(error);
  if (e.offline) return l.errorOffline;
  final d = e.details ?? const {};
  final f = context.fmt;
  switch (e.code) {
    case 'invalid_credentials':
      final left = d['triesLeft'];
      return left is int ? '${l.errWrongCredentials} ${l.errTriesLeft(f.n(left))}' : l.errWrongCredentials;
    case 'account_locked':
      return l.errLocked(f.n((d['minutes'] as int?) ?? 15));
    case 'wrong_portal':
      return switch (d['portal']) {
        'parent' => l.errWrongPortalParent,
        'admin' => l.errWrongPortalAdmin,
        _ => l.errWrongPortalHp,
      };
    case 'phone_registered':
      return l.errPhoneRegistered;
    case 'not_found' when e.message.contains('No Khop account'):
      return l.errPhoneNotRegistered;
    case 'otp_wrong':
      return l.errOtpWrong(f.n((d['attemptsLeft'] as int?) ?? 0));
    case 'otp_expired':
      return l.errOtpExpired;
    case 'otp_locked':
      return l.errOtpLocked;
    case 'otp_rate_limited' || 'otp_ip_limited':
      return l.errOtpRateLimited;
    case 'verification_expired':
      return l.errVerificationExpired;
    case 'account_disabled' || 'membership_disabled':
      return l.errAccountDisabled;
    case 'health_post_pending':
      return l.errHpPending;
    case 'health_post_rejected':
      return l.errHpRejected;
    case 'health_post_suspended':
      return l.errHpSuspended;
    case 'same_password':
      return l.errSamePassword;
    case 'unauthorized' when e.message.contains('current password'):
      return l.errCurrentPasswordWrong;
  }
  return e.message;
}

/// "Discard changes?" — true when the user chose to leave.
Future<bool> confirmDiscard(BuildContext context) async {
  final l = context.l10n;
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(l.discardTitle, style: KText.h4),
      content: Text(l.discardBody, style: KText.bodySmall),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.keepEditing)),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l.discard)),
      ],
    ),
  );
  return r ?? false;
}

/// Generic confirm dialog (approve, reject, deactivate...). Returns true when confirmed.
Future<bool> confirmAction(BuildContext context, {required String title, String? body, required String confirm}) async {
  final l = context.l10n;
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: KText.h4),
      content: body == null ? null : Text(body, style: KText.bodySmall),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(confirm)),
      ],
    ),
  );
  return r ?? false;
}

/// Back on a role's home screen asks "Exit Khop?" instead of going back to the login page.
class ExitGuard extends StatelessWidget {
  const ExitGuard({super.key, required this.child, this.onBackInstead});
  final Widget child;

  /// When set (e.g. another tab is open), back runs this instead of asking to exit.
  final bool Function()? onBackInstead;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      if (onBackInstead?.call() == true) return;
      final l = context.l10n;
      final exit = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l.exitTitle, style: KText.h4),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l.exit)),
          ],
        ),
      );
      if (exit == true) await SystemNavigator.pop();
    },
    child: child,
  );
}

/// Shows a temporary password with Copy and Share by SMS (Add worker, reset password).
Future<void> showTempPassword(
  BuildContext context, {
  required String title,
  required String phone,
  required String password,
  required bool smsSent,
  required Future<void> Function(String text) onShareSms,
}) {
  final l = context.l10n;
  final text = l.tempPasswordSms(phone, password);
  return showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: KText.h4),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.tempPasswordIntro, style: KText.bodySmall),
          const SizedBox(height: 12),
          KCard(
            borderColor: KColors.green700,
            borderWidth: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('+977 $phone', style: KText.caption),
                SelectableText(password, style: KText.h2.copyWith(color: KColors.green700, letterSpacing: 2)),
              ],
            ),
          ),
          if (smsSent) ...[const SizedBox(height: 8), Text(l.tempPasswordSent, style: KText.caption)],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: password));
            showSnack(context, l.copied);
          },
          child: Text(l.copy),
        ),
        TextButton(onPressed: () => onShareSms(text), child: Text(l.shareBySms)),
        TextButton(onPressed: () => Navigator.pop(c), child: Text(l.done)),
      ],
    ),
  );
}
