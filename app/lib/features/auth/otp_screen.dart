import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/l10n_ext.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// P3 / H3 · Verify OTP: six boxes, resend timer, auto-submit when complete.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.phone, required this.role});
  final String phone;
  final String role;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _code = TextEditingController();
  Timer? _timer;
  int _left = 30;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _left = 30);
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
      await ref.read(sessionProvider.notifier).verifyOtp(phone: widget.phone, code: _code.text, role: widget.role);
      // The router redirect takes the user to the right home screen.
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorText(context, e);
        _code.clear();
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    try {
      await ref.read(sessionProvider.notifier).requestOtp(widget.phone);
      if (!mounted) return;
      showSnack(context, context.l10n.codeResent);
      _startTimer();
    } catch (e) {
      if (mounted) showSnack(context, errorText(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final masked = '+977 ${f.n(widget.phone)}';
    return KPage(
      header: KHeader(title: l.verifyNumber, onBack: () => context.pop()),
      bottom: KButton(label: l.verifyContinue, onPressed: _code.text.length == 6 ? _verify : null, loading: _busy),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.enterCode, style: KText.h3),
            const SizedBox(height: 4),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('${l.sentTo(masked)} · ', style: KText.caption),
                InkWell(
                  onTap: () => context.pop(),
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
          ],
        ),
        OtpInput(controller: _code, error: _error != null, digitBuilder: f.n, onCompleted: (_) => _verify()),
        if (_error != null) Text(_error!, style: KText.caption.copyWith(color: KColors.redInk)),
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
        if (AppConfig.showDemoHint) InfoBox(text: l.demoHint),
      ],
    );
  }
}
