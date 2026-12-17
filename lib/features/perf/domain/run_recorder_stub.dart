import 'csv_events.dart';
import 'run_recorder_types.dart';
import 'run_trace.dart';

export 'run_recorder_types.dart';

// Web stub: perf runs are recorded by the desktop app only.

String runsDir() => '';

String? debugRunsDir;

String runFilePath(String runId) => '';

bool runFileExists(String runId) => false;

Future<void> deleteRun(String runId) async {}

String unsavedRunsDir() => '';

String unsavedRunPath(String runId) => '';

List<String> unsavedRunFiles() => const [];

List<UnsavedRunFile> listUnsavedRuns() => const [];

Future<void> dropOldUnsavedRuns() async {}

Future<void> deleteUnsavedRun(String runId) async {}

Future<String?> keepUnsavedRun(String runId) async => null;

String? runRecording(String runId) => null;

Future<String?> trashRun(String runId) async => null;

Future<void> restoreTrashedRun(String trashed) async {}

Future<void> purgeTrashedRun(String trashed) async {}

Future<void> purgeTrashedRuns() async {}

Future<List<ChipReading>> fetchChips(
  String url, {
  Duration timeout = const Duration(milliseconds: 800),
}) async => const [];

class RunSpool {
  RunSpool._();

  static Future<RunSpool> create(String runId) async =>
      throw UnsupportedError('runs are recorded by the desktop app');

  String get runId => '';

  void addEvents(String csvChunk) {}

  void addChipSample(int tsNs, List<ChipReading> devices) {}

  Future<String?> finish(Map<String, Object?> meta, {String? out}) async =>
      null;

  Future<void> discard() async {}
}

List<String> runFileLines(
  Map<String, Object?> meta,
  List<PerfEvent> events,
  List<(int tsNs, ChipReading reading)> chips,
) => throw UnsupportedError('runs are recorded by the desktop app');

Future<void> exportRun({
  required String runFile,
  required Map<String, Object?> meta,
  required String out,
}) async => throw UnsupportedError('runs are exported by the desktop app');

Future<List<int>> runFileWithMeta(
  String runFile,
  Map<String, Object?> meta,
) async => throw UnsupportedError('runs are exported by the desktop app');

Future<T> withStagedRunFile<T>(
  List<int> bytes,
  Future<T> Function(String file) use,
) async => throw UnsupportedError('runs are imported by the desktop app');

Future<void> rewriteRunMeta(String runFile, Map<String, Object?> meta) async =>
    throw UnsupportedError('run files are edited by the desktop app');

Future<Map<String, Object?>?> readRunMeta(String runFile) async => null;

Future<RunRows> readRunRows(String runFile) async =>
    throw UnsupportedError('run files are read by the desktop app');

Future<RunTrace> readRunTrace(String runFile) async =>
    throw UnsupportedError('run files are read by the desktop app');

Future<void> keepRunFile(String file, String runId) async =>
    throw UnsupportedError('runs are imported by the desktop app');
