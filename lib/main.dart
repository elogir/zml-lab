import 'package:flterm/flterm.dart' show initializeForWeb;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'dart:async';

import 'app.dart';
import 'cli/cli.dart';
import 'core/bootstrap.dart';
import 'core/database/database_provider.dart';
import 'core/logging/app_log.dart';
import 'features/perf/domain/run_recorder.dart';
import 'features/settings/application/settings_controller.dart';
import 'repositories/endpoint_repository.dart';
import 'repositories/machine_repository.dart';

/// The `zml-lab` command's entry point, on an engine without a window (Launch
/// in macos/Runner/AppDelegate.swift).
@pragma('vm:entry-point')
Future<void> cliMain(List<String> args) => runCli(args);

Future<void> main() async {
  // Diagnostic log to /tmp/zml_lab.log so a crash leaves a trail even for the
  // double-clicked release app (whose stdout goes nowhere). Set up first, and
  // run everything inside a guarded zone so uncaught async errors are caught.
  AppLog.init();
  final prevDebugPrint = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {
    if (message != null) AppLog.write(message);
    prevDebugPrint(message, wrapWidth: wrapWidth);
  };
  FlutterError.onError = (details) {
    AppLog.error(
      details.exception,
      details.stack,
      context: details.context?.toString() ?? 'flutter',
    );
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLog.error(error, stack, context: 'platform');
    return false; // logged, but don't swallow — keep default behaviour
  };

  runZonedGuarded(
    _run,
    (error, stack) => AppLog.error(error, stack, context: 'zone'),
  );
}

Future<void> _run() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    // flterm renders via a WASM build of the Ghostty VT engine on web.
    // Keep it non-fatal: if the engine fails to init, the rest of the app
    // still boots (only the terminal pane degrades).
    try {
      await initializeForWeb(
        Uri.parse('assets/assets/libghostty-wasm32-freestanding.wasm'),
      );
    } catch (e) {
      debugPrint('flterm web init failed: $e');
    }
  } else {
    if (WindowManager.instance.getCurrent() case final window?) {
      // On macOS the title bar is the app's own (AppShell), around the
      // system's traffic lights.
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        window
          ..titleBarStyle = TitleBarStyle.hidden
          ..isWindowControlButtonsVisible = true
          ..backgroundColor = const Color(0x00000000).toNative();
      }
      window
        ..setSize(const Size(1240, 800).toNative(), false)
        ..minimumSize = const Size(960, 640).toNative()
        ..center()
        ..show()
        ..focus();
    }
  }

  // Own the container so we can seed the local machine and load settings
  // before the first frame (and so the same instance backs the whole app).
  final container = ProviderContainer();
  try {
    // Before the first frame so the persisted theme doesn't flash.
    await container.read(settingsControllerProvider.notifier).load();
  } catch (e) {
    debugPrint('settings load failed: $e');
  }
  try {
    await ensureLocalMachine(container.read(machineRepositoryProvider));
  } catch (e) {
    debugPrint('ensureLocalMachine failed: $e');
  }
  try {
    await syncEndpointKeys(
      container.read(endpointRepositoryProvider),
      container.read(apiKeyStoreProvider),
    );
  } catch (e) {
    debugPrint('syncEndpointKeys failed: $e');
  }
  // Recordings of runs deleted just before the last quit, their undo unused.
  unawaited(
    purgeTrashedRuns().catchError((Object e) {
      debugPrint('purgeTrashedRuns failed: $e');
    }),
  );
  // Runs the zml-lab command saves show up as they're saved.
  if (!kIsWeb) container.read(appDatabaseProvider).watchOtherProcesses();
  AppLog.write('boot ok — starting UI');

  runApp(
    UncontrolledProviderScope(container: container, child: const ZmlLabApp()),
  );
}
