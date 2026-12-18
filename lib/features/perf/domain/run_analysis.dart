/// What slowed a run down, when, and what it cost: `zml-lab analyze`.
///
/// Everything here is measured from when tokens arrived. It says what
/// happened together ("the others' step is 22 ms while a request prefills"),
/// not why the server does that.
///
/// The accounting is by slot: a run at concurrency 16 has 16 slots, each
/// always either decoding, waiting for a first token, or empty. A decoding
/// slot gives a token per step, so a step that runs long is time lost, and
/// every share below is a share of the slots' time: of the throughput the
/// run would have had with every slot decoding at the run's best step.
library;

import 'dart:math' as math;

import 'package:collection/collection.dart';

import 'perf_stats.dart' show quantileCont;
import 'run_recorder_types.dart' show ChipReading;
import 'run_trace.dart';

/// Where the slots' time went; the shares add up to 1.
class SlotTime {
  const SlotTime({
    required this.decoding,
    required this.growth,
    required this.prefills,
    required this.pauses,
    required this.waiting,
    required this.idle,
  });

  /// Decoding, at the run's best step.
  final double decoding;

  /// Decoding steps longer than the best one, with nothing else going on.
  final double growth;

  /// Steps made longer while another request waited for its first token.
  final double prefills;

  /// Steps made longer with nobody waiting.
  final double pauses;

  /// Waiting for a first token.
  final double waiting;

  /// No request, or one that had sent its last token.
  final double idle;

  Map<String, double> toJson() => {
    'decoding_at_best_step': decoding,
    'step_growth': growth,
    'slowed_by_prefills': prefills,
    'pauses': pauses,
    'waiting_for_first_token': waiting,
    'idle': idle,
  };
}

/// A stretch in which the decoding requests got fewer tokens than usual, and
/// didn't get them right after either.
class Dip {
  const Dip({
    required this.from,
    required this.to,
    required this.decoding,
    required this.usualTps,
    required this.tps,
    required this.lostTokens,
    required this.share,
    required this.prefilling,
  });

  final int from;
  final int to;
  final int decoding;

  /// What that many requests give at the step around then, and what they gave.
  final double usualTps;
  final double tps;
  final double lostTokens;

  /// The slots' time they'd have taken, as a share of it all.
  final double share;

  /// The requests waiting for a first token meanwhile.
  final List<TraceRequest> prefilling;

  Map<String, Object?> toJson() => {
    'at_s': from / 1e6,
    'ms': (to - from) / 1e3,
    'decoding': decoding,
    'usual_tokens_per_second': usualTps,
    'tokens_per_second': tps,
    'lost_tokens': lostTokens,
    'share_of_throughput': share,
    'prefilling': [for (final r in prefilling) r.id],
  };
}

/// A moment without a token from anyone, though some were decoding and
/// nobody was waiting for a first one.
class Pause {
  const Pause({
    required this.from,
    required this.to,
    required this.decoding,
    required this.caughtUp,
  });

  final int from;
  final int to;
  final int decoding;

  /// The share of the tokens it held back that came in a burst right after:
  /// near 1 they were decoded on time and delivered late.
  final double caughtUp;

  bool get late => caughtUp >= 0.5;
}

/// What a request's wait for its first token cost the ones decoding.
class PrefillCost {
  const PrefillCost({
    required this.request,
    required this.promptTokens,
    required this.promptKnown,
    required this.repeatedTokens,
    required this.lostTokens,
    required this.share,
    required this.step,
  });

  final TraceRequest request;

  /// The prompt's length, or when the run ended before the server said
  /// ([promptKnown] false) what it should be about: the conversation's last
  /// prompt and the answer to it. Null for a first turn the server didn't
  /// get to say.
  final int? promptTokens;
  final bool promptKnown;

  /// How much of the prompt is the conversation's last prompt again, which a
  /// server that keeps it needn't read anew; 0 for a first turn.
  final int repeatedTokens;

  /// The rest of it.
  int? get newTokens =>
      promptTokens == null ? null : promptTokens! - repeatedTokens;

  /// Tokens the others would have had at their usual step, and the slots'
  /// time they'd have taken, as a share of it all.
  final double lostTokens;
  final double share;

  /// The others' step meanwhile, in µs; null when none decoded.
  final double? step;

  /// `1.2k`, `~5.0k`, `?`.
  String get promptLabel => promptTokens == null
      ? '?'
      : '${promptKnown ? '' : '~'}${tokensLabel(promptTokens!)}';
}

/// A time to first token of [base], and [perToken] more for each token, both
/// in µs; [r2] is how closely the requests keep to it.
typedef TtftFit = ({double base, double perToken, double r2});

/// Something that cost the run, with what was measured about it.
class Problem {
  const Problem({
    required this.kind,
    required this.title,
    required this.evidence,
    this.share,
  });

  /// `growth`, `prefills`, `waiting`, `pauses`, `idle`, `late`, `errors`.
  final String kind;
  final String title;

  /// The share of throughput it cost; null when it cost something else,
  /// which [evidence] says.
  final double? share;
  final List<String> evidence;

  Map<String, Object?> toJson() => {
    'kind': kind,
    'title': title,
    'share_of_throughput': share,
    'evidence': evidence,
  };
}

/// `412`, `6.1k`.
String tokensLabel(num n) =>
    n < 1000 ? '${n.round()}' : '${(n / 1000).toStringAsFixed(1)}k';

/// [us] as `7.1 ms`, `312 ms`.
String msLabel(num us) =>
    '${(us / 1000).toStringAsFixed(us.abs() < 99950 ? 1 : 0)} ms';

String _pct(double share) => '${(share * 100).toStringAsFixed(1)}%';

/// A run, analyzed.
class RunAnalysis {
  RunAnalysis(this.trace) {
    if (trace.requests.isEmpty) {
      throw const FormatException('the run has no requests');
    }
    _measureWaits();
    _measureGaps();
    _findPauses();
    _fitStep();
    _account();
    _costPrefills();
    _findDips();
    problems = _problems();
    notes = _notes();
  }

  final RunTrace trace;

  List<TraceRequest> get requests => trace.requests;
  Map<String, Object?> get meta => trace.meta;

  late final Map<Object?, Object?> params = switch (meta['params']) {
    final Map<Object?, Object?> m => m,
    _ => const {},
  };

  /// The run's length, from the first send to the last sign of any request.
  late final int duration = math.max(
    1,
    requests.map((r) => r.over).reduce(math.max),
  );

  /// How many requests the client kept going: the run's setting, else the
  /// most there were.
  late final int concurrency = switch (params['concurrency']) {
    final num n when n > 0 => n.toInt(),
    _ => _mostInFlight(),
  };

  late final int tokens = requests.fold(0, (n, r) => n + r.tokens.length);
  double get tps => tokens / (duration / 1e6);

  /// What every slot decoding at the best step would give.
  double get fullSpeed => concurrency * 1e6 / bestStep;

  late final SlotTime slots;
  late final List<Dip> dips;
  late final List<Pause> pauses;
  late final List<PrefillCost> prefills;

  /// The costliest first; failures before them, what cost no throughput
  /// after.
  late final List<Problem> problems;
  late final List<String> notes;

  // --- Times to first token

  /// Times to first token in µs, ascending.
  late final List<double> ttfts = [
    for (final r in requests)
      if (r.first case final first?) (first - r.sent).toDouble(),
  ]..sort();

  /// Every gap between a request's consecutive tokens in µs, ascending.
  late final List<double> itls = [
    for (final g in _gaps) (g.to - g.from).toDouble(),
  ]..sort();

  // --- When requests decode and wait

  late final List<int> _firsts = [for (final r in requests) ?r.first]..sort();
  late final List<int> _lasts = [for (final r in requests) ?r.last]..sort();

  /// When somebody waited for a first token: the waits, joined where they
  /// overlap.
  final _waits = <({int from, int to})>[];

  /// Requests decoding at [t]: past a first token, not at the last.
  int decodingAt(int t) => _upTo(_firsts, t) - _upTo(_lasts, t);

  /// Requests waiting for a first token at [t].
  int waitingAt(int t) =>
      requests.where((r) => r.sent <= t && t < r.waited).length;

  /// How many of [sorted] are [t] or less.
  static int _upTo(List<int> sorted, int t) {
    var lo = 0, hi = sorted.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      sorted[mid] <= t ? lo = mid + 1 : hi = mid;
    }
    return lo;
  }

  int _mostInFlight() {
    final changes = [
      for (final r in requests) ...[(r.sent, 1), (r.over, -1)],
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    var now = 0, most = 1;
    for (final (_, change) in changes) {
      most = math.max(most, now += change);
    }
    return most;
  }

  void _measureWaits() {
    for (final r in requests) {
      if (_waits.isNotEmpty && r.sent <= _waits.last.to) {
        _waits.last = (
          from: _waits.last.from,
          to: math.max(_waits.last.to, r.waited),
        );
      } else {
        _waits.add((from: r.sent, to: r.waited));
      }
    }
  }

  bool _someoneWaits(int from, int to) {
    var lo = 0, hi = _waits.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      _waits[mid].to <= from ? lo = mid + 1 : hi = mid;
    }
    return lo < _waits.length && _waits[lo].from < to;
  }

  // --- Gaps between a request's tokens

  final _gaps = <_Gap>[];

  /// Whether enough of the run had nobody waiting to say what a step takes
  /// on its own. Without, the usual step is the median of them all.
  late final bool someoneAlwaysWaits;

  void _measureGaps() {
    for (final r in requests) {
      for (var i = 1; i < r.tokens.length; i++) {
        final from = r.tokens[i - 1], to = r.tokens[i];
        _gaps.add(_Gap(r, i, from, to, alone: !_someoneWaits(from, to)));
      }
    }
    _gaps.sort((a, b) => a.from - b.from);
    final alone = _gaps.where((g) => g.alone).length;
    someoneAlwaysWaits =
        alone < 200 && alone < _gaps.length * 0.5 ||
        alone < _gaps.length * 0.05;
    if (someoneAlwaysWaits) return;
    _second = _windowed([
      for (final g in _gaps)
        if (g.alone) g,
    ], median: true);
  }

  static const _windowSeconds = 5;

  /// The step in µs for each second of the run, from the gaps [_windowSeconds]
  /// to either side of it: their mean, or their [median].
  List<double> _windowed(List<_Gap> gaps, {bool median = false}) {
    final seconds = duration ~/ 1000000 + 1;
    final per = List.generate(seconds, (_) => <double>[]);
    for (final g in gaps) {
      per[math.min(g.from ~/ 1000000, seconds - 1)].add(
        (g.to - g.from).toDouble(),
      );
    }
    if (gaps.isEmpty) return List.filled(seconds, 1);
    final sums = [for (final s in per) s.sum];
    final medians = [
      for (final s in per) s.isEmpty ? null : quantileCont(s..sort(), 0.5),
    ];
    final whole = median
        ? quantileCont(medians.nonNulls.toList()..sort(), 0.5)
        : sums.sum / gaps.length;
    return [
      for (var i = 0; i < seconds; i++)
        () {
          final from = math.max(0, i - _windowSeconds);
          final to = math.min(seconds, i + _windowSeconds + 1);
          final count = per.getRange(from, to).fold(0, (n, s) => n + s.length);
          if (count < 50) return whole;
          return median
              ? quantileCont(
                  medians.getRange(from, to).nonNulls.toList()..sort(),
                  0.5,
                )
              : sums.getRange(from, to).sum / count;
        }(),
    ];
  }

  late List<double> _second = _gaps.isEmpty
      ? List.filled(duration ~/ 1000000 + 1, 1)
      : List.filled(
          duration ~/ 1000000 + 1,
          quantileCont(
            [for (final g in _gaps) (g.to - g.from).toDouble()]..sort(),
            0.5,
          ),
        );

  /// The usual step around [t], in µs: what a token takes when nobody waits.
  double stepAt(int t) =>
      math.max(1, _second[(t ~/ 1000000).clamp(0, _second.length - 1)]);

  /// The shortest the usual step got.
  late final double bestStep;

  /// How many requests decoded at once, most of the time.
  late final int usualBatch;

  /// The median step in µs by how many requests decoded at once with nobody
  /// waiting, for the batches there's enough of to tell, smallest first.
  final stepByBatch = <({int batch, int gaps, double step})>[];

  // --- Pauses

  late final List<int> _arrivals = [for (final r in requests) ...r.tokens]
    ..sort();

  int _arrived(int from, int to) =>
      _upTo(_arrivals, to) - _upTo(_arrivals, from);

  void _findPauses() {
    final found = <Pause>[];
    for (var i = 1; i < _arrivals.length; i++) {
      final from = _arrivals[i - 1], to = _arrivals[i];
      final step = stepAt(from);
      final length = to - from;
      if (length <= 3 * step || length < 10000) continue;
      final decoding = decodingAt(from);
      if (decoding == 0 || someoneAlwaysWaits || _someoneWaits(from, to)) {
        continue;
      }
      // What came in as long again, over what it usually brings.
      final usual = decoding * length / step;
      final extra = _arrived(to - 1, to + length) - usual;
      found.add(
        Pause(
          from: from,
          to: to,
          decoding: decoding,
          caughtUp: (extra / usual).clamp(0, 1),
        ),
      );
    }
    pauses = found;
  }

  /// The pauses whose tokens came right after: deliveries held up.
  List<Pause> get latePauses => [
    for (final p in pauses)
      if (p.late) p,
  ];

  /// The pauses whose tokens never came.
  List<Pause> get lostPauses => [
    for (final p in pauses)
      if (!p.late) p,
  ];

  // --- The step

  void _fitStep() {
    if (someoneAlwaysWaits) {
      bestStep = stepAt(0);
      usualBatch = _commonest([for (final g in _gaps) decodingAt(g.from)]);
      return;
    }
    final lost = lostPauses;
    final clean = <_Gap>[];
    var next = 0;
    for (final g in _gaps) {
      if (!g.alone) continue;
      while (next < lost.length && lost[next].to <= g.from) {
        next++;
      }
      // A gap with a pause in it isn't a step.
      g.paused =
          next < lost.length &&
          lost[next].from < g.to &&
          g.from < lost[next].to;
      if (!g.paused) clean.add(g);
    }
    final batches = [for (final g in clean) decodingAt(g.from)];
    usualBatch = _commonest(batches);
    final lengths = <int, List<double>>{};
    for (final (i, g) in clean.indexed) {
      (lengths[batches[i]] ??= []).add((g.to - g.from).toDouble());
    }
    stepByBatch.addAll([
      for (final batch in lengths.keys.sorted((a, b) => a - b))
        if (lengths[batch]! case final of when of.length >= 30)
          (batch: batch, gaps: of.length, step: quantileCont(of..sort(), 0.5)),
    ]);
    // The step follows the batch: compared over the run at the usual one.
    final near = math.max(1, usualBatch * 0.1);
    final same = [
      for (final (i, g) in clean.indexed)
        if ((batches[i] - usualBatch).abs() <= near) g,
    ];
    _second = _windowed(same.length >= clean.length / 2 ? same : clean);
    bestStep = math.max(1, _second.reduce(math.min));
  }

  static int _commonest(List<int> values) {
    final counts = <int, int>{};
    for (final v in values) {
      counts[v] = (counts[v] ?? 0) + 1;
    }
    return counts.isEmpty
        ? 0
        : counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  // --- The accounting

  void _account() {
    final total = concurrency * duration.toDouble();
    var growth = 0.0, prefills = 0.0, pauses = 0.0;
    for (final g in _gaps) {
      final step = stepAt(g.from);
      growth += step - bestStep;
      final over = (g.to - g.from) - step;
      if (!g.alone) {
        prefills += over;
      } else if (g.paused) {
        pauses += over;
      }
    }
    final waiting = requests.fold(0, (n, r) => n + r.waited - r.sent);
    // After a request's last token, and between requests.
    final held = requests.fold(0, (n, r) => n + (r.last ?? r.waited) - r.sent);
    final idle = math.max(0.0, total - held);
    double share(double us) => math.max(0, us) / total;
    final parts = [share(growth), share(prefills), share(pauses)];
    final rest = [waiting / total, idle / total];
    slots = SlotTime(
      growth: parts[0],
      prefills: parts[1],
      pauses: parts[2],
      waiting: rest[0],
      idle: rest[1],
      // What's left, the steps' jitter included, so it all adds up.
      decoding: math.max(0, 1 - parts.sum - rest.sum),
    );
  }

  // --- What each prefill cost

  void _costPrefills() {
    final lost = List.filled(requests.length, 0.0);
    final lostTime = List.filled(requests.length, 0.0);
    final time = List.filled(requests.length, 0.0);
    final count = List.filled(requests.length, 0.0);
    final longest = requests.fold(0, (n, r) => math.max(n, r.waited - r.sent));
    final sends = [for (final r in requests) r.sent];
    for (final g in _gaps) {
      if (g.alone) continue;
      // Shared by those it overlaps, by how much.
      final overlaps = <(int, int)>[];
      for (var i = _upTo(sends, g.to - 1) - 1; i >= 0; i--) {
        final r = requests[i];
        if (r.sent + longest <= g.from) break;
        final int both = math.min(r.waited, g.to) - math.max(r.sent, g.from);
        if (both > 0) overlaps.add((i, both));
      }
      final all = overlaps.fold(0, (n, o) => n + o.$2);
      final step = stepAt(g.from);
      for (final (i, both) in overlaps) {
        final part = both / all;
        lost[i] += part * ((g.to - g.from) - step) / step;
        lostTime[i] += part * ((g.to - g.from) - step);
        time[i] += part * (g.to - g.from);
        count[i] += part;
      }
    }
    // A conversation's turns are sent one after the other, each with what
    // came before: the last prompt, and its answer without the reasoning.
    final last = <String, ({int prompt, int answer})>{};
    prefills = [
      for (final (i, r) in requests.indexed)
        () {
          final before = last[r.conversation];
          final prompt =
              r.promptTokens ??
              (before == null ? null : before.prompt + before.answer);
          if (prompt != null) {
            final chars = r.answerChars + r.reasoningChars;
            last[r.conversation] = (
              prompt: prompt,
              answer: chars == 0 ? 0 : r.tokens.length * r.answerChars ~/ chars,
            );
          }
          return PrefillCost(
            request: r,
            promptTokens: prompt,
            promptKnown: r.promptTokens != null,
            repeatedTokens: prompt == null
                ? 0
                : math.min(prompt, before?.prompt ?? 0),
            lostTokens: math.max(0, lost[i]),
            share: math.max(0, lostTime[i]) / (concurrency * duration),
            step: count[i] > 0 ? time[i] / count[i] : null,
          );
        }(),
    ];
  }

  // --- Dips

  void _findDips() {
    // Stretches in which at least half of those decoding are in a gap well
    // over the usual step.
    final changes = <(int, int)>[
      for (final g in _gaps)
        if (g.to - g.from > 1.6 * stepAt(g.from)) ...[(g.from, 1), (g.to, -1)],
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : b.$2 - a.$2);
    final stretches = <({int from, int to})>[];
    var slow = 0;
    int? since;
    for (final (i, (at, change)) in changes.indexed) {
      slow += change;
      if (i + 1 < changes.length && changes[i + 1].$1 == at) continue;
      final isSlow = slow > 0 && slow * 2 >= decodingAt(at);
      if (isSlow) {
        since ??= at;
      } else if (since != null) {
        final near = math.max(30000, 3 * stepAt(since));
        if (stretches.isNotEmpty && since - stretches.last.to <= near) {
          stretches.last = (from: stretches.last.from, to: at);
        } else {
          stretches.add((from: since, to: at));
        }
        since = null;
      }
    }

    final found = <Dip>[];
    for (final (i, s) in stretches.indexed) {
      final length = s.to - s.from;
      final decoding = decodingAt(s.from + length ~/ 2);
      if (length <= 0 || decoding == 0) continue;
      final step = stepAt(s.from);
      // Tokens that come right after weren't lost.
      final next = i + 1 < stretches.length ? stretches[i + 1].from : duration;
      final int until = math.min(s.to + math.min(length, 100000), next);
      final lost = decoding * (until - s.from) / step - _arrived(s.from, until);
      if (lost < 3 * decoding) continue;
      final prefilling = [
        for (final r in requests)
          if (r.sent < s.to && r.waited > s.from) r,
      ];
      // The client stopping its requests, one after the other.
      if (prefilling.isEmpty && s.to > duration - 200000) continue;
      found.add(
        Dip(
          from: s.from,
          to: s.to,
          decoding: decoding,
          usualTps: decoding * 1e6 / step,
          tps: _arrived(s.from, s.to) * 1e6 / length,
          lostTokens: lost,
          share: lost * step / (concurrency * duration),
          prefilling: prefilling,
        ),
      );
    }
    dips = found;
  }

  // --- What it comes to

  /// Below this a cost isn't listed as a problem.
  static const _worthALine = 0.01;

  List<Problem> _problems() {
    // With no token there's no step to measure a cost by: only why.
    if (tokens == 0) return [?_errorProblem(), ?_silenceProblem()];
    final found = <Problem>[
      ?_growthProblem(),
      ?_prefillProblem(),
      ?_waitingProblem(),
      ?_pauseProblem(),
      if (slots.idle >= 0.03)
        Problem(
          kind: 'idle',
          title: 'Slots without a request to decode',
          share: slots.idle,
          evidence: [
            'between a request\'s last token and the next one\'s send, '
                'or with nothing left to send',
          ],
        ),
    ].sorted((a, b) => b.share!.compareTo(a.share!));
    return [?_errorProblem(), ...found, ?_lateProblem()];
  }

  Problem? _errorProblem() {
    final failed = requests.where((r) => r.failed).toList();
    if (failed.isEmpty) return null;
    final errors = failed
        .groupListsBy((r) => r.error!)
        .entries
        .sorted((a, b) => b.value.length - a.value.length);
    return Problem(
      kind: 'errors',
      title: '${failed.length} of ${requests.length} requests failed',
      evidence: [
        for (final e in errors.take(3))
          '${e.value.length} × ${e.key.length > 160 ? '${e.key.substring(0, 160)}…' : e.key}',
      ],
    );
  }

  /// For a run no token came back from: the requests that didn't fail.
  Problem? _silenceProblem() {
    final silent = requests.where((r) => !r.failed).toList();
    if (silent.isEmpty) return null;
    final longest = silent.map((r) => r.waited - r.sent).reduce(math.max);
    return Problem(
      kind: 'waiting',
      title:
          '${silent.length} of ${requests.length} requests got no first token',
      evidence: ['the longest waited ${_seconds(longest)} for one'],
    );
  }

  /// The second, from the [end] of the run, with the usual step to show: not
  /// the very edge, where its window is half empty.
  int _edge({required bool end}) {
    final last = _second.length - 1;
    final in_ = math.min(_windowSeconds, last ~/ 2);
    return end ? last - in_ : in_;
  }

  Problem? _growthProblem() {
    if (someoneAlwaysWaits) return null;
    final from = _edge(end: false), to = _edge(end: true);
    final early = _second[from], late = _second[to];
    if (slots.growth < _worthALine || late < 1.1 * early) return null;
    final context = _contextOver(from, to);
    return Problem(
      kind: 'growth',
      title: 'The decode step grows through the run',
      share: slots.growth,
      evidence: [
        '${msLabel(early)} at $from s, ${msLabel(late)} at $to s '
            '(+${((late / early - 1) * 100).round()}%), '
            'with $usualBatch decoding',
        if (context != null)
          'meanwhile the context they hold together (prompts and replies so '
              'far) went from ${tokensLabel(context.early)} tokens at '
              '${context.from} s to ${tokensLabel(context.late)} at '
              '${context.to} s'
              '${_perContext(context)}',
      ],
    );
  }

  /// What the step grew by for the context it grew with.
  String _perContext(({int from, double early, int to, double late}) c) {
    final more = c.late - c.early;
    final longer = _second[c.to] - _second[c.from];
    return more < 1000 || longer <= 0
        ? ''
        : ': ${(longer / more).toStringAsFixed(3)} ms a step per 1k tokens';
  }

  /// The context the decoding requests hold in all, early on and as late as
  /// at least half of their prompts are known (a prompt's length comes with
  /// the response's end).
  ({int from, double early, int to, double late})? _contextOver(
    int from,
    int to,
  ) {
    double? at(int second) {
      final t = second * 1000000;
      final decoding = [
        for (final r in requests)
          if (r.tokens.isNotEmpty && r.tokens.first <= t && t < r.tokens.last)
            r,
      ];
      final known = [
        for (final r in decoding)
          if (r.promptTokens case final n?) n + _upTo(r.tokens, t),
      ];
      return known.isEmpty || known.length * 2 < decoding.length
          ? null
          : known.sum / known.length * decoding.length;
    }

    final early = at(from);
    if (early == null) return null;
    for (var s = to; s > from + (to - from) ~/ 3; s--) {
      if (at(s) case final late?) {
        return (from: from, early: early, to: s, late: late);
      }
    }
    return null;
  }

  Problem? _prefillProblem() {
    if (slots.prefills < _worthALine) return null;
    final costly = [
      for (final p in prefills)
        if (p.step != null) p,
    ];
    if (costly.isEmpty) return null;
    // The wait for a first token is more than the prefill, so the steps that
    // run long are told from the rest.
    final during = [
      for (final g in _gaps)
        if (!g.alone) g,
    ];
    final long = [
      for (final g in during)
        if (_runsLong(g)) (g.to - g.from).toDouble(),
    ]..sort();
    final usual = _second.sum / _second.length;
    final step = long.isEmpty
        ? [for (final g in during) g.to - g.from].sum / during.length
        : quantileCont(long, 0.5);
    return Problem(
      kind: 'prefills',
      title: someoneAlwaysWaits
          ? 'Steps run long, with someone always waiting for a first token'
          : "A request's prefill slows everyone else's decoding",
      share: slots.prefills,
      evidence: [
        long.isEmpty
            ? 'while one waits for its first token the others\' step is '
                  '${msLabel(step)}, ${msLabel(usual)} otherwise '
                  '(${(step / usual).toStringAsFixed(1)}×)'
            : 'while one waits for its first token, '
                  '${(long.length / during.length * 100).round()}% of the '
                  'others\' steps run long: ${msLabel(step)}, '
                  '${msLabel(usual)} otherwise '
                  '(${(step / usual).toStringAsFixed(1)}×)',
        for (final b in prefillsByPrompt())
          'prompts ${b.label.padRight(11)} ${'${b.count}'.padLeft(3)} of them, '
              'first token after ${msLabel(b.ttft)}, '
              '${b.lost.round()} tokens lost each, ${_pct(b.share)} in all',
      ],
    );
  }

  bool _runsLong(_Gap g) => g.to - g.from > 1.6 * stepAt(g.from);

  /// The prefills that overlapped decoding, by their prompt's length.
  List<({String label, int count, double ttft, double lost, double share})>
  prefillsByPrompt() {
    const edges = [0, 1000, 4000, 16000, 64000, 1 << 40];
    const labels = [
      'under 1k',
      '1k to 4k',
      '4k to 16k',
      '16k to 64k',
      'over 64k',
    ];
    ({String label, int count, double ttft, double lost, double share}) bin(
      String label,
      List<PrefillCost> of,
    ) => (
      label: label,
      count: of.length,
      ttft: quantileCont(
        [for (final p in of) (p.request.waited - p.request.sent).toDouble()]
          ..sort(),
        0.5,
      ),
      lost: of.map((p) => p.lostTokens).sum / of.length,
      share: of.map((p) => p.share).sum,
    );
    final costly = [
      for (final p in prefills)
        if (p.step != null) p,
    ];
    final known = costly.where((p) => p.promptKnown).toList();
    final unknown = costly.where((p) => !p.promptKnown).toList();
    return [
      for (final (i, label) in labels.indexed)
        if (known
                .where(
                  (p) =>
                      p.promptTokens! >= edges[i] &&
                      p.promptTokens! < edges[i + 1],
                )
                .toList()
            case final of when of.isNotEmpty)
          bin(label, of),
      if (unknown.isNotEmpty) bin('unknown', unknown),
    ];
  }

  Problem? _waitingProblem() {
    if (slots.waiting < 0.03) return null;
    final most = _mostDecoding();
    final queues = most < concurrency && someoneWaitsShare > 0.2;
    // Whether waiting together is slower than waiting alone.
    final alone = <double>[], together = <double>[];
    for (final r in requests) {
      if (r.first == null) continue;
      final others = requests.any(
        (o) => o != r && o.sent < r.waited && o.waited > r.sent,
      );
      (others ? together : alone).add((r.waited - r.sent).toDouble());
    }
    return Problem(
      kind: 'waiting',
      title: queues
          ? 'Requests queue: at most $most decode at once, of $concurrency'
          : 'Slots wait for first tokens',
      share: slots.waiting,
      evidence: [
        'first token after ${msLabel(quantileCont(ttfts, 0.5))} p50, '
            '${msLabel(quantileCont(ttfts, 0.99))} p99; '
            'someone waits ${_pct(someoneWaitsShare)} of the run',
        if (queues)
          'all $concurrency at once would gain less than that: their step is '
              'longer than that of $most',
        if (alone.length >= 5 && together.length >= 5)
          '${msLabel(quantileCont(alone..sort(), 0.5))} p50 waiting alone '
              '(${alone.length}), '
              '${msLabel(quantileCont(together..sort(), 0.5))} with others '
              '(${together.length})',
      ],
    );
  }

  /// The share of the run in which somebody waited for a first token.
  double get someoneWaitsShare =>
      _waits.fold(0, (n, w) => n + w.to - w.from) / duration;

  int _mostDecoding() {
    var most = 0;
    for (final t in _firsts) {
      most = math.max(most, decodingAt(t));
    }
    return most;
  }

  Problem? _pauseProblem() {
    final lost = [
      for (final d in dips)
        if (d.prefilling.isEmpty) d,
    ];
    if (slots.pauses < 0.005 || lost.isEmpty) return null;
    final lengths = [for (final d in lost) (d.to - d.from).toDouble()]..sort();
    final every = steadyPeriod([for (final d in lost) d.from], duration);
    return Problem(
      kind: 'pauses',
      title: 'Decoding stalls with nobody waiting',
      share: slots.pauses,
      evidence: [
        '${lost.length} of them, ${msLabel(lengths.first)} to '
            '${msLabel(lengths.last)}, the longest at '
            '${_seconds(maxBy(lost, (d) => d.to - d.from)!.from)}',
        if (every != null) 'on a beat of ${msLabel(every)}',
      ],
    );
  }

  Problem? _lateProblem() {
    final late = latePauses;
    if (late.length < 5) return null;
    final lengths = [for (final p in late) (p.to - p.from).toDouble()]..sort();
    final held = late.fold(0.0, (n, p) => n + p.decoding * (p.to - p.from));
    final caught =
        late.fold(
          0.0,
          (n, p) => n + p.caughtUp * p.decoding * (p.to - p.from),
        ) /
        held;
    // What the gaps would look like without them.
    final others = <double>[];
    var next = 0;
    for (final g in _gaps) {
      while (next < late.length && late[next].to <= g.from) {
        next++;
      }
      final inOne =
          next < late.length &&
          late[next].from < g.to &&
          g.from < late[next].to;
      if (!inOne) others.add((g.to - g.from).toDouble());
    }
    final every = steadyPeriod([for (final p in late) p.from], duration);
    final beacons = every == null ? null : _wifiBeacons(every);
    return Problem(
      kind: 'late',
      title: 'Tokens held up on the way, not in decoding',
      evidence: [
        '${late.length} times nothing arrived for ${msLabel(lengths.first)} to '
            '${msLabel(lengths.last)}, then ${(caught * 100).round()}% of '
            'what was missing at once: no throughput lost',
        if (others.isNotEmpty)
          if ((quantileCont(itls, 0.99), quantileCont(others..sort(), 0.99))
              case (final with_, final without) when with_ > 1.05 * without)
            'they raise the p99 between tokens: ${msLabel(with_)}, '
                '${msLabel(without)} without them',
        if (every != null)
          beacons == null
              ? 'they start on a beat of ${msLabel(every)}'
              : "they start on the beat of Wi-Fi's beacons, 102.4 ms apart: "
                    "that is the client's network, not the server",
        if (beacons != null && _toLoopback)
          'the run went to this machine, so through a tunnel: the server is '
              'elsewhere',
      ],
    );
  }

  /// Whether the run's target was the client's own address.
  bool get _toLoopback {
    final url = switch (meta['target']) {
      {'url': final String url} => Uri.tryParse(url),
      _ => null,
    };
    return const {'127.0.0.1', 'localhost', '::1'}.contains(url?.host);
  }

  /// How many Wi-Fi beacon intervals (102.4 ms, by default) [period] is;
  /// null when it isn't a few.
  static int? _wifiBeacons(double period) {
    final n = (period / 102400).round();
    return n >= 1 && n <= 10 && (period / (n * 102400) - 1).abs() < 0.002
        ? n
        : null;
  }

  List<String> _notes() {
    final ended = requests.where((r) => r.ended).length;
    final cut = requests.length - ended;
    final chars = requests.fold(
      0,
      (n, r) => n + r.answerChars + r.reasoningChars,
    );
    final reasoning = requests.fold(0, (n, r) => n + r.reasoningChars);
    final lengths = {
      for (final r in requests)
        if (r.ended && !r.failed) r.tokens.length,
    };
    return [
      if (ended < 50)
        '$ended finished requests: figures per request rest on few, those '
            'per token on ${_gaps.length}',
      ?_openingNote(),
      if (cut > 0)
        '$cut of ${requests.length} requests were cut off by the run\'s end: '
            'their length, and their prompt\'s, isn\'t known',
      if (tokens > 0 && chars / tokens > 10)
        '${(chars / tokens).toStringAsFixed(1)} characters per chunk: chunks '
            'carry several tokens, and figures here count chunks',
      if (reasoning > 0 && chars > 0)
        '${(reasoning / chars * 100).round()}% of the text is reasoning',
      if (lengths.length == 1 &&
          ended >= 5 &&
          params['max_completion_tokens'] == null &&
          params['ignore_eos'] != true)
        'every finished reply is ${lengths.single} tokens long, though no cap '
            'was asked for',
      ..._promptNotes(),
      if (stepByBatch.length > 1 &&
          stepByBatch.last.batch >= 2 * stepByBatch.first.batch)
        if ((stepByBatch.first, stepByBatch.last) case (final few, final many))
          'decoding ${many.batch} at once takes ${msLabel(many.step)} a step, '
              '${few.batch} take ${msLabel(few.step)}: '
              '${(many.batch / many.step / (few.batch / few.step)).toStringAsFixed(1)}× '
              'the tokens/s for '
              '${(many.batch / few.batch).toStringAsFixed(1)}× the requests',
      ..._chipNotes(),
      if (trace.chips.isEmpty) 'no chip samples: zml-smi wasn\'t reachable',
    ];
  }

  /// The requests a run opens with, all at once: they wait for each other,
  /// as later ones don't.
  late final int _opening = _firsts.isEmpty ? 0 : _upToSent(_firsts.first);

  int _upToSent(int t) => requests.where((r) => r.sent < t).length;

  /// Says when the slowest first tokens are just the opening's.
  String? _openingNote() {
    final later = [
      for (final r in requests.skip(_opening))
        if (r.first case final first?) (first - r.sent).toDouble(),
    ]..sort();
    if (_opening < 4 || later.length < 20) return null;
    final with_ = quantileCont(ttfts, 0.99);
    final without = quantileCont(later, 0.99);
    return with_ < 1.3 * without
        ? null
        : 'the p99 to a first token is the opening\'s, $_opening requests sent '
              'at once: ${msLabel(without)} without them';
  }

  /// What the prompts' lengths say about the times to first token, and how
  /// much of them the server had seen.
  List<String> _promptNotes() {
    final known = prefills.where((p) => p.promptKnown);
    final all = known.map((p) => p.promptTokens!).sum;
    final again = known.map((p) => p.repeatedTokens).sum;
    final whole = ttftByPrompt, fresh = ttftByNew;
    final reused = prefixReused;
    final missed = rereads();
    String line(TtftFit f) =>
        'after about ${msLabel(f.base)} and ${msLabel(f.perToken * 1000)} per '
        '1k';
    String r2(TtftFit f) => 'R² ${f.r2.toStringAsFixed(2)}';
    return [
      if (again > 0.05 * all)
        '${(again / all * 100).round()}% of the prompt tokens are the '
            'conversation\'s last prompt again',
      if (reused)
        'a first token comes ${line(fresh!)} tokens the turn adds (${r2(fresh)}; '
            '${whole!.r2.toStringAsFixed(2)} by the whole prompt): what came '
            'before seems to be kept, as by a prefix cache'
      else if (whole != null && whole.r2 > 0.5 && whole.perToken > 0)
        'a first token comes ${line(whole)} prompt tokens (${r2(whole)})',
      if (missed.length >= 3)
        '${missed.length} later turns took about as long as reading their '
            'whole prompt again would: ${missed.take(4).map((p) => p.request.id).join(', ')}'
            '${missed.length > 4 ? '…' : ''}',
    ];
  }

  /// Whether times to first token follow what each turn adds to its
  /// conversation, rather than its whole prompt.
  late final bool prefixReused = () {
    final whole = ttftByPrompt, fresh = ttftByNew;
    return whole != null &&
        fresh != null &&
        fresh.perToken > 0 &&
        fresh.r2 > 0.5 &&
        fresh.r2 > whole.r2 + 0.1;
  }();

  /// With the conversations' prompts kept ([prefixReused]), the later turns
  /// whose first token took about what reading the whole prompt would, the
  /// slowest first.
  List<PrefillCost> rereads() {
    if (!prefixReused) return const [];
    final fit = ttftByNew!;
    return [
      for (final p in prefills.skip(_opening))
        if (p.repeatedTokens > 0 && p.request.first != null)
          if ((
                (p.request.waited - p.request.sent).toDouble(),
                fit.base + fit.perToken * p.newTokens!,
                fit.base + fit.perToken * p.promptTokens!,
              )
              case (final took, final kept, final read)
              // Far enough apart to tell one from the other.
              when read > 1.3 * kept && took > 0.4 * kept + 0.6 * read)
            p,
    ].sortedBy<num>((p) => p.request.sent - p.request.waited);
  }

  /// Times to first token by the prompt's length, and by what of it is new
  /// to the conversation.
  late final TtftFit? ttftByPrompt = _ttftBy((p) => p.promptTokens);
  late final TtftFit? ttftByNew = _ttftBy((p) => p.newTokens);

  /// The line through the times to first token by how many [tokens] each is
  /// put down to, in µs, the run's opening left out. Through their medians
  /// (Theil and Sen's), so that the few that waited for something else don't
  /// bend it; [TtftFit.r2] is of their ranks for the same reason. Null with
  /// too few to fit.
  TtftFit? _ttftBy(int? Function(PrefillCost) tokens) {
    var points = [
      for (final p in prefills.skip(_opening))
        if (p.promptKnown && p.request.first != null)
          (
            tokens(p)!.toDouble(),
            (p.request.first! - p.request.sent).toDouble(),
          ),
    ];
    if (points.length < 8) return null;
    // Every pair is looked at: some 500 say as much as thousands.
    final every = (points.length / 500).ceil();
    if (every > 1) {
      points = [for (var i = 0; i < points.length; i += every) points[i]];
    }
    final slopes = <double>[
      for (final (i, (x, y)) in points.indexed)
        for (final (x2, y2) in points.skip(i + 1))
          if (x != x2) (y2 - y) / (x2 - x),
    ]..sort();
    if (slopes.isEmpty) return null;
    final slope = quantileCont(slopes, 0.5);
    return (
      base: quantileCont(
        [for (final (x, y) in points) y - slope * x]..sort(),
        0.5,
      ),
      perToken: slope,
      r2: _rankR2(points),
    );
  }

  static double _rankR2(List<(double, double)> points) {
    List<double> ranks(List<double> of) {
      final sorted = [...of]..sort();
      return [
        for (final v in of) (lowerBound(sorted, v) + sorted.lastIndexOf(v)) / 2,
      ];
    }

    final xs = ranks([for (final (x, _) in points) x]);
    final ys = ranks([for (final (_, y) in points) y]);
    final middle = (points.length - 1) / 2;
    var xy = 0.0, xx = 0.0, yy = 0.0;
    for (var i = 0; i < points.length; i++) {
      xy += (xs[i] - middle) * (ys[i] - middle);
      xx += (xs[i] - middle) * (xs[i] - middle);
      yy += (ys[i] - middle) * (ys[i] - middle);
    }
    return xx == 0 || yy == 0 ? 0 : xy * xy / (xx * yy);
  }

  // --- Chips

  /// Each device's readings over the run.
  late final List<ChipUse> chips = [
    for (final of
        in trace.chips
            .groupListsBy((c) => c.reading.device)
            .values
            .sorted((a, b) => a.first.reading.device - b.first.reading.device))
      ChipUse([for (final c in of) c], dips),
  ];

  List<String> _chipNotes() {
    final utils = chips.map((c) => c.util).nonNulls;
    return [
      for (final c in chips)
        if (c.samples >= 3) ...[
          if (c.util case final u? when u < 60)
            '${c.label}: ${u.round()}% busy on average',
          if ((c.powerMax, c.powerLimit) case (final p?, final l?)
              when l > 0 && p >= 0.95 * l)
            '${c.label}: reached ${p.round()} W of its ${l.round()} W limit',
          if ((c.clockMin, c.clockMax) case (final lo?, final hi?)
              when lo < 0.8 * hi)
            '${c.label}: its clock went between $lo and $hi MHz',
          if (c.temperatureMax case final t? when t >= 85)
            '${c.label}: reached $t °C',
          if ((c.utilInDips, c.util) case (final d?, final u?)
              when (d - u).abs() >= 10)
            '${c.label}: ${d.round()}% busy during the dips, ${u.round()}% '
                'over the run',
        ],
      if (utils.length > 1 && utils.max - utils.min > 15)
        'chips are unevenly busy: ${utils.min.round()}% to '
            '${utils.max.round()}% on average',
    ];
  }

  // --- Closer looks

  /// The run between [from] and [to], every [every] µs.
  List<({int at, double tps, int decoding, int waiting, double? step})>
  timeline(int from, int to, int every) => [
    for (var t = from; t < to; t += every)
      () {
        final gaps = _gaps.where((g) => g.to > t && g.to <= t + every);
        return (
          at: t,
          tps: _arrived(t, t + every) * 1e6 / every,
          decoding: decodingAt(t + every ~/ 2),
          waiting: waitingAt(t + every ~/ 2),
          step: gaps.isEmpty
              ? null
              : gaps.map((g) => g.to - g.from).sum / gaps.length,
        );
      }(),
  ];

  /// [r]'s longest gaps between tokens, and what went on meanwhile.
  List<({int at, int length, int token, String meanwhile})> longestGaps(
    TraceRequest r, {
    int most = 5,
  }) => [
    for (final g
        in _gaps
            .where((g) => g.request == r)
            .sorted((a, b) => (b.to - b.from) - (a.to - a.from))
            .take(most))
      (
        at: g.from,
        length: g.to - g.from,
        token: g.index,
        meanwhile: () {
          final waiting = [
            for (final o in requests)
              if (o != r && o.sent < g.to && o.waited > g.from) o.id,
          ];
          if (waiting.isNotEmpty) return 'prefill of ${waiting.join(', ')}';
          final pause = pauses.firstWhereOrNull(
            (p) => p.from < g.to && g.from < p.to,
          );
          return pause == null
              ? 'nothing seen'
              : pause.late
              ? 'nothing arrived from anyone, then all at once'
              : 'nothing came from anyone';
        }(),
      ),
  ];

  /// How fast [r] decoded, in tokens/s; null with under 10 tokens.
  static double? decodeRate(TraceRequest r) =>
      r.tokens.length < 10 || r.last! <= r.first!
      ? null
      : (r.tokens.length - 1) * 1e6 / (r.last! - r.first!);

  // --- For scripts

  Map<String, Object?> toJson() => {
    'duration_s': duration / 1e6,
    'concurrency': concurrency,
    'requests': requests.length,
    'finished': requests.where((r) => r.ended).length,
    'tokens': tokens,
    'tokens_per_second': tps,
    // No token, no step.
    'full_speed_tokens_per_second': tokens == 0 ? null : fullSpeed,
    'slot_time': slots.toJson(),
    'step_ms': tokens == 0
        ? null
        : {
            'best': bestStep / 1000,
            'per_second': [for (final s in _second) s / 1000],
            'usual_batch': usualBatch,
            'by_batch': [
              for (final b in stepByBatch)
                {'batch': b.batch, 'gaps': b.gaps, 'p50': b.step / 1000},
            ],
          },
    'ttft_ms': _quantiles(ttfts),
    'itl_ms': _quantiles(itls),
    'problems': [for (final p in problems) p.toJson()],
    'dips': [for (final d in dips) d.toJson()],
    'prefills': [
      for (final p in prefills)
        {
          'request': p.request.id,
          'at_s': p.request.sent / 1e6,
          'ttft_ms': p.request.first == null
              ? null
              : (p.request.first! - p.request.sent) / 1e3,
          'prompt_tokens': p.promptKnown ? p.promptTokens : null,
          'prompt_tokens_about': p.promptTokens,
          'prompt_tokens_repeated': p.repeatedTokens,
          'others_step_ms': p.step == null ? null : p.step! / 1e3,
          'others_lost_tokens': p.lostTokens,
        },
    ],
    'late_deliveries': [
      for (final p in latePauses)
        {
          'at_s': p.from / 1e6,
          'ms': (p.to - p.from) / 1e3,
          'caught_up': p.caughtUp,
        },
    ],
    'chips': [for (final c in chips) c.toJson()],
    'notes': notes,
  };

  static Map<String, double>? _quantiles(List<double> us) => us.isEmpty
      ? null
      : {
          for (final (name, q) in const [
            ('p50', 0.5), ('p90', 0.9), ('p99', 0.99), ('max', 1.0), //
          ])
            name: quantileCont(us, q) / 1000,
        };

  static String _seconds(int us) => '${(us / 1e6).toStringAsFixed(1)} s';
}

class _Gap {
  _Gap(this.request, this.index, this.from, this.to, {required this.alone});

  final TraceRequest request;
  final int index;
  final int from;
  final int to;

  /// Nobody waited for a first token meanwhile.
  final bool alone;

  /// A pause that wasn't caught up is in it.
  bool paused = false;
}

/// A device over a run, from its zml-smi samples.
class ChipUse {
  ChipUse(List<({int at, ChipReading reading})> of, List<Dip> dips)
    : device = of.first.reading.device,
      name = of.first.reading.name ?? of.first.reading.kind,
      samples = of.length,
      util = _mean([for (final c in of) c.reading.utilPercent]),
      utilInDips = _mean([
        for (final c in of)
          if (dips.any((d) => d.from <= c.at && c.at <= d.to))
            c.reading.utilPercent,
      ], least: 5),
      powerAvg = _mean([for (final c in of) c.reading.powerW]),
      powerMax = _max([for (final c in of) c.reading.powerW]),
      powerLimit = _max([for (final c in of) c.reading.powerLimitW]),
      temperatureMax = [for (final c in of) ?c.reading.temperatureC].maxOrNull,
      clockMin = [for (final c in of) ?c.reading.clockGraphicsMhz].minOrNull,
      clockMax = [for (final c in of) ?c.reading.clockGraphicsMhz].maxOrNull;

  final int device;
  final String name;
  final int samples;
  final double? util;
  final double? utilInDips;
  final double? powerAvg;
  final double? powerMax;
  final double? powerLimit;
  final int? temperatureMax;
  final int? clockMin;
  final int? clockMax;

  String get label => 'chip $device ($name)';

  static double? _mean(List<num?> values, {int least = 1}) {
    final known = values.nonNulls.toList();
    return known.length < least ? null : known.sum / known.length;
  }

  static double? _max(List<num?> values) =>
      values.nonNulls.map((v) => v.toDouble()).maxOrNull;

  Map<String, Object?> toJson() => {
    'device': device,
    'name': name,
    'samples': samples,
    'util_percent': util,
    'util_percent_in_dips': utilInDips,
    'power_w': powerAvg,
    'power_max_w': powerMax,
    'power_limit_w': powerLimit,
    'temperature_max_c': temperatureMax,
    'clock_min_mhz': clockMin,
    'clock_max_mhz': clockMax,
  };
}

/// The period in µs [times] keep to over a run [duration] long, whatever
/// multiples of it are between them; null when they keep to none.
///
/// Rayleigh's test over the periods from 65 ms to 1.3 s: as points on a
/// circle one period around, times on a beat bunch up. Many periods are
/// tried, so the bunching has to be more than chance gives among that many.
double? steadyPeriod(List<int> times, int duration) {
  final n = times.length;
  if (n < 8) return null;
  const lowest = 0.75e-6, highest = 15e-6; // per µs
  final step = 1 / (8 * duration);

  /// The frequency between [from] and [to] they bunch up most at, and how
  /// much: 1 when all are on the beat.
  ({double at, double bunching}) search(double from, double to) {
    var best = (at: from, bunching: 0.0);
    for (var f = from; f <= to; f += step) {
      var c = 0.0, s = 0.0;
      for (final t in times) {
        final angle = 2 * math.pi * f * t;
        c += math.cos(angle);
        s += math.sin(angle);
      }
      final r = (c * c + s * s) / (n * n);
      if (r > best.bunching) best = (at: f, bunching: r);
    }
    return best;
  }

  final best = search(lowest, highest);
  // The odds that chance does as well at any of them: under 1 in 1000.
  final tried = duration * (highest - lowest);
  if (n * best.bunching < math.log(tried / 0.001) || best.bunching < 0.5) {
    return null;
  }
  // Times on a beat are on its half and its third too, and noise can favor
  // those: the longest that does about as well is the beat.
  for (var k = 6; k > 1; k--) {
    final f = best.at / k;
    if (f < lowest) continue;
    final longer = search(f - 2 * step, f + 2 * step);
    if (longer.bunching >= 0.7 * best.bunching) return 1 / longer.at;
  }
  return 1 / best.at;
}
