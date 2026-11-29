import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../widgets/states.dart';

/// H4 · Join your health post with the 6-character code from the in-charge.
class JoinScreen extends ConsumerStatefulWidget {
  const JoinScreen({super.key});

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _code = TextEditingController();
  String _role = 'fchv';
  int? _ward;
  String? _postName;
  bool _lookupFailed = false;
  bool _busy = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final s = ref.read(sessionProvider);
    if (s is SessionLoggedIn) _name.text = s.me.name ?? '';
    if (ref.read(registerIntentProvider)) {
      ref.read(registerIntentProvider.notifier).set(false);
      WidgetsBinding.instance.addPostFrameCallback((_) => context.push('/hp/register'));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  void _onCode(String v) {
    _debounce?.cancel();
    setState(() {
      _postName = null;
      _lookupFailed = false;
    });
    if (v.length != 6) return;
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final r = await ref.read(apiProvider).get<Map<String, dynamic>>('/health-posts/lookup', query: {'code': v});
        if (!mounted) return;
        setState(
          () =>
              _postName = context.lang == 'ne' ? (r['nameNe'] as String? ?? r['name'] as String) : r['name'] as String,
        );
      } catch (_) {
        if (mounted) setState(() => _lookupFailed = true);
      }
    });
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).post('/health-posts/join', {
        'code': _code.text.trim().toUpperCase(),
        'role': _role,
        'name': _name.text.trim(),
        'ward': ?_ward,
      });
      await ref.read(sessionProvider.notifier).refreshMe();
      if (mounted) context.go('/hp/waiting');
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
    return Form(
      key: _form,
      child: KPage(
        header: KHeader(title: l.joinHealthPost, onBack: () => ref.read(sessionProvider.notifier).logout()),
        bottom: KButton(label: l.sendRequest, onPressed: _submit, loading: _busy),
        children: [
          Text(l.joinIntro, style: KText.bodySmall),
          KTextField(
            label: l.yourFullName,
            controller: _name,
            textCapitalization: TextCapitalization.words,
            validator: (v) => (v ?? '').trim().length < 2 ? l.required : null,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KTextField(
                label: l.healthPostCode,
                controller: _code,
                hint: '4F7K2Q',
                textCapitalization: TextCapitalization.characters,
                style: KText.bodyLarge.copyWith(letterSpacing: 3),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  LengthLimitingTextInputFormatter(6),
                  _UpperCase(),
                ],
                onChanged: _onCode,
                validator: (v) => (v ?? '').length != 6 ? l.noCode : (_lookupFailed ? l.codeNotFound : null),
              ),
              if (_postName != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: KColors.green50, borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      const KIcon(KIcons.check, size: 16, color: KColors.green700),
                      const SizedBox(width: 8),
                      Text(_postName!, style: KText.labelSmall.copyWith(color: KColors.green700)),
                    ],
                  ),
                ),
              ],
              if (_lookupFailed) ...[const SizedBox(height: 8), InfoBox(text: l.codeNotFound, tone: InfoTone.red)],
              const SizedBox(height: 8),
              Text(l.noCode, style: KText.caption.copyWith(color: KColors.ink)),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FieldLabel(l.yourRole),
              OptionCard(title: l.roleFchvLong, selected: _role == 'fchv', onTap: () => setState(() => _role = 'fchv')),
              const SizedBox(height: 10),
              OptionCard(
                title: l.roleHealthWorker,
                selected: _role == 'health_worker',
                onTap: () => setState(() => _role = 'health_worker'),
              ),
            ],
          ),
          KDropdown<int>(
            label: l.wardYouCover,
            value: _ward,
            hint: l.select,
            items: [for (var i = 1; i <= 33; i++) (i, l.ward(f.n(i)))],
            onChanged: (v) => setState(() => _ward = v),
          ),
          Center(
            child: KButton(
              label: l.orRegister,
              variant: KButtonVariant.ghost,
              size: KButtonSize.medium,
              expand: false,
              onPressed: () => context.push('/hp/register'),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpperCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
