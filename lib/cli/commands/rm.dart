import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/perf/domain/run_recorder.dart';
import '../../features/saved_benchmarks/domain/saved_entry.dart';
import '../../repositories/perf_report_repository.dart';
import '../../repositories/saved_benchmark_repository.dart';
import '../cli_error.dart';
import '../runs.dart';

/// `zml-lab rm`: deletes runs, saved or not.
class RmCommand extends Command<int> {
  RmCommand(this._container) {
    argParser.addFlag(
      'yes',
      abbr: 'y',
      negatable: false,
      help: "Don't ask first.",
    );
  }

  final ProviderContainer _container;

  @override
  String get name => 'rm';

  @override
  List<String> get aliases => const ['delete'];

  @override
  String get description =>
      'Delete runs, their recordings included. This can\'t be undone, so it '
      'asks first.\n\n'
      'Each <run> is a number from zml-lab ls (u1 for one not saved), a name '
      'or a part of one.';

  @override
  String get summary => 'Delete runs.';

  @override
  String get invocation => 'zml-lab rm <run>… [options]';

  @override
  Future<int> run() async {
    final args = argResults!;
    if (args.rest.isEmpty) usageException('Which runs?');
    final saved = await savedRuns(_container);
    // All of them before any goes: that changes the numbers. By what they
    // are, so one named twice is there once.
    final runs = <SavedEntry>{};
    final files = <String, SavedEntry>{};
    for (final what in args.rest) {
      if (what.endsWith(runFileExtension)) {
        throw CliError('$what is a file: rm deletes the runs ZML-Lab keeps');
      }
      if (unsavedRun(what) case final file?) {
        files[file] = await readRunFile(file);
      } else {
        runs.add(findSaved(what, saved));
      }
    }
    final names = [
      for (final r in [...runs, ...files.values]) r.name,
    ];
    if (!args.flag('yes') && !_confirm(names)) {
      stderr.writeln('Nothing deleted.');
      return 1;
    }

    for (final r in runs) {
      switch (r) {
        case PerfEntry(:final report):
          await _container.read(perfReportRepositoryProvider).delete(report.id);
          await deleteRun(report.id);
        case ChatEntry(:final benchmark):
          await _container
              .read(savedBenchmarkRepositoryProvider)
              .delete(benchmark.id);
      }
    }
    for (final file in files.keys) {
      await File(file).delete();
    }
    for (final n in names) {
      stdout.writeln('Deleted "$n"');
    }
    return 0;
  }

  bool _confirm(List<String> names) {
    for (final n in names) {
      stderr.writeln('  $n');
    }
    stderr.write(
      'Delete ${names.length == 1 ? 'it' : 'these ${names.length} runs'} '
      'for good? [y/N] ',
    );
    final answer = stdin.readLineSync()?.trim().toLowerCase();
    if (answer == null) {
      stderr.writeln();
      throw const CliError('nobody answered: pass --yes to delete');
    }
    return answer == 'y' || answer == 'yes';
  }
}
