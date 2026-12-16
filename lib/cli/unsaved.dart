import 'dart:io';

import '../features/perf/domain/run_recorder.dart';
import '../models/run_meta.dart';

/// How many runs made without --save are kept for a later `zml-lab save`.
const unsavedKept = 20;

/// Where they are: beside the saved runs' recordings, which the app doesn't
/// look in.
String unsavedDir() => '${runsDir()}/.unsaved';

/// Sets [recording] (run [runId]'s) aside as [name], and drops the oldest
/// ones past [unsavedKept].
Future<void> keepUnsaved(
  String recording,
  String runId, {
  required String name,
}) async {
  await Directory(unsavedDir()).create(recursive: true);
  await exportRun(
    runFile: recording,
    meta: await namedMeta(recording, name),
    out: '${unsavedDir()}/$runId$runFileExtension',
  );
  for (final old in unsavedRunFiles().skip(unsavedKept)) {
    await File(old).delete();
  }
}

/// The unsaved runs' files, newest first: `u1` is the first.
List<String> unsavedRunFiles() {
  final dir = Directory(unsavedDir());
  if (!dir.existsSync()) return const [];
  // Named after their ids, which are when they ran.
  return [
    for (final f in dir.listSync())
      if (f is File && f.path.endsWith(runFileExtension)) f.path,
  ]..sort((a, b) => b.compareTo(a));
}

/// [runFile]'s meta.json with [name] as the run's.
Future<Map<String, Object?>> namedMeta(String runFile, String name) async =>
    withRunMetaFields(await readRunMeta(runFile) ?? const {}, {'label': name});
