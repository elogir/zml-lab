// Exporting saved runs and importing them back (Saved benchmarks' Export /
// Import): a perf run goes as its recording under the name it's shown
// with, a chat benchmark and a perf report without a recording as JSON,
// several as one zip; all come back as they were, and only once.
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/database/database.dart';
import 'package:zml_lab/core/database/database_provider.dart';
import 'package:zml_lab/features/perf/domain/run_recorder.dart';
import 'package:zml_lab/features/perf/domain/run_report.dart';
import 'package:zml_lab/features/saved_benchmarks/application/saved_benchmarks_providers.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_entry.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_files.dart';
import 'package:zml_lab/models/benchmark.dart';
import 'package:zml_lab/models/perf_report.dart';
import 'package:zml_lab/models/run_meta.dart';
import 'package:zml_lab/models/saved_benchmark.dart';
import 'package:zml_lab/repositories/perf_report_repository.dart';
import 'package:zml_lab/repositories/saved_benchmark_repository.dart';

const _runId = 'p-1792836000000000';

const _meta = <String, Object?>{
  'schema_version': 1,
  'run_id': _runId,
  'label': 'Qwen3-8B · c=4',
  'started_at': '2026-10-24T12:00:00Z',
  'ended_at': '2026-10-24T12:00:31Z',
  'target': {'url': 'http://10.0.0.5:8000/v1/', 'machine': '4090-box'},
  'model': {'name': 'Qwen/Qwen3-8B'},
  'params': {'concurrency': 4, 'max_completion_tokens': 256},
};

final _chat = SavedBenchmark(
  id: 'b-1',
  name: 'llmd · batch 8',
  endpoint: 'orion:8001',
  machineName: 'orion',
  prompt: 'Write a haiku about GPUs.',
  model: 'Qwen/Qwen3-8B',
  modelAlias: 'qwen3 fp8',
  hardware: '1× RTX 4090',
  tags: const ['llmd', 'fp8'],
  notes: 'warm cache',
  maxTokens: 512,
  temperature: 0.6,
  ignoreEos: true,
  reasoningEffort: 'low',
  batchSize: 8,
  aggregateTokensPerSecond: 812.5,
  completed: 8,
  medianTtftMs: 41,
  elapsedMs: 5230,
  createdAt: DateTime.utc(2026, 11, 2, 9, 30),
  requests: const [
    BenchmarkRequest(
      index: 0,
      status: BenchmarkRequestStatus.done,
      text: 'Silicon rivers…',
      reasoning: 'A haiku is 5-7-5.',
      tokens: 120,
      tokensPerSecond: 101.5,
      ttftMs: 40,
      latencyMs: 1222,
      finishReason: 'stop',
    ),
    BenchmarkRequest(
      index: 1,
      status: BenchmarkRequestStatus.failed,
      error: 'connection reset',
    ),
  ],
  samples: const [
    BenchmarkSample(elapsedMs: 0, tps: 0, avgTps: 0, tokens: 0),
    BenchmarkSample(elapsedMs: 500, tps: 790, avgTps: 98.7, tokens: 395),
  ],
);

/// [b] compared whole: samples have no `==`, and the database gives the
/// date back in local time.
String _canonical(SavedBenchmark b) => jsonEncode(chatBenchmarkToJson(b));

void main() {
  late Directory tmp;
  late AppDatabase db;
  late ProviderContainer container;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('saved_export_test');
    debugRunsDir = '${tmp.path}/runs';
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });
  tearDown(() async {
    debugRunsDir = null;
    container.dispose();
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  PerfReportRepository reports() =>
      container.read(perfReportRepositoryProvider);
  SavedBenchmarkRepository chats() =>
      container.read(savedBenchmarkRepositoryProvider);
  SavedBrowser browser() => container.read(savedBrowserProvider.notifier);

  /// Records the fixture's events as run [_runId] and saves its report,
  /// renamed afterwards (as Edit details on the saved run does, minus the
  /// file).
  Future<PerfReport> recordPerfRun() async {
    final csv = File('test/fixtures/perf_events.csv').readAsStringSync();
    final spool = await RunSpool.create(_runId);
    spool.addEvents(csv);
    final file = (await spool.finish(_meta))!;
    final report =
        reportFromRun(
          _meta,
          await readRunRows(file),
          fallbackName: 'run',
          fallbackDate: DateTime.now(),
        ).withDetails(
          const RunDetails(label: 'llmd fp8 · c=4', model: 'qwen3 fp8'),
        );
    await reports().save(report);
    return report;
  }

  /// A perf report saved before runs were kept: no recording.
  PerfReport unrecorded(PerfReport like) => PerfReport.fromParts(
    id: 'p-old',
    name: 'old llmd run',
    machineName: like.machineName,
    endpoint: like.endpoint,
    createdAt: DateTime.utc(2025, 3, 1),
    totalRequests: like.totalRequests,
    tokensPerSecond: like.tokensPerSecond,
    requestsPerSecond: like.requestsPerSecond,
    m: jsonDecode(jsonEncode(like.toMap())) as Map<String, dynamic>,
  );

  Future<String> write(String name, List<int> bytes) async {
    final path = '${tmp.path}/$name';
    await File(path).writeAsBytes(bytes);
    return path;
  }

  test('a zip of every kind of run imports back as it was, once', () async {
    final perf = await recordPerfRun();
    final old = unrecorded(perf);
    await reports().save(old);
    await chats().save(_chat);
    final before = (
      reports: await reports().watchReports().first,
      chats: await chats().watchBenchmarks().first,
    );

    final files = await savedRunFiles([
      PerfEntry(perf),
      PerfEntry(old),
      ChatEntry(_chat),
    ]);
    expect(
      [for (final f in files) f.name],
      ['llmd-fp8-c-4.jsonl.gz', 'old-llmd-run.json', 'llmd-batch-8.json'],
    );
    // The recording carries the name and model it's shown with.
    final runMeta = jsonDecode(
      const LineSplitter().convert(utf8.decode(gzip.decode(files[0].bytes)))[0],
    );
    expect(runMetaField(runMeta, 'label'), 'llmd fp8 · c=4');
    expect(runMetaField(runMeta, 'model.name'), 'qwen3 fp8');
    expect(runMeta['run_id'], _runId);
    final zip = await write('saved.zip', zipSavedFiles(files));

    // Gone here (as on another machine), then imported back.
    await browser().delete([PerfEntry(perf), PerfEntry(old), ChatEntry(_chat)]);
    expect(await reports().watchReports().first, isEmpty);
    expect(runFileExists(_runId), isFalse);

    final result = await browser().importRuns([zip]);
    expect(result.failed, isEmpty);
    expect(result.imported, unorderedEquals([perf.name, old.name, _chat.name]));
    expect(runFileExists(_runId), isTrue);

    final chatsAfter = await chats().watchBenchmarks().first;
    expect(chatsAfter.map(_canonical), before.chats.map(_canonical));
    final reportsAfter = {
      for (final r in await reports().watchReports().first) r.id: r,
    };
    for (final r in before.reports) {
      final back = reportsAfter[r.id]!;
      expect(back.name, r.name);
      expect(back.displayModel, r.displayModel);
      expect(back.totalRequests, r.totalRequests);
      expect(back.tokensPerSecond, r.tokensPerSecond);
      expect(
        jsonEncode([for (final s in back.stats) s.toMap()]),
        jsonEncode([for (final s in r.stats) s.toMap()]),
      );
    }
    // The report without a recording comes back whole.
    expect(
      jsonEncode(reportsAfter['p-old']!.toMap()),
      jsonEncode(before.reports.firstWhere((r) => r.id == 'p-old').toMap()),
    );

    // Again: nothing new.
    final again = await browser().importRuns([zip]);
    expect(again.imported, isEmpty);
    expect(
      again.duplicates,
      unorderedEquals([perf.name, old.name, _chat.name]),
    );
  });

  test('one chat benchmark exports as its own .json', () async {
    final [file] = await savedRunFiles([ChatEntry(_chat)]);
    final path = await write(file.name, file.bytes);

    final result = await browser().importRuns([path]);
    expect(result.imported, [_chat.name]);
    final [back] = await chats().watchBenchmarks().first;
    expect(_canonical(back), _canonical(_chat));
    // Every field is in the file (none left to its default).
    final doc = jsonDecode(utf8.decode(file.bytes)) as Map<String, Object?>;
    expect(doc.keys, containsAll(['modelAlias', 'ignoreEos', 'samples']));
  });

  test('runs with the same name get distinct file names', () {
    final files = distinctNames([
      (name: 'run.json', bytes: const []),
      (name: 'Run.json', bytes: const []),
      (name: 'run.jsonl.gz', bytes: const []),
      (name: 'run.jsonl.gz', bytes: const []),
    ]);
    expect(
      [for (final f in files) f.name],
      ['run.json', 'Run-2.json', 'run.jsonl.gz', 'run-2.jsonl.gz'],
    );
  });

  test('what isn\'t a saved run is reported; the rest go in', () async {
    final archive = Archive()
      ..add(
        ArchiveFile.bytes(
          'runs/chat.json',
          utf8.encode(jsonEncode(chatBenchmarkToJson(_chat))),
        ),
      )
      ..add(ArchiveFile.bytes('runs/other.json', utf8.encode('{"a":1}')))
      ..add(ArchiveFile.bytes('runs/bad.jsonl.gz', utf8.encode('nope')))
      // Left out: not a run's file.
      ..add(ArchiveFile.bytes('README.md', utf8.encode('hi')))
      ..add(ArchiveFile.bytes('__MACOSX/runs/._chat.json', [0, 1]))
      ..add(ArchiveFile.bytes('runs/.DS_Store', [0]));
    final zip = await write('mixed.zip', ZipEncoder().encodeBytes(archive));
    final newer = await write(
      'newer.json',
      utf8.encode(
        jsonEncode({...chatBenchmarkToJson(_chat), 'id': 'b-2', 'version': 2}),
      ),
    );
    final notZip = await write('broken.zip', utf8.encode('not a zip'));
    final empty = await write(
      'empty.zip',
      ZipEncoder().encodeBytes(
        Archive()..add(ArchiveFile.bytes('notes.txt', [1])),
      ),
    );

    final result = await browser().importRuns([zip, newer, notZip, empty]);
    expect(result.imported, [_chat.name]);
    expect(
      [for (final (f, _) in result.failed) f],
      [
        'mixed.zip › other.json',
        'mixed.zip › bad.jsonl.gz',
        'newer.json',
        'broken.zip',
        'empty.zip',
      ],
    );
    expect(result.failed[0].$2, contains('not a saved run'));
    expect(result.failed[1].$2, contains('not a run file'));
    expect(result.failed[2].$2, contains('version 2'));
    expect(result.failed[3].$2, 'not a zip file');
    expect(result.failed[4].$2, contains('no saved runs'));
  });
}
