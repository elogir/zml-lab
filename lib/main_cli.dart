import 'cli/cli.dart';

/// The `zml-lab` command on its own, without the app: what Linux gets
/// (linux/cli/main.cc). On macOS it's the app's `cliMain` (main.dart).
Future<void> main(List<String> args) => runCli(args);
