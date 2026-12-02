import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// Login with phone + password (P2 / H2 restyled). [portal] is `parent` or `health_post`;
/// each page only accepts its own roles. There is never an OTP at login.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, required this.portal});
  final String portal;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _rightPortal; // set when the account belongs to another login page

  bool get _isParent => widget.portal == 'parent';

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
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _rightPortal = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .login(phone: _phone.text.trim(), password: _password.text, portal: widget.portal);
      // The router redirect opens the home screen for the role.
    } catch (e) {
      if (!mounted) return;
      final ex = ApiException.from(e);
      setState(() {
        _error = authErrorText(context, e);
        if (ex.code == 'wrong_portal') _rightPortal = ex.details?['portal'] as String?;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _goToRightPortal() {
    final route = switch (_rightPortal) {
      'parent' => '/login/parent',
      'admin' => '/admin/login',
      _ => '/login/health-post',
    };
    context.pushReplacement(route);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final title = _isParent ? l.parentLogin : l.healthPostLogin;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: KPage(
          header: KHeader(title: title, subtitle: _isParent ? l.roleParent : l.hpLoginSubtitle),
          bottom: KButton(key: const Key('login-submit'), label: l.logIn, onPressed: _login, loading: _busy),
          children: [
            PhoneField(controller: _phone, label: l.mobileNumber, validator: KValidators(context).phone),
            PasswordField(
              label: l.password,
              controller: _password,
              textInputAction: TextInputAction.done,
              onSubmitted: _login,
              validator: KValidators(context).required,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => context.push('/forgot-password?portal=${widget.portal}'),
                child: Text(l.forgotPassword, style: KText.bodyMediumBold.copyWith(color: KColors.green700)),
              ),
            ),
            if (_error != null) ...[
              InfoBox(text: _error!, tone: InfoTone.red),
              if (_rightPortal != null)
                KButton(
                  label: switch (_rightPortal) {
                    'parent' => l.goParentLogin,
                    'admin' => l.goAdminLogin,
                    _ => l.goHpLogin,
                  },
                  variant: KButtonVariant.secondary,
                  onPressed: _goToRightPortal,
                ),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_isParent ? l.noAccount : l.hpNotOnKhop, style: KText.bodySmall),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => context.pushReplacement(_isParent ? '/register/parent' : '/register/health-post'),
                  child: Text(
                    _isParent ? l.register : l.registerIt,
                    style: KText.bodyMediumBold.copyWith(color: KColors.green700),
                  ),
                ),
              ],
            ),
            if (!_isParent) InfoBox(text: l.workersGetAccountInfo),
          ],
        ),
      ),
    );
  }
}

/// Separate admin login (/admin/login): admin email or phone + password. Admin role only.
class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).adminLogin(identifier: _id.text.trim(), password: _password.text);
    } catch (e) {
      if (mounted) setState(() => _error = authErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: KPage(
          header: KHeader(title: l.adminLogin, subtitle: l.adminLoginSubtitle),
          bottom: KButton(label: l.logIn, onPressed: _login, loading: _busy),
          children: [
            KTextField(
              label: l.adminIdentifier,
              controller: _id,
              hint: 'admin@khop.test',
              keyboardType: TextInputType.emailAddress,
              validator: KValidators(context).required,
            ),
            PasswordField(
              label: l.password,
              controller: _password,
              textInputAction: TextInputAction.done,
              onSubmitted: _login,
              validator: KValidators(context).required,
            ),
            if (_error != null) InfoBox(text: _error!, tone: InfoTone.red),
          ],
        ),
      ),
    );
  }
}
