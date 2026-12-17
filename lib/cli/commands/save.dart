import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/perf/domain/run_recorder.dart';
import '../../features/saved_benchmarks/application/saved_benchmarks_providers.dart';
import '../cli_error.dart';
import '../runs.dart';

/// `zml-lab save`: adds to the saved benchmarks the perf runs that weren't,
/// or files.
class SaveCommand extends Command<int> {
  SaveCommand(this._container) {
    argParser.addOption('name', abbr: 'n', help: 'What to call it.');
  }

  final ProviderContainer _container;

  @override
  String get name => 'save';

  @override
  List<String> get aliases => const ['import'];

  @override
  String get description =>
      "Add runs to the app's saved benchmarks.\n\n"
      "Without <run>, the last perf run not saved, the app's or zml-lab "
      "perf's. Else u1 (that one), u2… from zml-lab ls --unsaved, or files: "
      '.jsonl.gz runs, .json and .zip exports.';

  @override
  String get summary => "Add a run to the app: the last one, or a file's.";

  @override
  String get invocation => 'zml-lab save [<run>…] [options]';

  @override
  Future<int> run() async {
    final args = argResults!;
    final what = args.rest.isEmpty ? const ['u1'] : args.rest;
    final name = args.option('name')?.trim() ?? '';
    if (name.isNotEmpty && what.length > 1) {
      usageException('--name is for one run, not ${what.length}');
    }
    // All of them before any is saved: saving u1 makes u2 the new u1.
    final files = [for (final w in what) unsavedRun(w) ?? _file(w)];

    var failed = false;
    for (final file in files) {
      final unsaved = file.startsWith('${unsavedRunsDir()}/');
      final result = await _import(file, name);
      for (final n in result.imported) {
        stdout.writeln('Saved "$n"');
      }
      for (final n in result.duplicates) {
        stdout.writeln('"$n" was saved already');
      }
      for (final (f, reason) in result.failed) {
        stderr.writeln('zml-lab: $f: $reason');
      }
      failed |= result.failed.isNotEmpty;
      // It's the app's now.
      if (unsaved && result.failed.isEmpty) await File(file).delete();
    }
    return failed ? 1 : 0;
  }

  String _file(String path) {
    if (File(path).existsSync()) return path;
    throw CliError('"$path" is neither an unsaved run (u1, u2…) nor a file');
  }

  /// Imports [file] as the app's Import does, called [name] if given.
  Future<RunImport> _import(String file, String name) async {
    final importer = _container.read(savedBrowserProvider.notifier);
    if (name.isEmpty) return importer.importRuns([file]);
    if (!file.endsWith(runFileExtension)) {
      throw const CliError('--name is for $runFileExtension runs');
    }
    // A copy with the name in it: the file itself stays as it is.
    final dir = await Directory.systemTemp.createTemp('zml-lab-save');
    try {
      final named = '${dir.path}/${file.split('/').last}';
      final Map<String, Object?> meta;
      try {
        meta = await namedMeta(file, name);
      } on FormatException catch (e) {
        throw CliError('$file: ${e.message}');
      }
      await exportRun(runFile: file, meta: meta, out: named);
      return await importer.importRuns([named]);
    } finally {
      await dir.delete(recursive: true);
    }
  }
}
