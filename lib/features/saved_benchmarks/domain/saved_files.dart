import 'dart:convert';

import 'package:archive/archive.dart';

import '../../../models/benchmark.dart';
import '../../../models/perf_report.dart';
import '../../../models/saved_benchmark.dart';
import '../../../repositories/mappers.dart';
import '../../perf/domain/run_recorder_types.dart';

/// Saved runs as files, to take them to another ZML-Lab (Export / Import on
/// the Saved benchmarks tab).
///
/// A perf run goes as its recording (`.jsonl.gz`, the run format any reader
/// of it takes). What has no recording goes as a JSON document whose `type`
/// says what it is: a chat benchmark, or a perf report recorded before runs
/// were kept. Several runs go together as one `.zip` of those files.

/// The `type` of an exported chat benchmark.
const chatBenchmarkFileType = 'zml-lab.chat-benchmark';

/// The `type` of an exported perf report that has no recording.
const perfReportFileType = 'zml-lab.perf-report';

/// The version of both JSON documents; only it is read.
const savedFileVersion = 1;

/// One exported file: its name and its bytes.
typedef SavedFile = ({String name, List<int> bytes});

/// The name, model and notes as ZML-Lab shows them, which go over a perf run
/// file's (a fresh file still has its automatic label, and no notes).
Map<String, String> perfShownMeta(PerfReport r) => {
  'label': r.name,
  'model.name': r.displayModel,
  if (r.notes.isNotEmpty) 'notes': r.notes,
};

/// A file name for [label] ending in [extension]: word characters, dots
/// and dashes.
String savedFileName(String label, String extension) {
  final slug = label
      .replaceAll(RegExp(r'[^\w.\- ]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), '-');
  return '${slug.isEmpty ? 'run' : slug}$extension';
}

/// [files] with the names made distinct (whatever their case): a repeated
/// name gets `-2`, `-3`… before its extension.
List<SavedFile> distinctNames(Iterable<SavedFile> files) {
  final taken = <String>{};
  return [for (final f in files) (name: _free(f.name, taken), bytes: f.bytes)];
}

String _free(String name, Set<String> taken) {
  if (taken.add(name.toLowerCase())) return name;
  final ext = RegExp(r'(\.jsonl\.gz|\.[^.]+)$').firstMatch(name)?[0] ?? '';
  final stem = name.substring(0, name.length - ext.length);
  for (var n = 2; ; n++) {
    final candidate = '$stem-$n$ext';
    if (taken.add(candidate.toLowerCase())) return candidate;
  }
}

Map<String, Object?> chatBenchmarkToJson(SavedBenchmark b) => {
  'type': chatBenchmarkFileType,
  'version': savedFileVersion,
  'id': b.id,
  'name': b.name,
  'endpoint': b.endpoint,
  'machineName': ?b.machineName,
  'prompt': b.prompt,
  'model': ?b.model,
  'modelAlias': ?b.modelAlias,
  'hardware': ?b.hardware,
  'serverVersion': ?b.serverVersion,
  'serverCommit': ?b.serverCommit,
  if (b.tags.isNotEmpty) 'tags': b.tags,
  if (b.notes.isNotEmpty) 'notes': b.notes,
  'maxTokens': ?b.maxTokens,
  'temperature': ?b.temperature,
  if (b.ignoreEos) 'ignoreEos': true,
  if (b.reasoningEffort.isNotEmpty) 'reasoningEffort': b.reasoningEffort,
  'batchSize': b.batchSize,
  'aggregateTokensPerSecond': b.aggregateTokensPerSecond,
  'completed': b.completed,
  'medianTtftMs': b.medianTtftMs,
  'elapsedMs': b.elapsedMs,
  'createdAt': b.createdAt.toUtc().toIso8601String(),
  'requests': benchmarkRequestsToMaps(b.requests),
  'samples': [for (final s in b.samples) s.toMap()],
};

SavedBenchmark chatBenchmarkFromJson(Map<String, Object?> m) {
  String str(String key) => switch (m[key]) {
    final String s => s,
    _ => throw FormatException('its "$key" is missing'),
  };
  num number(String key) => switch (m[key]) {
    final num n => n,
    _ => throw FormatException('its "$key" is missing'),
  };
  String? optional(String key) => m[key] is String ? m[key]! as String : null;
  return SavedBenchmark(
    id: _id(m),
    name: str('name'),
    endpoint: str('endpoint'),
    machineName: optional('machineName'),
    prompt: str('prompt'),
    model: optional('model'),
    modelAlias: optional('modelAlias'),
    hardware: optional('hardware'),
    serverVersion: optional('serverVersion'),
    serverCommit: optional('serverCommit'),
    tags: [
      for (final t in (m['tags'] as List? ?? const []))
        if (t is String) t,
    ],
    notes: optional('notes') ?? '',
    maxTokens: (m['maxTokens'] as num?)?.toInt(),
    temperature: (m['temperature'] as num?)?.toDouble(),
    ignoreEos: m['ignoreEos'] == true,
    reasoningEffort: optional('reasoningEffort') ?? '',
    batchSize: number('batchSize').toInt(),
    aggregateTokensPerSecond: number('aggregateTokensPerSecond').toDouble(),
    completed: number('completed').toInt(),
    medianTtftMs: number('medianTtftMs').toInt(),
    elapsedMs: number('elapsedMs').toInt(),
    createdAt: _date(m),
    requests: benchmarkRequestsFromMaps(m['requests']),
    samples: [
      for (final s in (m['samples'] as List? ?? const []))
        if (s is Map<String, dynamic>) BenchmarkSample.fromMap(s),
    ],
  );
}

Map<String, Object?> perfReportToJson(PerfReport r) => {
  'type': perfReportFileType,
  'version': savedFileVersion,
  'id': r.id,
  'name': r.name,
  'machineName': r.machineName,
  'endpoint': r.endpoint,
  'createdAt': r.createdAt.toUtc().toIso8601String(),
  'totalRequests': r.totalRequests,
  'tokensPerSecond': r.tokensPerSecond,
  'requestsPerSecond': r.requestsPerSecond,
  'report': r.toMap(),
};

PerfReport perfReportFromJson(Map<String, Object?> m) {
  final report = m['report'];
  if (report is! Map<String, dynamic>) {
    throw const FormatException('its "report" is missing');
  }
  return PerfReport.fromParts(
    id: _id(m),
    name: m['name'] as String? ?? '',
    machineName: m['machineName'] as String? ?? '',
    endpoint: m['endpoint'] as String? ?? '',
    createdAt: _date(m),
    totalRequests: (m['totalRequests'] as num?)?.toInt() ?? 0,
    tokensPerSecond: (m['tokensPerSecond'] as num?)?.toDouble() ?? 0,
    requestsPerSecond: (m['requestsPerSecond'] as num?)?.toDouble() ?? 0,
    m: report,
  );
}

/// A saved run's JSON document, as [SavedBenchmark] or [PerfReport]; a
/// [FormatException] saying why if [bytes] isn't one.
Object savedRunFromJson(List<int> bytes) {
  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(bytes));
  } on FormatException {
    throw const FormatException('not JSON');
  }
  if (decoded is! Map<String, dynamic>) throw _notASavedRun;
  final type = decoded['type'];
  if (type != chatBenchmarkFileType && type != perfReportFileType) {
    throw _notASavedRun;
  }
  if (decoded['version'] != savedFileVersion) {
    throw FormatException(
      'version ${decoded['version']} of the format; this app reads '
      '$savedFileVersion',
    );
  }
  return type == chatBenchmarkFileType
      ? chatBenchmarkFromJson(decoded)
      : perfReportFromJson(decoded);
}

const _notASavedRun = FormatException('not a saved run exported from ZML-Lab');

/// The id, which names what the run is kept as.
String _id(Map<String, Object?> m) => switch (m['id']) {
  final String id when RegExp(r'^\w[\w.-]*$').hasMatch(id) => id,
  _ => throw const FormatException('it has no usable "id"'),
};

DateTime _date(Map<String, Object?> m) => switch (m['createdAt']) {
  final String s when DateTime.tryParse(s) != null => DateTime.parse(s),
  _ => throw const FormatException('its "createdAt" is missing'),
};

/// [files] as one zip. A recording, gzipped already, is stored as it is.
List<int> zipSavedFiles(Iterable<SavedFile> files) {
  final archive = Archive();
  for (final f in distinctNames(files)) {
    archive.add(
      f.name.endsWith('.gz')
          ? ArchiveFile.noCompress(f.name, f.bytes.length, f.bytes)
          : ArchiveFile.bytes(f.name, f.bytes),
    );
  }
  return ZipEncoder().encodeBytes(archive);
}

/// The saved runs' files in the zip [bytes]: its `.jsonl.gz` and `.json`
/// files, in any folder. What else a zip holds (macOS's `__MACOSX`, dot
/// files, a README) is left out. A [FormatException] if it isn't a zip.
List<SavedFile> unzipSavedFiles(List<int> bytes) {
  // The decoder takes anything without the `PK` signature as an empty zip.
  if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4b) {
    throw const FormatException('not a zip file');
  }
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw const FormatException('not a zip file');
  }
  return [
    for (final f in archive.files)
      if (f.isFile && _isSavedFile(f.name))
        (name: f.name.split('/').last, bytes: f.readBytes() ?? const []),
  ];
}

bool _isSavedFile(String path) {
  if (path.startsWith('__MACOSX/')) return false;
  final name = path.split('/').last.toLowerCase();
  return !name.startsWith('.') &&
      (name.endsWith(runFileExtension) || name.endsWith('.json'));
}
