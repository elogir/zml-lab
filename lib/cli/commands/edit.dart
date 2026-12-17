import 'dart:io';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/perf/domain/run_recorder.dart';
import '../../features/saved_benchmarks/domain/saved_entry.dart';
import '../../features/saved_benchmarks/domain/saved_files.dart';
import '../../models/run_meta.dart';
import '../../repositories/perf_report_repository.dart';
import '../../repositories/saved_benchmark_repository.dart';
import '../runs.dart';
import '../term/style.dart';

/// The options that set a run's details, and where each is in meta.json: the
/// [runMetaFields], as the app's Edit details has them.
const editOptions = {
  'name': 'label',
  'model': 'model.name',
  'hardware': 'hardware.description',
  'server-version': 'server.version',
  'server-commit': 'server.commit',
  'tags': 'tags',
  'notes': 'notes',
};

/// `zml-lab edit`: changes runs' details, as the app's Edit details.
class EditCommand extends Command<int> {
  EditCommand(this._container) {
    argParser
      ..addOption('name', abbr: 'n', help: 'What the run is called.')
      ..addOption(
        'model',
        abbr: 'm',
        help: 'The model shown; "" for the one the requests named.',
      )
      ..addOption('hardware', help: 'What the server ran on, like "4x TPU v7x".')
      ..addOption('server-version')
      ..addOption('server-commit')
      ..addOption('tags', abbr: 't', help: 'Separated by commas.')
      ..addOption('notes', help: "The server's launch command, say.");
  }

  final ProviderContainer _container;

  @override
  String get name => 'edit';

  @override
  String get description =>
      "Change runs' details: only those given, and \"\" clears one. Without "
      'any, shows them.\n\n'
      'Each <run> is a number from zml-lab ls (u1 for one not saved), a name '
      'or a part of one, or the path of a .jsonl.gz file, which is changed '
      'in place.';

  @override
  String get summary => "Change a run's name, hardware, notes…";

  @override
  String get invocation => 'zml-lab edit <run>… [options]';

  @override
  Future<int> run() async {
    final args = argResults!;
    if (args.rest.isEmpty) usageException('Which run?');
    final changes = editsOf(args);
    if (changes.containsKey('label')) {
      if (args.rest.length > 1) {
        usageException('--name is for one run, not ${args.rest.length}');
      }
      if (changes['label']!.isEmpty) usageException('A run needs a name');
    }

    final saved = await savedRuns(_container);
    // All of them before any changes: a new name may be another's part.
    final runs = [for (final what in args.rest) await _find(what, saved)];
    for (final (i, run) in runs.indexed) {
      if (changes.isEmpty) {
        if (i > 0) stdout.writeln();
        _print(run.meta);
      } else {
        final edited = editedMeta(run.meta, changes, sentModel: run.sentModel);
        await run.save(edited);
        stdout.writeln('Changed "${runMetaField(edited, 'label')}"');
      }
    }
    return 0;
  }

  Future<_Editable> _find(String what, List<SavedEntry> saved) async {
    final file = what.endsWith(runFileExtension) ? what : unsavedRun(what);
    if (file != null) {
      // Says so when it isn't a run.
      await readRunFile(file);
      return _Editable(
        meta: await readRunMeta(file) ?? const {},
        save: (meta) => rewriteRunMeta(file, meta),
      );
    }
    switch (findSaved(what, saved)) {
      case PerfEntry(:final report):
        final recording = runFileExists(report.id)
            ? runFilePath(report.id)
            : null;
        return _Editable(
          meta: recording == null
              ? report.details.toMeta()
              : withRunMetaFields(
                  await readRunMeta(recording) ?? const {},
                  perfShownMeta(report),
                ),
          sentModel: report.params.model,
          save: (meta) async {
            await _container
                .read(perfReportRepositoryProvider)
                .save(report.withDetails(RunDetails.fromMeta(meta)));
            if (recording != null) await rewriteRunMeta(recording, meta);
          },
        );
      case ChatEntry(:final benchmark):
        return _Editable(
          meta: benchmark.details.toMeta(),
          sentModel: benchmark.model ?? '',
          save: (meta) => _container
              .read(savedBenchmarkRepositoryProvider)
              .save(benchmark.withDetails(RunDetails.fromMeta(meta))),
        );
    }
  }

  void _print(Map<String, Object?> meta) {
    final style = TermStyle.of(stdout);
    for (final MapEntry(key: option, value: field) in editOptions.entries) {
      final value = runMetaField(meta, field);
      stdout.writeln(
        '${style.dim(option.padRight(16))}${value.isEmpty ? '–' : value}',
      );
    }
  }
}

/// A run whose details can be changed: its meta.json, and how to keep
/// another.
class _Editable {
  const _Editable({
    required this.meta,
    required this.save,
    this.sentModel = '',
  });

  final Map<String, Object?> meta;

  /// The model its requests named; empty when that isn't kept apart.
  final String sentModel;
  final Future<void> Function(Map<String, Object?> meta) save;
}

/// The details [args] give, by their path in meta.json.
Map<String, String> editsOf(ArgResults args) => {
  for (final MapEntry(key: option, value: field) in editOptions.entries)
    if (args.wasParsed(option)) field: args.option(option)!.trim(),
};

/// [meta] with [changes] in, under the app's rules: only what differs is
/// written, a cleared field drops its key, and a cleared model goes back to
/// [sentModel].
Map<String, Object?> editedMeta(
  Map<String, Object?> meta,
  Map<String, String> changes, {
  String sentModel = '',
}) {
  final fields = {
    ...changes,
    if (changes['model.name'] == '') 'model.name': sentModel,
  };
  return withRunMetaFields(meta, changedRunMetaFields(meta, fields));
}
