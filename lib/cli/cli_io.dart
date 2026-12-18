import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database_provider.dart';
import '../features/settings/application/settings_controller.dart';
import '../repositories/settings_repository.dart';
import 'cli_error.dart';
import 'commands/analyze.dart';
import 'commands/compare.dart';
import 'commands/completions.dart';
import 'commands/edit.dart';
import 'commands/export.dart';
import 'commands/ls.dart';
import 'commands/perf.dart';
import 'commands/rm.dart';
import 'commands/save.dart';
import 'commands/show.dart';

/// Runs the command line [args] (the first is the number of the copy of
/// stderr the launcher made, see Launch and linux/cli/main.cc), then exits.
Future<void> runCli(List<String> args) async {
  _restoreStderr(int.parse(args.first));
  runZonedGuarded(
    () async => _exit(await runCommand(args.skip(1).toList())),
    (e, stack) {
      // `zml-lab ls | head`: the reader has what it wanted.
      if (e is FileSystemException && e.osError?.errorCode == _epipe) exit(0);
      stderr.writeln('zml-lab: $e\n$stack');
      exit(70);
    },
    // Flutter sends what's printed (the usage) to the log.
    zoneSpecification: ZoneSpecification(
      print: (_, _, _, line) => stdout.writeln(line),
    ),
  );
}

const _epipe = 32;

Future<Never> _exit(int code) async {
  await stdout.flush();
  await stderr.flush();
  exit(code);
}

/// Points stderr back at [copy].
void _restoreStderr(int copy) => DynamicLibrary.process()
    .lookupFunction<Int32 Function(Int32, Int32), int Function(int, int)>(
      'dup2',
    )(copy, 2);

/// Every command there is.
CommandRunner<int> cliRunner(ProviderContainer container) =>
    CommandRunner<int>(
        'zml-lab',
        'ZML-Lab from the terminal: run benchmarks, and look at saved runs.',
      )
      ..addCommand(PerfCommand(container))
      ..addCommand(LsCommand(container))
      ..addCommand(ShowCommand(container))
      ..addCommand(CompareCommand(container))
      ..addCommand(AnalyzeCommand(container))
      ..addCommand(SaveCommand(container))
      ..addCommand(ExportCommand(container))
      ..addCommand(EditCommand(container))
      ..addCommand(RmCommand(container))
      ..addCommand(CompletionsCommand())
      ..addCommand(CompleteCommand(container));

/// Runs one command and returns its exit code: 0, 1 when it failed, 64 for a
/// command line it doesn't understand.
Future<int> runCommand(List<String> args) async {
  final container = ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWith(
        (ref) => ReadOnlySettingsRepository(
          DriftSettingsRepository(ref.watch(appDatabaseProvider)),
        ),
      ),
    ],
  );
  final runner = cliRunner(container);
  try {
    await container.read(settingsControllerProvider.notifier).load();
    return await runner.run(args) ?? 0;
  } on UsageException catch (e) {
    stderr.writeln('zml-lab: ${e.message}\n\n${e.usage}');
    return 64;
  } on CliError catch (e) {
    stderr.writeln('zml-lab: ${e.message}');
    return 1;
  } finally {
    container.dispose();
  }
}

/// The app's settings, for a command to start from: what it changes (a run's
/// parameters go through the same controller as the Perf tab's form) stays
/// its own.
class ReadOnlySettingsRepository implements SettingsRepository {
  ReadOnlySettingsRepository(this._settings);

  final SettingsRepository _settings;

  @override
  Future<Map<String, String>> all() => _settings.all();

  @override
  Future<void> put(String key, String value) async {}

  @override
  Future<void> remove(String key) async {}

  @override
  Future<void> clear() async {}
}
