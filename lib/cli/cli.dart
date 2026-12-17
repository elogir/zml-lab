// The `zml-lab` command: ZML-Lab's saved runs and benchmarks from a terminal.
//
// It's the app's own binary, started through a symlink of that name (Launch
// in macos/Runner/AppDelegate.swift) on an engine without a window, so it
// runs the same benchmarker, reads the same database and draws the same
// charts. On Linux it comes without the app (main_cli.dart).
//
// Native-only; a stub keeps the app building on web.
export 'cli_stub.dart' if (dart.library.io) 'cli_io.dart';
