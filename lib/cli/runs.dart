import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/perf/domain/run_recorder.dart';
import '../features/perf/domain/run_report.dart';
import '../features/saved_benchmarks/domain/saved_entry.dart';
import '../models/run_meta.dart';
import '../repositories/perf_report_repository.dart';
import '../repositories/saved_benchmark_repository.dart';
import 'cli_error.dart';

/// Every saved run, newest first. A run's number is its place here, from 1:
/// what `ls` prints and the other commands take.
Future<List<SavedEntry>> savedRuns(ProviderContainer container) async => [
  for (final r
      in await container
          .read(perfReportRepositoryProvider)
          .watchReports()
          .first)
    PerfEntry(r),
  for (final b
      in await container
          .read(savedBenchmarkRepositoryProvider)
          .watchBenchmarks()
          .first)
    ChatEntry(b),
]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

/// The run [what] names: a run file's path, an unsaved run (`u1`), or one of
/// the saved [runs] (see [findSaved]).
Future<SavedEntry> findRun(String what, List<SavedEntry> runs) async {
  if (what.endsWith(runFileExtension)) return readRunFile(what);
  if (unsavedRun(what) case final file?) return readRunFile(file);
  return findSaved(what, runs);
}

/// The one of the saved [runs] that [what] names: by number, id, name, or a
/// part of the name only it has.
SavedEntry findSaved(String what, List<SavedEntry> runs) {
  for (final r in runs) {
    if (r.id == what) return r;
  }
  final named = [
    for (final r in runs)
      if (r.name == what) r,
  ];
  if (named.isNotEmpty) return _only(what, named, runs);
  if (int.tryParse(what) case final n?) {
    if (n >= 1 && n <= runs.length) return runs[n - 1];
    throw CliError(
      runs.isEmpty
          ? 'there are no saved runs'
          : 'there is no run $n: they go from 1 (the newest) to ${runs.length}',
    );
  }
  final part = what.toLowerCase();
  return _only(what, [
    for (final r in runs)
      if (r.name.toLowerCase().contains(part)) r,
  ], runs);
}

/// The file of the unsaved run [what] names (`u1`, the newest, `u2`…); null
/// when it isn't such a name.
String? unsavedRun(String what) {
  final n = RegExp(r'^u([1-9]\d*)$').firstMatch(what.toLowerCase())?[1];
  if (n == null) return null;
  final files = unsavedRunFiles();
  final i = int.parse(n) - 1;
  if (i < files.length) return files[i];
  throw CliError(
    files.isEmpty
        ? 'there are no unsaved runs'
        : 'there is no unsaved run $what: they go from u1 (the newest) to '
              'u${files.length}',
  );
}

/// The unsaved runs, newest first.
Future<List<SavedEntry>> unsavedRuns() =>
    Future.wait([for (final f in unsavedRunFiles()) readRunFile(f)]);

SavedEntry _only(String what, List<SavedEntry> found, List<SavedEntry> runs) {
  if (found.length == 1) return found.single;
  if (found.isEmpty) {
    throw CliError('no saved run is called "$what" (zml-lab ls lists them)');
  }
  const most = 10;
  throw CliError(
    [
      '${found.length} saved runs match "$what"; say which by its number:',
      for (final r in found.take(most)) '  ${runs.indexOf(r) + 1}  ${r.name}',
      if (found.length > most) '  …',
    ].join('\n'),
  );
}

/// [runs] with names that tell them apart: those sharing one get their
/// concurrency after it (the usual reason there are several), or failing
/// that their place among them.
List<SavedEntry> withDistinctNames(List<SavedEntry> runs) {
  final groups = <String, List<SavedEntry>>{};
  for (final r in runs) {
    (groups[r.name] ??= []).add(r);
  }
  return [
    for (final r in runs)
      switch (groups[r.name]!) {
        [_] => r,
        final same
            when {for (final s in same) s.concurrency}.length == same.length =>
          _renamed(r, '${r.name} · c=${r.concurrency}'),
        final same => _renamed(r, '${r.name} (${same.indexOf(r) + 1})'),
      },
  ];
}

SavedEntry _renamed(SavedEntry run, String name) => switch (run) {
  PerfEntry(:final report) => PerfEntry(report.copyWith(name: name)),
  ChatEntry(:final benchmark) => ChatEntry(benchmark.copyWith(name: name)),
};

/// [runFile]'s meta.json with [name] as the run's.
Future<Map<String, Object?>> namedMeta(String runFile, String name) async =>
    withRunMetaFields(await readRunMeta(runFile) ?? const {}, {'label': name});

/// The run recorded in the run file at [path].
Future<SavedEntry> readRunFile(String path) async {
  if (!File(path).existsSync()) throw CliError('$path: no such file');
  try {
    final meta = await readRunMeta(path);
    if (meta == null || meta['run_id'] is! String) {
      throw const FormatException('not a run file');
    }
    final name = path.split('/').last;
    return PerfEntry(
      reportFromRun(
        meta,
        await readRunRows(path),
        fallbackName: name.substring(0, name.length - runFileExtension.length),
        fallbackDate: File(path).lastModifiedSync(),
      ),
    );
  } on FormatException catch (e) {
    throw CliError('$path: ${e.message}');
  }
}
