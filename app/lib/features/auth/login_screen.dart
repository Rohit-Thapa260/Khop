import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/k_icon.dart';
import '../../widgets/layout.dart';
import '../../widgets/nav.dart';
import '../../widgets/states.dart';

/// Validates a Nepali mobile number (10 digits, 96/97/98 prefix).
bool isValidPhone(String s) => RegExp(r'^9[678]\d{8}$').hasMatch(s);

/// P2 / H2 / N1 · Login & role. Phone number + role, then an SMS code.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.initialRole = 'parent'});
  final String initialRole;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController();
  final _form = GlobalKey<FormState>();
  late String _role = widget.initialRole;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(sessionProvider);
    if (s is SessionLoggedOut && s.expired) {
      WidgetsBinding.instance.addPostFrameCallback((_) => showSnack(context, context.l10n.sessionExpired));
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).requestOtp(_phone.text);
      if (!mounted) return;
      context.push('/otp', extra: {'phone': _phone.text, 'role': _role});
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Form(
      key: _form,
      child: KPage(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        gap: 0,
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KButton(label: l.sendOtp, onPressed: _send, loading: _busy),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                style: KText.captionSmall,
                children: [
                  TextSpan(text: '${l.termsPrefix} '),
                  TextSpan(
                    text: l.terms,
                    style: const TextStyle(color: KColors.green700, decoration: TextDecoration.underline),
                  ),
                  TextSpan(text: ' ${l.and} '),
                  TextSpan(
                    text: l.privacyPolicy,
                    style: const TextStyle(color: KColors.green700, decoration: TextDecoration.underline),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        children: [
          const Align(alignment: Alignment.centerRight, child: LanguageSwitch()),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: KColors.green700, borderRadius: BorderRadius.circular(18)),
              child: const Center(child: KIcon(KIcons.shieldCheck, size: 30, color: KColors.surface)),
            ),
          ),
          const SizedBox(height: 8),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('खोप', style: KText.displayXL.copyWith(color: KColors.green700)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('Khop', style: KText.h4.copyWith(color: KColors.textMuted)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(l.tagline, style: KText.h3),
          const SizedBox(height: 8),
          Text('${l.taglineNe}। ${l.loginIntro}', style: KText.bodySmall),
          const SizedBox(height: 20),
          Overline(l.continueAs),
          const SizedBox(height: 10),
          OptionCard(
            title: l.roleParent,
            subtitle: l.roleParentDesc,
            selected: _role == 'parent',
            onTap: () => setState(() => _role = 'parent'),
          ),
          const SizedBox(height: 10),
          OptionCard(
            title: l.roleStaff,
            subtitle: l.roleStaffDesc,
            selected: _role == 'staff',
            onTap: () => setState(() => _role = 'staff'),
          ),
          if (_role == 'staff') ...[
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                style: KText.caption,
                children: [
                  TextSpan(text: '${l.hpNotOnKhop} '),
                  TextSpan(
                    text: l.registerIt,
                    style: KText.caption.copyWith(
                      color: KColors.green700,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                    ),
                    recognizer: TapGestureRecognizer()..onTap = _registerInfo,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          PhoneField(
            controller: _phone,
            label: l.mobileNumber,
            onSubmitted: _send,
            validator: (v) => isValidPhone(v ?? '') ? null : l.phoneInvalid,
          ),
        ],
      ),
    );
  }

  /// Registering a health post starts with logging in as staff; after the OTP the app opens R1.
  void _registerInfo() {
    ref.read(registerIntentProvider.notifier).set(true);
    showSnack(context, '${context.l10n.registerHealthPost}: ${context.l10n.mobileNumber} → ${context.l10n.sendOtp}');
  }
}
