import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:file_selector/file_selector.dart' show XFile;
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/logging/app_log.dart';
import '../../../core/providers/undo_queue.dart';
import '../../../models/machine.dart';
import '../../../models/perf_report.dart';
import '../../../models/run_meta.dart';
import '../../../models/saved_benchmark.dart';
import '../../../models/settings.dart' show SavedView;
import '../../../repositories/perf_report_repository.dart';
import '../../../repositories/saved_benchmark_repository.dart';
import '../../machines/application/machines_providers.dart';
import '../../perf/domain/run_recorder.dart';
import '../../perf/domain/run_report.dart';
import '../../settings/application/settings_controller.dart';
import '../domain/saved_entry.dart';
import '../domain/saved_files.dart';

part 'saved_benchmarks_providers.g.dart';

@riverpod
Stream<List<SavedBenchmark>> savedBenchmarksStream(Ref ref) =>
    ref.watch(savedBenchmarkRepositoryProvider).watchBenchmarks();

@riverpod
Stream<List<PerfReport>> perfReportsStream(Ref ref) =>
    ref.watch(perfReportRepositoryProvider).watchReports();

/// What importing run files did ([SavedBrowser.importRuns]).
class RunImport {
  /// The runs saved, by name.
  final imported = <String>[];

  /// The runs already saved, skipped: their names.
  final duplicates = <String>[];

  /// The files that couldn't be imported, and why.
  final failed = <(String file, String reason)>[];
}

/// [entries] as the files Export writes ([SavedFile]), names made
/// distinct: a perf run as its recording, under the name and model it's
/// shown with; what has no recording as JSON.
Future<List<SavedFile>> savedRunFiles(Iterable<SavedEntry> entries) async =>
    distinctNames([for (final e in entries) await _savedRunFile(e)]);

Future<SavedFile> _savedRunFile(SavedEntry entry) async {
  SavedFile json(String name, Map<String, Object?> doc) =>
      (name: savedFileName(name, '.json'), bytes: utf8.encode(jsonEncode(doc)));
  switch (entry) {
    case ChatEntry(:final benchmark):
      return json(benchmark.name, chatBenchmarkToJson(benchmark));
    case PerfEntry(:final report):
      final file = runRecording(report.id);
      if (file == null) return json(report.name, perfReportToJson(report));
      final meta = withRunMetaFields(
        await readRunMeta(file) ?? {},
        perfShownMeta(report),
      );
      return (
        name: savedFileName(report.name, runFileExtension),
        bytes: await runFileWithMeta(file, meta),
      );
  }
}

/// Every saved run, perf reports first, each kind newest first.
@riverpod
List<SavedEntry> savedEntries(Ref ref) => [
  for (final r in ref.watch(perfReportsStreamProvider).value ?? const [])
    PerfEntry(r),
  for (final b in ref.watch(savedBenchmarksStreamProvider).value ?? const [])
    ChatEntry(b),
];

/// The unsaved runs' recordings, newest first, looked up every second: the
/// Perf tab adds to them, and so does `zml-lab perf`.
@riverpod
class UnsavedFiles extends _$UnsavedFiles {
  @override
  List<UnsavedRunFile> build() {
    final timer = Timer.periodic(const Duration(seconds: 1), (_) => refresh());
    ref.onDispose(timer.cancel);
    return listUnsavedRuns();
  }

  void refresh() {
    final now = listUnsavedRuns();
    if (!const ListEquality<UnsavedRunFile>().equals(now, state)) state = now;
  }
}

/// The report of the unsaved run recorded in [file]. Kept, as it's worked out
/// from everything the run streamed; a file written again is another [file].
/// Null if it can't be read.
@Riverpod(keepAlive: true)
Future<PerfReport?> unsavedReport(Ref ref, UnsavedRunFile file) async {
  try {
    return await compute(_reportOf, file);
  } catch (e) {
    AppLog.write('unsaved run ${file.path}: $e');
    return null;
  }
}

Future<PerfReport?> _reportOf(UnsavedRunFile file) async {
  final meta = await readRunMeta(file.path);
  if (meta == null) return null;
  return reportFromRun(
    meta,
    await readRunRows(file.path),
    fallbackName: 'run',
    fallbackDate: file.modified,
  );
}

/// The perf runs that weren't saved, newest first, as they're read.
@riverpod
List<SavedEntry> unsavedEntries(Ref ref) {
  final machines = ref.watch(machinesStreamProvider).value ?? const [];
  return [
    for (final file in ref.watch(unsavedFilesProvider))
      if (ref.watch(unsavedReportProvider(file)).value case final report?)
        PerfEntry(_onMachine(report, machines), unsaved: true),
  ];
}

/// [report], listed under the one of [machines] it ran on as the Perf tab
/// does: its recording only has the address.
PerfReport _onMachine(PerfReport report, List<Machine> machines) {
  final machine = machines.firstWhereOrNull((m) => m.isAt(report.machineName));
  return machine == null ? report : report.onMachine(machine.name);
}

/// What the Saved benchmarks tab shows, before its filters.
@riverpod
List<SavedEntry> browsedEntries(Ref ref) =>
    switch (ref.watch(savedBrowserProvider.select((b) => b.place))) {
      SavedPlace.saved => ref.watch(savedEntriesProvider),
      SavedPlace.unsaved => ref.watch(unsavedEntriesProvider),
    };

/// The Saved benchmarks tab's filters, sort, view and selection — kept
/// while you're on other tabs, and the view across launches.
@Riverpod(keepAlive: true)
class SavedBrowser extends _$SavedBrowser {
  @override
  SavedBrowse build() {
    ref.listen(
      settingsControllerProvider.select((s) => s.savedView),
      (_, view) => state = state.copyWith(view: view),
    );
    return SavedBrowse(view: ref.read(settingsControllerProvider).savedView);
  }

  /// Shows the saved runs or the unsaved ones, unfiltered: the two have
  /// little in common to filter by, or to pick together.
  void setPlace(SavedPlace place) {
    if (place == state.place) return;
    _anchor = null;
    state = SavedBrowse(
      place: place,
      sortKey: state.sortKey,
      descending: state.descending,
      view: state.view,
    );
  }

  void setQuery(String query) => state = state.copyWith(query: query);

  void setKind(SavedKind? kind) => state = state.copyWith(kind: kind);

  void setMachine(String? machine) => state = state.copyWith(machine: machine);

  void setModel(String? model) => state = state.copyWith(model: model);

  /// Back to every kind, machine and model (the search box has its own ×).
  void clearFilters() =>
      state = state.copyWith(kind: null, machine: null, model: null);

  void sort(SavedSortKey key, {required bool descending}) =>
      state = state.copyWith(sortKey: key, descending: descending);

  /// A column header's click: the same column flips direction, another
  /// starts in its own (see [SavedSortKey.descendingFirst]).
  void sortBy(SavedSortKey key) => sort(
    key,
    descending: key == state.sortKey ? !state.descending : key.descendingFirst,
  );

  void setView(SavedView view) =>
      ref.read(settingsControllerProvider.notifier).setSavedView(view);

  /// Where a Shift-click's range starts: the run last picked or unpicked
  /// without Shift.
  String? _anchor;

  /// A run's checkbox. Without [extend] it flips that run. With it (Shift
  /// held) every run of [order] from the last one clicked without Shift to
  /// [id] takes the state [id] is flipped to: all picked, or all unpicked.
  /// [order] is the runs as the tab shows them.
  void pick(String id, {required List<String> order, bool extend = false}) {
    final from = _anchor == null ? -1 : order.indexOf(_anchor!);
    final to = order.indexOf(id);
    if (!extend || from < 0 || to < 0 || from == to) {
      _anchor = id;
      toggle(id);
      return;
    }
    final range = order.sublist(math.min(from, to), math.max(from, to) + 1);
    state = state.copyWith(
      selected: state.selected.contains(id)
          ? state.selected.difference(range.toSet())
          : {...state.selected, ...range},
    );
  }

  void toggle(String id) => state = state.copyWith(
    selected: state.selected.contains(id)
        ? ({...state.selected}..remove(id))
        : {...state.selected, id},
  );

  /// Selects all of [ids], or — when they're all selected already — none
  /// of them.
  void toggleAll(Iterable<String> ids) {
    final all = ids.every(state.selected.contains);
    state = state.copyWith(
      selected: all
          ? state.selected.difference(ids.toSet())
          : {...state.selected, ...ids},
    );
  }

  void clearSelection() {
    _anchor = null;
    state = state.copyWith(selected: const {});
  }

  /// Saves the runs in [files]: perf run files (`.jsonl.gz`, each kept as
  /// its report's recording), saved runs exported as JSON (`.json`, see
  /// [savedRunFromJson]) and zips of those (`.zip`, from Export). A run
  /// already saved (the same id) is skipped; a file that can't be read is
  /// reported, and the rest go in.
  Future<RunImport> importRuns(Iterable<String> files) async {
    final result = RunImport();
    for (final file in files) {
      final name = file.split(RegExp(r'[/\\]')).last;
      await _attempt(result, name, () async {
        final lower = name.toLowerCase();
        if (lower.endsWith('.zip')) {
          final inside = unzipSavedFiles(await XFile(file).readAsBytes());
          if (inside.isEmpty) {
            throw const FormatException('no saved runs in this zip');
          }
          for (final f in inside) {
            await _attempt(
              result,
              '$name › ${f.name}',
              () => f.name.toLowerCase().endsWith('.json')
                  ? _importJson(f.bytes, result)
                  : withStagedRunFile(
                      f.bytes,
                      (staged) => _importRunFile(staged, f.name, result),
                    ),
            );
          }
        } else if (lower.endsWith('.json')) {
          await _importJson(await XFile(file).readAsBytes(), result);
        } else {
          await _importRunFile(file, name, result);
        }
      });
    }
    return result;
  }

  /// Runs [import], noting what failed under [name].
  Future<void> _attempt(
    RunImport result,
    String name,
    Future<void> Function() import,
  ) async {
    try {
      await import();
    } catch (e) {
      result.failed.add((
        name,
        e is FormatException
            ? e.message
            : '$e'.replaceFirst(RegExp(r'^\w*(Exception|Error): '), ''),
      ));
    }
  }

  /// Saves the perf run [file] (named [name]), kept as its recording.
  Future<void> _importRunFile(
    String file,
    String name,
    RunImport result,
  ) async {
    final repo = ref.read(perfReportRepositoryProvider);
    final stem = name.replaceFirst(RegExp(r'(\.jsonl)?(\.gz)?$'), '');
    final meta = await readRunMeta(file);
    if (meta == null) {
      throw const FormatException('no meta line: not a run file');
    }
    final id = meta['run_id'];
    // It names the file the run is kept in.
    if (id is! String || !RegExp(r'^\w[\w.-]*$').hasMatch(id)) {
      throw const FormatException('its meta.json has no usable run_id');
    }
    if (await repo.exists(id)) {
      final label = runMetaField(meta, 'label');
      result.duplicates.add(label.isEmpty ? stem : label);
      return;
    }
    final rows = await readRunRows(file);
    if (rows.events.isEmpty) throw const FormatException('no events');
    final report = reportFromRun(
      meta,
      rows,
      fallbackName: stem,
      fallbackDate: DateTime.now(),
    );
    await keepRunFile(file, id);
    await repo.save(report);
    result.imported.add(report.name);
  }

  /// Saves the run exported as JSON in [bytes].
  Future<void> _importJson(List<int> bytes, RunImport result) async {
    switch (savedRunFromJson(bytes)) {
      case final SavedBenchmark b:
        final repo = ref.read(savedBenchmarkRepositoryProvider);
        if (await repo.exists(b.id)) {
          result.duplicates.add(b.name);
        } else {
          await repo.save(b);
          result.imported.add(b.name);
        }
      case final PerfReport r:
        final repo = ref.read(perfReportRepositoryProvider);
        if (await repo.exists(r.id)) {
          result.duplicates.add(r.name);
        } else {
          await repo.save(r);
          result.imported.add(r.name);
        }
    }
  }

  /// Saves the unsaved run [report] as [name], with [notes].
  Future<void> saveUnsaved(
    PerfReport report, {
    required String name,
    required String notes,
  }) async {
    await ref
        .read(perfReportRepositoryProvider)
        .save(report.copyWith(name: name, notes: notes));
    await keepUnsavedRun(report.id);
    state = state.copyWith(selected: {...state.selected}..remove(report.id));
    _lookAtUnsaved();
  }

  /// Has the unsaved runs shown follow at once what was just done to them.
  void _lookAtUnsaved() => ref.read(unsavedFilesProvider.notifier).refresh();

  /// Deletes [entries] (a perf report's recording with it) and drops them
  /// from the selection. For a few seconds the undo toast can put them all
  /// back: until then a recording is only set aside.
  Future<void> delete(Iterable<SavedEntry> entries) async {
    final list = entries.toList();
    if (list.isEmpty) return;
    final reports = ref.read(perfReportRepositoryProvider);
    final benchmarks = ref.read(savedBenchmarkRepositoryProvider);
    final undo = ref.read(undoQueueProvider.notifier);
    state = state.copyWith(
      selected: state.selected.difference({for (final e in list) e.id}),
    );
    // Run id → where its recording was set aside.
    final trashed = <String, String>{};
    for (final e in list) {
      switch (e) {
        case PerfEntry(:final report, :final unsaved):
          if (!unsaved) await reports.delete(report.id);
          final path = await trashRun(report.id);
          if (path != null) trashed[report.id] = path;
        case ChatEntry(:final benchmark):
          await benchmarks.delete(benchmark.id);
      }
    }
    _lookAtUnsaved();
    undo.offer(
      list.length == 1
          ? 'Deleted ${list.single.name}'
          : 'Deleted ${list.length} runs',
      restore: () async {
        for (final e in list) {
          switch (e) {
            case PerfEntry(:final report, :final unsaved):
              if (trashed[report.id] case final path?) {
                await restoreTrashedRun(path);
              }
              if (!unsaved) await reports.save(report);
            case ChatEntry(:final benchmark):
              await benchmarks.save(benchmark);
          }
        }
        _lookAtUnsaved();
      },
      finish: trashed.isEmpty
          ? null
          : () async {
              for (final path in trashed.values) {
                await purgeTrashedRun(path);
              }
            },
    );
  }
}
