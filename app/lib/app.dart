import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers.dart';
import 'core/push/push_service.dart';
import 'core/router.dart';
import 'core/theme/theme.dart';
import 'l10n/gen/app_localizations.dart';

class KhopApp extends ConsumerStatefulWidget {
  const KhopApp({super.key});

  @override
  ConsumerState<KhopApp> createState() => _KhopAppState();
}

class _KhopAppState extends ConsumerState<KhopApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(sessionProvider.notifier).restore();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && ref.read(sessionProvider) is SessionLoggedIn) {
      ref.read(syncProvider.notifier).sync();
      ref.read(dataVersionProvider.notifier).bump();
      // Role / approval may have changed while the app was in the background.
      ref.read(sessionProvider.notifier).refreshMe();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final lang = ref.watch(localeProvider);
    // Registers the FCM token after login and routes notification taps.
    ref.listen(sessionProvider, (prev, next) {
      if (next is SessionLoggedIn && prev is! SessionLoggedIn) {
        ref.read(pushServiceProvider).onLogin();
      }
    });
    return MaterialApp.router(
      title: 'Khop',
      debugShowCheckedModeBanner: false,
      theme: buildKhopTheme(),
      routerConfig: router,
      scaffoldMessengerKey: scaffoldMessengerKey,
      locale: Locale(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // Respect the user's text size, but cap it so cards stay readable on small phones.
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 1, maxScaleFactor: 1.3)),
          child: child!,
        );
      },
    );
  }
}
