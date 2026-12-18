// zml-lab analyze, on runs against simulated servers whose troubles are
// known: it has to find those, at their cost, and nothing else.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/cli/analysis_text.dart';
import 'package:zml_lab/cli/cli_error.dart';
import 'package:zml_lab/features/perf/domain/run_analysis.dart';
import 'package:zml_lab/features/perf/domain/run_trace.dart';

/// A run of [seconds] against a server decoding up to [batch] requests in
/// step, the client keeping [concurrency] going. A request waits for its
/// first token [prefill] µs, in which the others' steps take [slowdown]
/// times as long. [step] is how long one takes at a time, all in µs, and
/// [held] when an arrival gets to the client.
RunTrace simulate({
  int seconds = 30,
  int concurrency = 4,
  int? batch,
  int tokens = 600,
  int prefill = 100000,
  double slowdown = 1,
  int Function(int t)? step,
  int Function(int t)? held,
  int prompt = 500,
  Map<String, Object?> params = const {},
}) {
  final end = seconds * 1000000;
  final arrives = held ?? (t) => t;
  final lines = <Map<String, Object?>>[];
  final decoding = <Map<String, Object?>>[];
  final queue = <Map<String, Object?>>[];
  var sent = 0;
  void send(int at) {
    final n = sent++;
    final r = <String, Object?>{
      'type': 'request', 'id': 'c$n-0', 'conversation': 'c$n', 'turn': 0, //
      'sent_us': at, 'end_us': null, 'input_tokens': null,
      'output_tokens': null, 'error': null, 'chunk_us': <int>[],
      'answer_chars': <int>[], 'reasoning_chars': <int>[],
    };
    lines.add(r);
    queue.add(r);
  }

  for (var i = 0; i < concurrency; i++) {
    send(0);
  }
  // The one prefilling, and when it's through.
  Map<String, Object?>? prefilling;
  var through = 0;
  for (var t = 0; t < end;) {
    if (prefilling == null &&
        queue.isNotEmpty &&
        decoding.length < (batch ?? concurrency)) {
      prefilling = queue.removeAt(0);
      through = t + prefill;
    }
    final usual = step?.call(t) ?? 10000;
    t += prefilling == null ? usual : (usual * slowdown).round();
    if (t >= end) break;
    for (final r in [...decoding]) {
      (r['chunk_us']! as List<int>).add(arrives(t));
      (r['answer_chars']! as List<int>).add(4);
      (r['reasoning_chars']! as List<int>).add(0);
      if ((r['chunk_us']! as List<int>).length >= tokens) {
        r['end_us'] = arrives(t);
        r['input_tokens'] = prompt;
        decoding.remove(r);
        send(arrives(t));
      }
    }
    if (prefilling != null && t >= through) {
      final at = arrives(t);
      (prefilling['chunk_us']! as List<int>).add(at);
      (prefilling['answer_chars']! as List<int>).add(4);
      (prefilling['reasoning_chars']! as List<int>).add(0);
      decoding.add(prefilling);
      prefilling = null;
    }
  }
  return RunTrace.fromLines({
    'label': 'simulated',
    'model': {'name': 'm'},
    'params': {'concurrency': concurrency, ...params},
  }, lines);
}

void main() {
  Problem? find(RunAnalysis a, String kind) =>
      a.problems.where((p) => p.kind == kind).firstOrNull;

  double total(RunAnalysis a) =>
      [for (final v in a.slots.toJson().values) v].reduce((x, y) => x + y);

  test('a server that only decodes has nothing to say about it', () {
    final a = RunAnalysis(simulate(tokens: 100000, prefill: 1));
    expect(a.slots.decoding, greaterThan(0.99));
    expect(a.bestStep, closeTo(10000, 1));
    expect(a.fullSpeed, closeTo(400, 0.1));
    expect(a.problems, isEmpty);
    expect(a.dips, isEmpty);
    expect(a.pauses, isEmpty);
    expect(total(a), closeTo(1, 1e-9));
  });

  test('prefills that slow the others: when, which, and the cost', () {
    // Every 6 s or so one of 4 is replaced: 300 ms at a third of the speed.
    final a = RunAnalysis(
      simulate(tokens: 600, prefill: 300000, slowdown: 3, seconds: 60),
    );
    expect(total(a), closeTo(1, 1e-9));
    // What the others lost while one prefilled, by hand.
    var lost = 0.0;
    for (final r in a.requests) {
      final wait = r.waited - r.sent;
      lost += (a.decodingAt(r.sent + wait ~/ 2)) * wait * 2 / 3;
    }
    expect(a.slots.prefills, closeTo(lost / (4 * a.duration), 0.01));
    final problem = find(a, 'prefills')!;
    expect(problem.share, a.slots.prefills);
    expect(problem.evidence.first, contains('30.0 ms, 10.0 ms otherwise'));
    expect(a.dips, isNotEmpty);
    for (final d in a.dips) {
      expect(d.prefilling, isNotEmpty);
      expect(d.tps, closeTo(d.usualTps / 3, d.usualTps * 0.1));
    }
    expect(find(a, 'pauses'), isNull);
    expect(find(a, 'growth'), isNull);
    expect(a.latePauses, isEmpty);
  });

  test('a stall nobody\'s prefill explains', () {
    // Every 5 s a step takes 400 ms.
    final a = RunAnalysis(
      simulate(
        tokens: 100000,
        prefill: 1,
        step: (t) => t ~/ 5000000 != (t + 10000) ~/ 5000000 ? 400000 : 10000,
      ),
    );
    final problem = find(a, 'pauses')!;
    expect(a.dips, hasLength(5));
    expect(problem.share, closeTo(5 * 0.39 / 30, 0.005));
    expect(a.slots.prefills, 0);
    expect(find(a, 'late'), isNull);
  });

  test('tokens held up on the way are not the server\'s doing', () {
    // Wi-Fi power save: every so many beacons, nothing for 60 ms.
    const beacon = 102400;
    final stuck = {3, 11, 12, 20, 33, 47, 60, 71, 90, 104, 130, 155, 170, 201};
    final a = RunAnalysis(
      simulate(
        tokens: 100000,
        prefill: 1,
        step: (_) => 5000,
        held: (t) => stuck.contains(t ~/ beacon) && t % beacon < 60000
            ? t ~/ beacon * beacon + 60000
            : t,
      ),
    );
    expect(a.latePauses, hasLength(stuck.length));
    expect(a.dips, isEmpty);
    expect(a.slots.decoding, greaterThan(0.99));
    final problem = find(a, 'late')!;
    expect(problem.share, isNull);
    expect(problem.evidence.last, contains("Wi-Fi's beacons"));
  });

  test('a step that grows, against its best', () {
    final a = RunAnalysis(
      simulate(
        seconds: 60,
        tokens: 100000,
        prefill: 1,
        step: (t) => 10000 + t ~/ 12000, // 10 ms to 15 ms
      ),
    );
    final problem = find(a, 'growth')!;
    // The window it's fitted over flattens its ends a little.
    expect(a.bestStep, closeTo(10250, 250));
    expect(a.slots.growth, closeTo(1 - a.bestStep / 12400, 0.03));
    expect(problem.evidence.first, contains('with 4 decoding'));
    expect(a.dips, isEmpty);
  });

  test('requests queue when the server takes fewer at once', () {
    final a = RunAnalysis(
      simulate(concurrency: 12, batch: 4, tokens: 200, prefill: 20000),
    );
    expect(a.someoneAlwaysWaits, isTrue);
    expect(a.slots.waiting, closeTo(8 / 12, 0.05));
    expect(
      find(a, 'waiting')!.title,
      'Requests queue: at most 4 decode at once, of 12',
    );
    expect(total(a), closeTo(1, 1e-9));
  });

  test('a prompt cut off before its length came is about what came before', () {
    Map<String, Object?> turn(int n, int at, int? prompt) => {
      'type': 'request', 'id': 'c-$n', 'conversation': 'c', 'turn': n, //
      'sent_us': at, 'end_us': prompt == null ? null : at + 2000,
      'input_tokens': prompt, 'chunk_us': [at + 1000, at + 2000],
      'answer_chars': [1, 1], 'reasoning_chars': [0, 0],
    };
    final a = RunAnalysis(
      RunTrace.fromLines(const {}, [
        turn(0, 0, 900),
        turn(1, 5000, 2600),
        turn(2, 9000, null),
      ]),
    );
    expect(
      [for (final p in a.prefills) p.promptLabel],
      ['900', '2.6k', '~2.6k'],
    );
    expect([for (final p in a.prefills) p.repeatedTokens], [0, 900, 2600]);
  });

  /// [conversations] of 6 turns each, each turn 400 tokens or so more, all
  /// after an opening. A first token takes 50 ms and 0.1 ms per prompt token
  /// [read] says the server goes through.
  RunTrace turns(
    int Function(int conversation, int turn, int prompt, int fresh) read, {
    int conversations = 12,
  }) => RunTrace.fromLines(
    const {
      'params': {'concurrency': 4},
    },
    [
      for (var i = 0; i < 4; i++)
        {
          'type': 'request', 'id': 'o$i-0', 'conversation': 'o$i', 'turn': 0, //
          'sent_us': i, 'end_us': 400000, 'input_tokens': 100,
          'chunk_us': [300000 + i, 400000], 'answer_chars': [1, 1],
          'reasoning_chars': [0, 0],
        },
      for (var c = 0; c < conversations; c++)
        for (var t = 0, prompt = 0, fresh = 0; t < 6; t++)
          () {
            fresh = 200 + (c * 37 + t * 211) % 400;
            prompt += fresh;
            final sent = 1000000 * (1 + c * 6 + t);
            final first = sent + 50000 + 100 * read(c, t, prompt, fresh);
            return {
              'type': 'request', 'id': 'c$c-$t', 'conversation': 'c$c', //
              'turn': t, 'sent_us': sent, 'end_us': first + 10000,
              'input_tokens': prompt, 'chunk_us': [first, first + 10000],
              'answer_chars': [1, 1], 'reasoning_chars': [0, 0],
            };
          }(),
    ],
  );

  test('a prefix cache shows, and the turns that missed it', () {
    final kept = RunAnalysis(turns((_, _, _, fresh) => fresh));
    expect(kept.prefixReused, isTrue);
    expect(kept.ttftByNew!.base, closeTo(50000, 500));
    expect(kept.ttftByNew!.perToken, closeTo(100, 1));
    expect(kept.rereads(), isEmpty);
    expect(kept.notes, contains(contains('seems to be kept')));

    final missed = RunAnalysis(
      turns((c, t, prompt, fresh) => c % 4 == 0 && t == 5 ? prompt : fresh),
    );
    expect([
      for (final p in missed.rereads()) p.request.id,
    ], unorderedEquals(['c0-5', 'c4-5', 'c8-5']));
    expect(missed.notes, contains(startsWith('3 later turns took about')));

    final none = RunAnalysis(turns((_, _, prompt, _) => prompt));
    expect(none.prefixReused, isFalse);
    expect(none.rereads(), isEmpty);
    expect(none.notes, contains(contains('100 ms per 1k prompt tokens')));
  });

  test('slow first tokens that are just the opening\'s are said to be', () {
    final a = RunAnalysis(turns((_, _, _, _) => 100));
    expect(
      a.notes,
      contains(contains("the opening's, 4 requests sent at once: 60.0 ms")),
    );
  });

  group('a run no token came back from', () {
    /// [errors], one request each (null: it got no answer until the end).
    RunAnalysis run(List<String?> errors) => RunAnalysis(
      RunTrace.fromLines(
        const {
          'params': {'concurrency': 4},
        },
        [
          for (final (i, error) in errors.indexed)
            {
              'type': 'request', 'id': 'c$i-0', 'conversation': 'c$i', //
              'turn': 0, 'sent_us': i * 1000,
              'end_us': error == null ? null : i * 1000 + 500,
              'input_tokens': null, 'output_tokens': null, 'error': error,
              'chunk_us': <int>[], 'answer_chars': <int>[],
              'reasoning_chars': <int>[],
            },
        ],
      ),
    );

    test('says why, and nothing it has no measure of', () {
      final a = run([for (var i = 0; i < 9; i++) i == 4 ? 'reset' : '400']);
      final problem = a.problems.single;
      expect(problem.kind, 'errors');
      expect(problem.title, '9 of 9 requests failed');
      expect(problem.evidence, ['8 × 400', '1 × reset']);
      final lines = analysisText(a, name: 'a run', run: 'u1');
      expect(lines, contains('No tokens came back.'));
      expect(lines, contains('1. 9 of 9 requests failed'));
      expect(lines.join(), isNot(contains('tok/s')));
      expect(lines.last, isNot(contains('--slowest')));
      final json = jsonDecode(jsonEncode(a.toJson())) as Map;
      expect(json['tokens_per_second'], 0);
      expect(json['full_speed_tokens_per_second'], isNull);
      expect(json['step_ms'], isNull);
    });

    test('failed or not', () {
      final a = run(['400', null, null]);
      expect([for (final p in a.problems) p.kind], ['errors', 'waiting']);
      expect(a.problems.last.title, '2 of 3 requests got no first token');
      expect(run([null]).problems.single.kind, 'waiting');
    });

    test('one of its requests can be looked at', () {
      final lines = requestText(run(['400', '400']), 'c1-0');
      expect(lines, contains('no token came'));
      expect(lines, contains(startsWith('failed at ')));
    });

    test('isn\'t compared', () {
      final a = RunAnalysis(simulate(seconds: 5)), b = run(['400']);
      for (final (x, y) in [(a, b), (b, a)]) {
        expect(
          () => comparedText(
            x,
            y,
            nameA: x == a ? 'good' : 'bad',
            nameB: y == a ? 'good' : 'bad',
          ),
          throwsA(
            isA<CliError>().having(
              (e) => e.message,
              'message',
              contains('"bad"'),
            ),
          ),
        );
      }
    });
  });

  group('a beat', () {
    final random = math.Random(7);

    test('is found among gaps of it, as its longest', () {
      final times = [
        for (var k = 5; k < 400; k += 1 + random.nextInt(9))
          k * 307200 + random.nextInt(12000),
      ];
      expect(steadyPeriod(times, 120000000)!, closeTo(307200, 300));
    });

    test('is not seen in chance', () {
      for (final n in [8, 20, 60, 200]) {
        for (var i = 0; i < 5; i++) {
          final times = [for (var j = 0; j < n; j++) random.nextInt(60000000)];
          expect(steadyPeriod(times, 60000000), isNull, reason: '$n times');
        }
      }
    });
  });

  group('as text', () {
    late final a = RunAnalysis(
      simulate(tokens: 600, prefill: 300000, slowdown: 3, seconds: 60),
    );

    test('it fits on a screen, and says how to look closer', () {
      final lines = analysisText(a, name: 'a run', run: 'my run');
      expect(lines.length, lessThan(45));
      expect(lines.first, 'a run');
      expect(lines, contains(contains('of the 400 that 4 slots')));
      expect(
        lines,
        contains(
          startsWith("1. A request's prefill slows everyone else's decoding: "),
        ),
      );
      expect(lines.last, contains('zml-lab analyze "my run" --at '));
      for (final narrow in analysisText(a, name: 'a', run: 'a', width: 80)) {
        if (narrow.startsWith('   ')) {
          expect(narrow.length, lessThanOrEqualTo(80));
        }
      }
    });

    test('a moment, a request, the slowest', () {
      final dip = a.dips.first;
      final moment = momentText(a, dip.from / 1e6);
      expect(moment.first, startsWith('Dip at '));
      expect(moment, contains(contains('first token, after ')));
      expect(momentText(a, 3).first, contains('no dip here'));
      expect(() => momentText(a, 900), throwsA(isA<CliError>()));

      final request = requestText(a, dip.prefilling.first.id);
      expect(request, contains(contains("the others' step was 30.0 ms")));
      expect(
        () => requestText(a, 'c1'),
        throwsA(
          isA<CliError>().having((e) => e.message, 'message', contains('c1-0')),
        ),
      );
      expect(slowestText(a, 3).where((l) => l.startsWith('c')), hasLength(6));
    });

    test('two runs: what differs, and what changed', () {
      final better = RunAnalysis(
        simulate(
          tokens: 600,
          prefill: 100000,
          slowdown: 1.2,
          seconds: 60,
          params: {'ignore_eos': true},
        ),
      );
      expect(differences(a, a), isEmpty);
      expect(differences(a, better).first, 'ignore EOS none → true');
      final lines = comparedText(a, better, nameA: 'before', nameB: 'after');
      expect(lines.first, 'before → after');
      expect(lines, contains(startsWith("cost: others' prefills")));
      expect(pairedFirstTurns(a, better)!.ttft, lessThan(0.5));
    });

    test('two concurrencies: what a step costs, and neither is worse', () {
      // 8 ms, and half a millisecond for each request.
      RunAnalysis at(int concurrency) => RunAnalysis(
        simulate(
          concurrency: concurrency,
          tokens: 100000,
          prefill: 1,
          step: (_) => 8000 + 500 * concurrency,
        ),
      );
      final lines = comparedText(at(4), at(16), nameA: 'a', nameB: 'b');
      expect(
        lines.join(' '),
        contains('8.0 ms whatever the batch and 0.50 ms for each request'),
      );
      // Nor is there a batch to tell apart in the same one twice.
      expect(
        comparedText(at(4), at(4), nameA: 'a', nameB: 'b').join(' '),
        isNot(contains('whatever the batch')),
      );
    });
  });
}
