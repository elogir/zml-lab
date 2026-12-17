// The zml-lab command: which runs it lists and finds, what it runs against,
// and what its options mean.
import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/cli/cli_error.dart';
import 'package:zml_lab/cli/commands/compare.dart';
import 'package:zml_lab/cli/commands/edit.dart';
import 'package:zml_lab/cli/commands/export.dart';
import 'package:zml_lab/cli/commands/ls.dart';
import 'package:zml_lab/cli/commands/perf.dart';
import 'package:zml_lab/cli/output.dart';
import 'package:zml_lab/cli/runs.dart';
import 'package:zml_lab/cli/target.dart';
import 'package:zml_lab/cli/term/style.dart';
import 'package:zml_lab/features/perf/application/perf_controller.dart';
import 'package:zml_lab/features/perf/domain/run_recorder.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_entry.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_files.dart';
import 'package:zml_lab/models/machine.dart';
import 'package:zml_lab/models/perf_report.dart';
import 'package:zml_lab/models/run_meta.dart';

import 'fixtures/saved_runs.dart';

Matcher _error(String part) => throwsA(
  isA<CliError>().having((e) => e.message, 'message', contains(part)),
);

void main() {
  // Newest first, as savedRuns gives them.
  final runs = <SavedEntry>[
    ChatEntry(
      chatBenchmark(
        'chat run',
        model: 'Qwen/Qwen3-8B',
        createdAt: DateTime(2026, 10, 4),
      ),
    ),
    PerfEntry(
      perfReport(
        'gb300 qwen c64',
        model: 'Qwen/Qwen3-8B',
        concurrency: 64,
        tps: 3000,
        ttftP50: 400,
        createdAt: DateTime(2026, 10, 3),
      ),
    ),
    PerfEntry(
      perfReport(
        'local llama',
        hardware: 'M4 Max',
        model: '/Users/me/models/Llama-3.1-8B',
        tps: 500,
        createdAt: DateTime(2026, 10, 2),
      ),
    ),
  ];

  group('ls', () {
    List<int> numbers(List<(int, SavedEntry)> listed) => [
      for (final (n, _) in listed) n,
    ];

    test('filters and sorting leave a run its number', () {
      expect(numbers(listedRuns(runs)), [1, 2, 3]);
      expect(numbers(listedRuns(runs, hardware: 'gb')), [2]);
      expect(numbers(listedRuns(runs, model: 'QWEN')), [1, 2]);
      expect(numbers(listedRuns(runs, limit: 2)), [1, 2]);
      expect(
        numbers(
          listedRuns(
            runs,
            browse: const SavedBrowse(
              kind: SavedKind.perf,
              sortKey: SavedSortKey.throughput,
              descending: false,
            ),
          ),
        ),
        [3, 2],
      );
    });

    test('the table', () {
      expect(runsTable(listedRuns(runs), now: DateTime(2026, 12)), [
        '#  name            kind  hardware  model           c   tok/s    ttft'
            '  time  when',
        '1  chat run        chat  M4 Max    Qwen/Qwen3-8B   4   200.0  100 ms'
            '   2 s  Oct 4',
        '2  gb300 qwen c64  perf  1x GB300  Qwen/Qwen3-8B  64  3000.0  400 ms'
            '  30 s  Oct 3',
        '3  local llama     perf  M4 Max    Llama-3.1-8B   16   500.0       –'
            '  30 s  Oct 2',
      ]);
    });
  });

  group('a run is found', () {
    test('by number, id, name or a part of it', () async {
      expect(await findRun('1', runs), runs[0]);
      expect(await findRun('local llama', runs), runs[2]);
      expect(await findRun('GB300', runs), runs[1]);
    });

    test('or it says why not', () {
      expect(findRun('4', runs), _error('from 1 (the newest) to 3'));
      expect(findRun('1', const []), _error('no saved runs'));
      expect(findRun('nope', runs), _error('"nope"'));
      expect(findRun('a', runs), _error('  1  chat run\n  3  local llama'));
      expect(findRun('/nope/a.jsonl.gz', runs), _error('no such file'));
    });
  });

  group('runs not saved', () {
    late Directory tmp;
    setUp(() {
      tmp = Directory.systemTemp.createTempSync('cli-unsaved');
      debugRunsDir = tmp.path;
    });
    tearDown(() {
      debugRunsDir = null;
      tmp.deleteSync(recursive: true);
    });

    /// A run's recording, as the Perf tab and `perf` leave it.
    void record(String id, {String? name}) {
      final request = {
        'type': 'request', 'id': 'c0-0', 'conversation': 'c0', 'turn': 0, //
        'sent_us': 0, 'end_us': 300, 'input_tokens': 1, 'output_tokens': 2,
        'error': null, 'chunk_us': [100, 200], 'answer_chars': [1, 1],
        'reasoning_chars': [0, 0],
      };
      final lines = [
        {
          'type': 'meta', 'schema_version': 1, 't0_unix_us': 1, //
          'run_id': id, 'label': name ?? id,
        },
        request,
      ].map(jsonEncode).join('\n');
      File(unsavedRunPath(id))
        ..createSync(recursive: true)
        ..writeAsBytesSync(gzip.encode(utf8.encode('$lines\n')));
    }

    test('are there under their name, the newest first', () async {
      expect(() => unsavedRun('u1'), _error('no unsaved runs'));
      record('p-1', name: 'first');
      record('p-2', name: 'second');

      expect(
        [for (final r in await unsavedRuns()) r.name],
        ['second', 'first'],
      );
      expect((await findRun('u2', runs)).name, 'first');
      expect(() => unsavedRun('u3'), _error('from u1 (the newest) to u2'));
      // Not one of them, whatever it is.
      expect(unsavedRun('u'), isNull);
      expect(unsavedRun('ubuntu'), isNull);
    });

    test('are only so many', () async {
      Future<void> run(int i) async {
        await dropOldUnsavedRuns();
        record('p-${100 + i}');
      }

      for (var i = 0; i < unsavedKept + 2; i++) {
        await run(i);
      }
      var files = unsavedRunFiles();
      expect(files, hasLength(unsavedKept));
      expect(files.first, unsavedRunPath('p-${100 + unsavedKept + 1}'));
      expect(files.last, unsavedRunPath('p-102'));
      expect(File(unsavedRunPath('p-100')).existsSync(), isFalse);

      // One that's saved right away costs the oldest nothing.
      final last = files.last;
      await run(50);
      expect(unsavedRunFiles(), isNot(contains(last)));
      expect(await keepUnsavedRun('p-150'), runFilePath('p-150'));
      files = unsavedRunFiles();
      expect(files, hasLength(unsavedKept));
      expect(files.last, last);
    });

    test('that are saved or gone since are found, or not', () async {
      record('p-1');
      expect(runRecording('p-1'), unsavedRunPath('p-1'));
      expect(await keepUnsavedRun('p-1'), runFilePath('p-1'));
      // Again, once `zml-lab save` or the app has done it.
      expect(await keepUnsavedRun('p-1'), runFilePath('p-1'));
      expect(runRecording('p-1'), runFilePath('p-1'));
      expect(await keepUnsavedRun('p-2'), isNull);
      await deleteUnsavedRun('p-2');
    });
  });

  group('export goes', () {
    const run = (name: 'a-run.jsonl.gz', bytes: [1]);
    const chat = (name: 'a-chat.json', bytes: [2]);
    List<String> paths(
      String? out,
      List<SavedFile> files, {
      bool isFolder = false,
    }) => [
      for (final f in exportTo(
        out,
        files,
        isFolder: isFolder,
        today: DateTime(2026, 3, 4),
      ))
        f.path,
    ];

    test('here under its name, or where it\'s told', () {
      expect(paths(null, [run]), ['a-run.jsonl.gz']);
      expect(paths('x/b.jsonl.gz', [run]), ['x/b.jsonl.gz']);
      expect(paths('x', [run], isFolder: true), ['x/a-run.jsonl.gz']);
      // As what it is, or Import wouldn't take it back.
      expect(paths('b', [run]), ['b.jsonl.gz']);
      expect(paths('b.jsonl.gz', [chat]), ['b.json']);
    });

    test('in one zip for several, or a folder', () {
      expect(paths(null, [run, chat]), ['saved-benchmarks-2026-03-04.zip']);
      expect(paths('b.zip', [run, chat]), ['b.zip']);
      expect(paths('b.zip', [run]), ['b.zip']);
      expect(paths('x/', [run, run, chat]), [
        'x/a-run.jsonl.gz',
        'x/a-run-2.jsonl.gz',
        'x/a-chat.json',
      ]);
      expect(() => paths('b.jsonl.gz', [run, chat]), _error('a .zip'));
      final zip = exportTo(
        null,
        [run, chat],
        isFolder: false,
        today: DateTime(2026),
      ).single.bytes();
      expect(
        [for (final f in unzipSavedFiles(zip)) f.name],
        ['a-run.jsonl.gz', 'a-chat.json'],
      );
    });
  });

  group('edit', () {
    Map<String, String> edits(List<String> args) =>
        editsOf(EditCommand(ProviderContainer()).argParser.parse(args));
    const meta = <String, Object?>{
      'label': 'a run',
      'model': {'name': 'shown'},
      'notes': 'old',
      'params': {'concurrency': 8},
    };

    test('changes only what\'s given', () {
      expect(edits(const []), isEmpty);
      final changes = edits([
        '--name', 'b', '--tags', 'tpu, fp8', '--server-commit', 'abc', //
      ]);
      expect(changes, {
        'label': 'b',
        'tags': 'tpu, fp8',
        'server.commit': 'abc',
      });
      expect(editedMeta(meta, changes), {
        'label': 'b',
        'model': {'name': 'shown'},
        'notes': 'old',
        'params': {'concurrency': 8},
        'tags': ['tpu', 'fp8'],
        'server': {'commit': 'abc'},
      });
    });

    test('clears with nothing, the model back to the one sent', () {
      final edited = editedMeta(
        meta,
        edits(['--notes', '', '--model', '']),
        sentModel: 'sent',
      );
      expect(edited, isNot(contains('notes')));
      expect(edited['model'], {'name': 'sent'});
    });

    test('has every field the app edits', () {
      expect(editOptions.values, unorderedEquals(runMetaFields));
    });
  });

  group('compare', () {
    PerfEntry run(String name, int c, double tps, double ttft) => PerfEntry(
      perfReport(name, concurrency: c, tps: tps, ttftP50: ttft, model: 'm'),
    );

    test('runs sharing a name are told apart', () {
      List<String> names(List<SavedEntry> runs) => [
        for (final r in withDistinctNames(runs)) r.name,
      ];
      expect(names([run('a', 8, 1, 1), run('b', 8, 1, 1)]), ['a', 'b']);
      expect(
        names([run('a', 8, 1, 1), run('a', 16, 1, 1), run('b', 8, 1, 1)]),
        ['a · c=8', 'a · c=16', 'b'],
      );
      expect(names([run('a', 8, 1, 1), run('a', 8, 1, 1)]), ['a (1)', 'a (2)']);
    });

    final compared = [
      run('before', 8, 1000, 200),
      run('after', 16, 1500, 250),
      run('later', 16, 900, 100),
    ];

    test('what\'s shared is said once, the rest against the first', () {
      final lines = compareText(compared);
      expect(lines.first, startsWith('Same in all: hardware 1x GB300 · '));
      expect(lines.first, isNot(contains('concurrency')));
      expect(
        lines.where((l) => !l.startsWith('Same') && l.isNotEmpty).take(4),
        [
          '                    before           after          later',
          'concurrency              8              16             16',
          'throughput (tok/s)  1000.0  1500.0  +50.0%  900.0  −10.0%',
          'requests/s            3.30    3.30     ±0%   3.30     ±0%',
        ],
      );
      expect(
        lines,
        contains('ttft p50 (ms)          200     250  +25.0%    100  −50.0%'),
      );
    });

    test('with colors there\'s a chart, its lines named by theirs', () {
      const style = TermStyle(color: true);
      final lines = compareText(compared, width: 80, style: style);
      final legend = lines.singleWhere((l) => l.contains('Throughput'));
      for (final (i, r) in compared.indexed) {
        expect(legend, contains(style.run(i, '━ ${r.name}')));
        // The same color over its column.
        expect(lines, contains(contains(style.run(i, r.name, bold: true))));
      }
      expect(lines.last, contains('30s'));
      expect(compareText(compared, width: 80).last, isNot(contains('30s')));
    });

    test('better is green, worse is red', () {
      final lines = compareText(compared, style: const TermStyle(color: true));
      final tps = lines.singleWhere((l) => l.contains('throughput'));
      expect(tps, contains('\x1b[32m  +50.0%\x1b[0m'));
      expect(tps, contains('\x1b[31m  −10.0%\x1b[0m'));
      final ttft = lines.singleWhere((l) => l.contains('ttft p50'));
      expect(ttft, contains('\x1b[31m  +25.0%\x1b[0m'));
    });

    test('runs that don\'t fit go under, with the first again', () {
      final lines = compareText(compared, width: 46);
      final heads = [
        for (final l in lines)
          if (l.contains('before')) l.trim().split(RegExp(r'\s+')),
      ];
      expect(heads, [
        ['before', 'after'],
        ['before', 'later'],
      ]);
      expect(
        lines.where((l) => !l.startsWith('Same')).every((l) => l.length <= 46),
        isTrue,
      );
    });

    test('for scripts', () {
      final json = compareJson(compared);
      expect((json[1]['setup']! as Map)['concurrency'], '16');
      expect((json[1]['results']! as Map)['throughput'], {
        'value': 1500.0,
        'unit': 'tok/s',
        'change_percent': 50.0,
      });
      expect(
        (json[0]['results']! as Map)['throughput'],
        isNot(contains('change_percent')),
      );
    });
  });

  group('a target is', () {
    const machines = [
      Machine(id: 'l', name: 'local', address: 'localhost'),
      Machine(id: 'g', name: 'GB300 (1)', address: '10.0.0.5'),
    ];
    (String, int, String) read(String text) {
      final t = CliTarget.parse(text, machines);
      return (t.host, t.port, t.label);
    }

    test('a saved machine, by name or address', () {
      expect(read('gb300 (1):8001'), ('10.0.0.5', 8001, 'GB300 (1)'));
      expect(read('10.0.0.5'), ('10.0.0.5', 8000, 'GB300 (1)'));
      expect(read('127.0.0.1:9000'), ('127.0.0.1', 9000, 'local'));
      expect(read('0.0.0.0'), ('127.0.0.1', 8000, 'local'));
      expect(read('local'), ('127.0.0.1', 8000, 'local'));
    });

    test('or any host', () {
      expect(read('gpu-box'), ('gpu-box', 8000, 'gpu-box'));
      expect(read('http://gpu-box:8000/v1/'), ('gpu-box', 8000, 'gpu-box'));
      expect(read('http://gpu-box/v1'), ('gpu-box', 80, 'gpu-box'));
    });

    test('but nothing the benchmarker can\'t reach', () {
      expect(() => read('https://api.example.com/v1'), _error('plain http'));
      expect(() => read('http://gpu-box:8000/other'), _error('gpu-box:8000'));
      expect(() => read('a b'), _error('"a b"'));
    });
  });

  group('perf\'s options', () {
    PerfParams read(List<String> args) {
      final parser = PerfCommand(ProviderContainer()).argParser;
      return paramsOf(
        parser.parse(args),
        (message) => throw ArgParserException(message),
      );
    }

    test('left out, are the defaults', () {
      expect(read(const []), const PerfParams());
    });

    test('make the run', () {
      expect(
        read(
          '-c 64 -d 10 -m m --prompts short --turns first --max-tokens 256 '
                  '--ignore-eos --reasoning low --no-warmup'
              .split(' '),
        ),
        const PerfParams(
          concurrency: 64,
          durationSeconds: 10,
          model: 'm',
          sequenceType: 'short',
          mode: 'first',
          maxCompletionTokens: 256,
          ignoreEos: true,
          reasoningEffort: 'low',
          warmup: false,
        ),
      );
    });

    test('are checked', () {
      expect(() => read(['-c', '0']), throwsFormatException);
      expect(() => read(['-d', 'ten']), throwsFormatException);
      expect(() => read(['--ignore-eos']), throwsFormatException);
    });
  });

  test('a report as text', () {
    final lines = runText(runs[1], width: 80);
    expect(lines[0], 'gb300 qwen c64');
    expect(lines[1], startsWith('1x GB300 · Qwen/Qwen3-8B · '));
    expect(lines[3], startsWith('3000.0 tok/s  ·  3.30 req/s'));
    expect(lines, contains(startsWith('Time to first token (ms)')));
    expect(lines, contains('Requests in flight'));
    // Nothing for a terminal in what may go to a file.
    expect(lines.join(), isNot(contains('\x1b')));
    expect(runText(runs[0])[0], 'chat run');
  });

  test('a report has its notes whole, a chat run\'s too', () {
    const notes = 'vllm serve \\\n  --port 8000 \\\n  --model m';
    const details = RunDetails(label: 'run', hardware: 'GB300', notes: notes);
    final chat = chatBenchmark('run').withDetails(details);
    for (final entry in [
      PerfEntry(perfReport('run').withDetails(details)),
      ChatEntry(chat),
    ]) {
      expect(
        runText(entry),
        containsAllInOrder([startsWith('GB300 · '), notes]),
      );
    }
  });

  test('a run as it goes', () {
    const params = PerfParams(durationSeconds: 30);
    expect(
      liveText(
        const PerfRun(phase: PerfPhase.preparing, message: 'warming up'),
        params,
        width: 80,
      ),
      ['● warming up'],
    );
    final lines = liveText(
      const PerfRun(
        phase: PerfPhase.running,
        series: [
          PerfSeriesPoint(elapsedMs: 100, tps: 10, active: 2, requests: 2),
          PerfSeriesPoint(elapsedMs: 200, tps: 1234, active: 16, requests: 18),
        ],
        requests: 18,
        // The sample still filling up.
        active: 3,
        elapsed: Duration(seconds: 12),
      ),
      params,
      width: 80,
    );
    expect(
      lines.first,
      '● 12 / 30 s  ·  1234 tok/s  ·  16 in flight  ·  18 requests',
    );
    expect(lines.last, endsWith('30s'));
  });
}
