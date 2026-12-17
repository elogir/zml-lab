import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/database/database.dart';
import 'package:zml_lab/core/database/database_provider.dart';
import 'package:zml_lab/core/providers/undo_queue.dart';
import 'package:zml_lab/core/util/format.dart';
import 'package:zml_lab/features/perf/domain/run_recorder.dart';
import 'package:zml_lab/features/saved_benchmarks/application/saved_benchmarks_providers.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_entry.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/compare_view.dart';
import 'package:zml_lab/models/run_meta.dart';
import 'package:zml_lab/repositories/perf_report_repository.dart';
import 'package:zml_lab/repositories/saved_benchmark_repository.dart';

import 'fixtures/saved_runs.dart';

void main() {
  final entries = <SavedEntry>[
    PerfEntry(
      perfReport(
        'qwen-c64',
        model: 'Qwen/Qwen3-8B',
        concurrency: 64,
        tps: 3000,
        ttftP50: 400,
        createdAt: DateTime(2026, 10, 3),
      ),
    ),
    PerfEntry(
      perfReport(
        'llama-local',
        hardware: 'M4 Max',
        model: '/Users/me/models/Llama-3.1-8B',
        tps: 500,
        ttftP50: 90,
        createdAt: DateTime(2026, 10, 2),
      ),
    ),
    // No TTFT row, no model, no hardware.
    PerfEntry(
      perfReport(
        'bare',
        hardware: null,
        tps: 800,
        createdAt: DateTime(2026, 10, 1),
      ),
    ),
    ChatEntry(
      chatBenchmark(
        'chat',
        model: 'Qwen/Qwen3-8B',
        createdAt: DateTime(2026, 10, 4),
      ),
    ),
  ];
  List<String> ids(SavedBrowse b) => [for (final e in b.apply(entries)) e.id];

  group('filters', () {
    test('none: everything, newest first', () {
      expect(ids(const SavedBrowse()), [
        'chat',
        'qwen-c64',
        'llama-local',
        'bare',
      ]);
    });

    test('kind, hardware and model narrow together', () {
      expect(ids(const SavedBrowse(kind: SavedKind.perf)), [
        'qwen-c64',
        'llama-local',
        'bare',
      ]);
      expect(ids(const SavedBrowse(hardware: 'M4 Max')), [
        'chat',
        'llama-local',
      ]);
      expect(ids(const SavedBrowse(model: 'Qwen/Qwen3-8B')), [
        'chat',
        'qwen-c64',
      ]);
      expect(
        ids(const SavedBrowse(kind: SavedKind.perf, model: 'Qwen/Qwen3-8B')),
        ['qwen-c64'],
      );
    });

    test('search matches every word, across fields', () {
      expect(ids(const SavedBrowse(query: 'llama local')), ['llama-local']);
      expect(ids(const SavedBrowse(query: 'qwen gb300')), ['qwen-c64']);
    });
  });

  group('sort', () {
    test('throughput: fastest first, then flipped', () {
      expect(ids(const SavedBrowse(sortKey: SavedSortKey.throughput)), [
        'qwen-c64',
        'bare',
        'llama-local',
        'chat',
      ]);
      expect(
        ids(
          const SavedBrowse(
            sortKey: SavedSortKey.throughput,
            descending: false,
          ),
        ),
        ['chat', 'llama-local', 'bare', 'qwen-c64'],
      );
    });

    test('a run without the value is last either way', () {
      const ttft = SavedBrowse(sortKey: SavedSortKey.ttft, descending: false);
      expect(ids(ttft).last, 'bare');
      expect(ids(ttft.copyWith(descending: true)).last, 'bare');
      const model = SavedBrowse(sortKey: SavedSortKey.model, descending: false);
      expect(ids(model).last, 'bare');
      expect(ids(model.copyWith(descending: true)).last, 'bare');
    });

    test('model sorts by the name shown (a path by its folder)', () {
      expect(
        ids(
          const SavedBrowse(
            kind: SavedKind.perf,
            sortKey: SavedSortKey.model,
            descending: false,
          ),
        ),
        ['llama-local', 'qwen-c64', 'bare'],
      );
    });
  });

  test('facets count each value, most common first, empties left out', () {
    expect(facet(entries, (e) => e.hardware ?? ''), [
      ('M4 Max', 2),
      ('1x GB300', 1),
    ]);
    expect(facet(entries, (e) => e.model), [
      ('Qwen/Qwen3-8B', 2),
      ('/Users/me/models/Llama-3.1-8B', 1),
    ]);
  });

  test('modelLabel shortens paths, keeps hub ids', () {
    expect(modelLabel('/Users/me/models/Llama-3.1-8B/'), 'Llama-3.1-8B');
    expect(modelLabel('~/models/Qwen3-8B'), 'Qwen3-8B');
    expect(modelLabel('Qwen/Qwen3-8B'), 'Qwen/Qwen3-8B');
  });

  test('formatWhen: relative for a week, then the day', () {
    // Clear of daylight-saving changes, which shift local day lengths.
    final now = DateTime(2026, 6, 25, 12);
    expect(formatWhen(DateTime(2026, 6, 25, 9), now: now), '3h ago');
    expect(formatWhen(DateTime(2026, 6, 19, 13), now: now), '5d ago');
    expect(formatWhen(DateTime(2026, 6, 12), now: now), 'Jun 12');
    expect(formatWhen(DateTime(2025, 3, 4), now: now), 'Mar 4, 2025');
  });

  test('the copied comparison is a Markdown table of changes against the '
      'baseline', () {
    final runs = [entries[0], entries[1]];
    final lines = compareMarkdown(runs, 0).split('\n');
    // A header of the runs' names, a separator, then a row per line; every
    // row as wide as the others.
    expect(lines[0], matches(r'^\|\s+\| qwen-c64\s+\| llama-local\s+\|$'));
    expect(lines[1], matches(r'^\| -{3,} \| -{3,} \| -{3,} \|$'));
    expect({for (final l in lines) l.length}, hasLength(1));
    expect(lines.every((l) => '|'.allMatches(l).length == 4), isTrue);

    final throughput = lines.firstWhere((l) => l.startsWith('| Throughput'));
    expect(throughput, contains('| 3000.0 tok/s '));
    expect(throughput, contains('| 500.0 tok/s (−83.3%) '));
    final ttft = lines.firstWhere((l) => l.startsWith('| TTFT p50'));
    expect(ttft, contains('| 400 ms '));
    expect(ttft, contains('| 90 ms (−77.5%) '));
    // Against the other baseline, the first run carries the change.
    expect(
      compareMarkdown(
        runs,
        1,
      ).split('\n').firstWhere((l) => l.startsWith('| Throughput')),
      contains('3000.0 tok/s (+500.0%)'),
    );
  });

  test('a copied cell stays one cell: no line break, no bare pipe', () {
    final chat = ChatEntry(
      chatBenchmark('a|b').copyWith(prompt: 'first line\n  second | third'),
    );
    final lines = compareMarkdown([chat, chat], 0).split('\n');
    expect(lines[0], contains(r'a\|b'));
    final prompt = lines.firstWhere((l) => l.startsWith('| Prompt'));
    expect(prompt, contains(r'first line second \| third'));
    // The separator's two cells plus the label's: three unescaped pipes
    // close each row's cells, one opens it.
    expect(RegExp(r'(?<!\\)\|').allMatches(prompt), hasLength(4));
  });

  test('shift-click picks the runs between, in the order shown', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final browser = container.read(savedBrowserProvider.notifier);
    Set<String> picked() => container.read(savedBrowserProvider).selected;
    // As the tab lays them out: perf reports above the chat benchmark.
    final order = [for (final e in const SavedBrowse().layout(entries)) e.id];
    expect(order, ['qwen-c64', 'llama-local', 'bare', 'chat']);

    // Without an anchor yet, Shift just flips the run.
    browser.pick('llama-local', order: order, extend: true);
    expect(picked(), {'llama-local'});
    browser.pick('chat', order: order, extend: true);
    expect(picked(), {'llama-local', 'bare', 'chat'});
    // The range starts from the run last clicked without Shift, either way.
    browser.pick('qwen-c64', order: order, extend: true);
    expect(picked(), {'qwen-c64', 'llama-local', 'bare', 'chat'});
    // Shift on a picked run unpicks the range.
    browser.pick('bare', order: order, extend: true);
    expect(picked(), {'qwen-c64', 'chat'});
    // A plain click moves the anchor.
    browser.pick('chat', order: order);
    browser.pick('llama-local', order: order, extend: true);
    expect(picked(), {'qwen-c64', 'llama-local', 'bare', 'chat'});
    browser.clearSelection();
    browser.pick('bare', order: order, extend: true);
    expect(picked(), {'bare'});
  });

  test('selection: toggle, all of a group, and delete', () async {
    final runs = await Directory.systemTemp.createTemp('saved_browse_test');
    debugRunsDir = runs.path;
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      debugRunsDir = null;
      container.dispose();
      await db.close();
      await runs.delete(recursive: true);
    });
    final reports = container.read(perfReportRepositoryProvider);
    final chats = container.read(savedBenchmarkRepositoryProvider);
    await reports.save(perfReport('p1'));
    await reports.save(perfReport('p2'));
    await chats.save(chatBenchmark('c1'));
    final recording = File(runFilePath('p1'))..createSync(recursive: true);

    final browser = container.read(savedBrowserProvider.notifier);
    browser.toggleAll(['p1', 'p2']);
    browser.toggle('c1');
    expect(container.read(savedBrowserProvider).selected, {'p1', 'p2', 'c1'});
    browser.toggleAll(['p1', 'p2']);
    expect(container.read(savedBrowserProvider).selected, {'c1'});

    browser.toggle('p1');
    await browser.delete([
      PerfEntry(perfReport('p1')),
      ChatEntry(chatBenchmark('c1')),
    ]);
    expect(container.read(savedBrowserProvider).selected, isEmpty);
    expect([for (final r in await reports.watchReports().first) r.id], ['p2']);
    expect(await chats.watchBenchmarks().first, isEmpty);
    expect(recording.existsSync(), isFalse);

    // Undone, both runs are back, the recording in its place.
    final undo = container.read(undoQueueProvider.notifier);
    final offered = container.read(undoQueueProvider).single;
    expect(offered.label, 'Deleted 2 runs');
    await undo.undo(offered.id);
    expect(
      {for (final r in await reports.watchReports().first) r.id},
      {'p1', 'p2'},
    );
    expect([for (final b in await chats.watchBenchmarks().first) b.id], ['c1']);
    expect(recording.existsSync(), isTrue);

    // Deleted again and the offer over: the recording set aside goes too.
    await browser.delete([PerfEntry(perfReport('p1'))]);
    final aside = File('${recording.path}.deleted');
    expect(aside.existsSync(), isTrue);
    expect(container.read(undoQueueProvider).single.label, 'Deleted p1');
    undo.dismiss(container.read(undoQueueProvider).single.id);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(aside.existsSync(), isFalse);
    expect(recording.existsSync(), isFalse);
  });

  test(
    'recordings set aside before a quit are removed at the next start',
    () async {
      final runs = await Directory.systemTemp.createTemp('saved_browse_test');
      debugRunsDir = runs.path;
      addTearDown(() async {
        debugRunsDir = null;
        await runs.delete(recursive: true);
      });
      final kept = File(runFilePath('kept'))..createSync(recursive: true);
      File(runFilePath('gone')).createSync();
      final aside = await trashRun('gone');
      expect(File(aside!).existsSync(), isTrue);

      await purgeTrashedRuns();
      expect(File(aside).existsSync(), isFalse);
      expect(kept.existsSync(), isTrue);
    },
  );

  test('edited details show and filter; what was measured stays', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final reports = DriftPerfReportRepository(db);
    const sent = '/Users/me/models/Llama-3.1-8B';
    final original = perfReport('p1', hardware: null, model: sent, tps: 1234);
    const details = RunDetails(
      label: 'llama c16',
      model: 'Llama 3.1 8B',
      hardware: '4× GB300',
      serverVersion: '0.11.0',
      serverCommit: '1a2b3c',
      tags: ['fp8'],
      notes: 'flash-attn on',
    );
    await reports.save(original.withDetails(details));

    final back = (await reports.watchReports().first).single;
    expect(back.params.model, sent);
    expect(back.tokensPerSecond, 1234);
    expect(back.details.toMeta(), details.toMeta());
    final entry = PerfEntry(back);
    expect(
      [entry.name, entry.hardware, entry.model],
      ['llama c16', '4× GB300', 'Llama 3.1 8B'],
    );
    // Search still finds what was sent, and every detail.
    for (final q in [
      'Llama-3.1-8B',
      'gpu-box',
      '4× GB300',
      '1a2b3c',
      'fp8',
      'flash',
    ]) {
      expect(entry.matches(q), isTrue, reason: q);
    }
    // Compared, it ran on what was typed; unknown when nothing was.
    String compared(SavedEntry e) =>
        compareFacts([e]).firstWhere((f) => f.label == 'Hardware').text(e);
    expect(compared(entry), '4× GB300');
    expect(compared(PerfEntry(original)), 'unknown');
    // Back to the sent model: no alias.
    final reverted = back.withDetails(
      RunDetails(label: back.name, model: sent),
    );
    expect(reverted.modelAlias, isNull);
    expect(PerfEntry(reverted).model, sent);
  });
}
