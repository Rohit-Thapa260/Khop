import 'package:flutter/material.dart';

import '../core/api/api_client.dart';
import '../core/l10n_ext.dart';
import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import 'buttons.dart';
import 'k_icon.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Semantics(label: context.l10n.loading, child: const CircularProgressIndicator()),
      );
}

/// Placeholder blocks shown while a list loads (keeps the layout steady).
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 4, this.height = 72});
  final int count;
  final double height;
  @override
  Widget build(BuildContext context) => Semantics(
        label: context.l10n.loading,
        child: Column(
          children: [
            for (var i = 0; i < count; i++)
              Container(
                height: height,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(color: KColors.segment.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(14)),
              ),
          ],
        ),
      );
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.title, this.message, this.icon = KIcons.info, this.action, this.onAction});
  final String title;
  final String? message;
  final KIcons icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: KColors.green50, borderRadius: BorderRadius.circular(18)),
              child: Center(child: KIcon(icon, size: 28, color: KColors.green700)),
            ),
            const SizedBox(height: 14),
            Text(title, style: KText.h4, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 4),
              Text(message!, style: KText.bodySmall, textAlign: TextAlign.center),
            ],
            if (action != null) ...[
              const SizedBox(height: 16),
              KButton(label: action!, onPressed: onAction, size: KButtonSize.medium, expand: false),
            ],
          ],
        ),
      );
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final e = ApiException.from(error);
    return EmptyView(
      icon: KIcons.info,
      title: e.offline ? l.errorOffline : l.errorGeneric,
      message: e.offline ? l.errorNetwork : (e.message == 'Something went wrong' ? null : e.message),
      action: l.retry,
      onAction: onRetry,
    );
  }
}

/// Human message for an error, in the current language where we have one.
String errorText(BuildContext context, Object error) {
  final e = ApiException.from(error);
  if (e.offline) return context.l10n.errorOffline;
  return e.message;
}

void showSnack(BuildContext context, String text, {String? action, VoidCallback? onAction}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      action: action == null ? null : SnackBarAction(label: action, onPressed: onAction ?? () {}),
      duration: Duration(seconds: action == null ? 3 : 6),
    ));
}
