import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/push/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark),
  );
  // Firebase is optional: without google-services.json the app runs with in-app notifications only.
  await PushService.initFirebase();
  runApp(
    ProviderScope(
      // Show errors right away instead of silently retrying (Riverpod 3 default).
      retry: (_, _) => null,
      child: const KhopApp(),
    ),
  );
}
