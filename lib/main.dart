import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/locale_controller.dart';
import 'ui/core/design.dart';
import 'app/runtime.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(XiaoyuBootstrap(initialize: _initialize));
}

Future<Widget> _initialize() async {
  await LiquidGlassShaders.ensureLoaded();
  LiquidGlassEngine.liteGlassOnSkia = true;
  final runtime = await AppRuntime.open();
  // Read before the first frame, so the interface does not start in one language
  // and change to another.
  final language = await runtime.storedLanguage();
  unawaited(runtime.reconcileKnownCalls());
  return ProviderScope(
    overrides: [
      runtimeProvider.overrideWithValue(runtime),
      storedLanguageProvider.overrideWithValue(language),
    ],
    child: const XiaoyuApp(),
  );
}
