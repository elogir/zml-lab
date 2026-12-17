import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/database/database.dart';
import 'package:zml_lab/core/database/database_provider.dart';
import 'package:zml_lab/core/providers/undo_queue.dart';
import 'package:zml_lab/features/perf/domain/run_recorder.dart';
import 'package:zml_lab/features/saved_benchmarks/application/saved_benchmarks_providers.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_entry.dart';
import 'package:zml_lab/models/machine.dart';
import 'package:zml_lab/repositories/machine_repository.dart';
import 'package:zml_lab/repositories/perf_report_repository.dart';

/// The unsaved runs as the Saved benchmarks tab has them: apart from the
/// saved ones, straight from their recordings.
void main() {
  late Directory tmp;
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('unsaved_runs_test');
    debugRunsDir = '${tmp.path}/runs';
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    // As the open tab does.
    container.listen(unsavedEntriesProvider, (_, _) {});
    container.listen(savedEntriesProvider, (_, _) {});
  });
  tearDown(() async {
    container.dispose();
    await db.close();
    debugRunsDir = null;
    tmp.deleteSync(recursive: true);
  });

  /// Leaves run [id] unsaved, as a run of the Perf tab or the command does.
  void leave(String id, {String? name, String host = '10.0.0.5'}) {
    final lines = [
      {
        'type': 'meta', 'schema_version': 1, 't0_unix_us': 1, //
        'run_id': id, 'label': name ?? id,
        'target': {'url': 'http://$host:8000/v1/'},
        'params': {'concurrency': 4},
      },
      {
        'type': 'request', 'id': 'c0-0', 'conversation': 'c0', 'turn': 0, //
        'sent_us': 0, 'end_us': 300, 'input_tokens': 1, 'output_tokens': 2,
        'error': null, 'chunk_us': [100, 200], 'answer_chars': [1, 1],
        'reasoning_chars': [0, 0],
      },
    ].map(jsonEncode).join('\n');
    File(unsavedRunPath(id))
      ..createSync(recursive: true)
      ..writeAsBytesSync(gzip.encode(utf8.encode('$lines\n')));
  }

  List<String> names() => [
    for (final e in container.read(unsavedEntriesProvider)) e.name,
  ];
  List<String> saved() => [
    for (final e in container.read(savedEntriesProvider)) e.name,
  ];
  PerfEntry entry(String name) =>
      container.read(unsavedEntriesProvider).firstWhere((e) => e.name == name)
          as PerfEntry;

  /// Waits for [what] to become [expected]: files are looked up every second.
  Future<void> becomes(
    List<String> Function() what,
    List<String> expected,
  ) async {
    for (var i = 0; i < 60; i++) {
      if (what().toString() == expected.toString()) break;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(what(), expected);
  }

  test('they show by themselves, the newest first, as they come', () async {
    expect(names(), isEmpty);
    leave('p-1', name: 'first');
    await becomes(names, ['first']);
    leave('p-2', name: 'second');
    await becomes(names, ['second', 'first']);
    expect(entry('first').unsaved, isTrue);
    expect(saved(), isEmpty);

    // Edited or saved from a shell.
    await rewriteRunMeta(unsavedRunPath('p-2'), {
      ...(await readRunMeta(unsavedRunPath('p-2')))!,
      'label': 'renamed',
    });
    await becomes(names, ['renamed', 'first']);
    await keepUnsavedRun('p-1');
    await becomes(names, ['renamed']);

    // One that can't be read doesn't hide the others.
    File(unsavedRunPath('p-3')).writeAsStringSync('not a run');
    leave('p-4', name: 'fourth');
    await becomes(names, ['fourth', 'renamed']);
  });

  test('they go by the machine they ran on', () async {
    await container
        .read(machineRepositoryProvider)
        .upsertMachine(
          const Machine(id: 'm1', name: 'orion', address: '10.0.0.5'),
        );
    leave('p-1');
    leave('p-2', host: '10.0.0.6');
    await becomes(
      () => [for (final e in container.read(unsavedEntriesProvider)) e.machine],
      ['10.0.0.6', 'orion'],
    );
    expect(entry('p-1').report.endpoint, 'orion:8000');
  });

  test('saved, one joins the saved runs with its recording', () async {
    leave('p-1');
    leave('p-2');
    await becomes(names, ['p-2', 'p-1']);
    final browser = container.read(savedBrowserProvider.notifier)
      ..setPlace(SavedPlace.unsaved)
      ..toggle('p-1');

    await browser.saveUnsaved(
      entry('p-1').report,
      name: 'kept',
      notes: 'llmd --fp8',
    );
    await becomes(names, ['p-2']);
    await becomes(saved, ['kept']);
    expect(container.read(savedBrowserProvider).selected, isEmpty);
    expect(runRecording('p-1'), runFilePath('p-1'));
    final report = (container.read(savedEntriesProvider).single as PerfEntry);
    expect(report.unsaved, isFalse);
    expect(report.report.notes, 'llmd --fp8');
  });

  test('deleted, one can be put back, and is never saved by it', () async {
    leave('p-1');
    await becomes(names, ['p-1']);
    final browser = container.read(savedBrowserProvider.notifier);
    final undo = container.read(undoQueueProvider.notifier);

    await browser.delete([entry('p-1')]);
    await becomes(names, []);
    await undo.undo(container.read(undoQueueProvider).single.id);
    await becomes(names, ['p-1']);
    expect(
      await container.read(perfReportRepositoryProvider).exists('p-1'),
      isFalse,
    );

    // The app quits while it could still be undone: gone at the next start.
    await browser.delete([entry('p-1')]);
    await purgeTrashedRuns();
    expect(Directory(unsavedRunsDir()).listSync(), isEmpty);
  });

  test('exported, one goes as its recording', () async {
    leave('p-1', name: 'a run');
    await becomes(names, ['a run']);
    final file = (await savedRunFiles([entry('a run')])).single;
    expect(file.name, 'a-run.jsonl.gz');
    expect(gzip.decode(file.bytes), isNotEmpty);
  });
}
