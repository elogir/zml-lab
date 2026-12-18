/// What `zml-lab analyze` prints: an analysis as text short enough to read
/// whole, and closer looks at a moment, a request or the slowest ones.
library;

import 'dart:math' as math;

import 'package:collection/collection.dart';

import '../features/perf/domain/perf_stats.dart' show quantileCont;
import '../features/perf/domain/run_analysis.dart';
import '../features/perf/domain/run_trace.dart';
import '../models/run_meta.dart';
import 'cli_error.dart';
import 'term/style.dart';
import 'term/table.dart';

String _pct(double share) => '${(share * 100).toStringAsFixed(1)}%';
String _s(int us, [int digits = 1]) =>
    '${(us / 1e6).toStringAsFixed(digits)} s';

/// [share] as a bar, a whole one for all of the slots' time.
String _bar(double share) => '█' * (share * 40).round();

/// Where the slots' time went, most of it first but for the decoding.
List<(String, double)> _slotLines(RunAnalysis a) => [
  ('decoding, at the best step (${msLabel(a.bestStep)})', a.slots.decoding),
  ...[
    ('steps longer than that, nothing else going on', a.slots.growth),
    ("steps stretched by others' prefills", a.slots.prefills),
    ('stalls with nobody waiting', a.slots.pauses),
    ('waiting for a first token', a.slots.waiting),
    ('no request, or past its last token', a.slots.idle),
  ].sortedBy<num>((l) => -l.$2).where((l) => l.$2 >= 0.0005),
];

/// The run's name and settings, from its meta.json.
List<String> analysisTitle(RunAnalysis a, String name, TermStyle s) {
  final p = a.params;
  String of(String path) => runMetaField(a.meta, path);
  final url = Uri.tryParse(
    '${(a.meta['target'] as Map<Object?, Object?>?)?['url'] ?? ''}',
  );
  final server = [
    if (of('server.version').isNotEmpty) of('server.version'),
    if (of('server.commit').isNotEmpty) '@ ${of('server.commit')}',
  ].join(' ');
  return [
    s.bold(name),
    s.dim(
      [
        if (url != null && url.host.isNotEmpty) '${url.host}:${url.port}',
        if (of('model.name').isNotEmpty) of('model.name'),
        if (of('hardware.description').isEmpty)
          'unknown hardware'
        else
          of('hardware.description'),
        if (server.isNotEmpty) server,
        'c=${a.concurrency}',
        '${(a.duration / 1e6).round()} s',
        if (p['prompts'] != null) '${p['prompts']} prompts',
        if (p['turns'] != null) 'turns ${p['turns']}',
        if (p['max_completion_tokens'] != null)
          'max ${p['max_completion_tokens']} tok',
        if (p['ignore_eos'] == true) 'ignore EOS',
      ].join(' · '),
    ),
    if (of('notes').isNotEmpty) of('notes'),
  ];
}

/// The analysis: what the run got, where the time went, what cost it, the
/// worst dips. [run] is how the command line named it, for the hints.
List<String> analysisText(
  RunAnalysis a, {
  required String name,
  required String run,
  int? width,
  TermStyle style = TermStyle.plain,
}) {
  final s = style;
  final wide = width ?? 110;
  final worst = a.dips.sortedBy<num>((d) => -d.lostTokens);
  final lost = a.dips.map((d) => d.share).sum;
  final prefillDips = a.dips.where((d) => d.prefilling.isNotEmpty).length;
  final quoted = run.contains(' ') ? '"$run"' : run;
  final problems = [
    for (final (i, p) in a.problems.indexed) ...[
      '${i + 1}. ${p.title}'
          '${p.share == null ? '' : ': ${s.red(_pct(p.share!))} of throughput'}',
      for (final e in p.evidence)
        ..._wrap(e, wide - 3).map((l) => '   ${s.dim(l)}'),
    ],
  ];
  if (a.tokens == 0) {
    return [
      ...analysisTitle(a, name, s),
      '',
      s.red('No tokens came back.'),
      '',
      ...problems,
      '',
      s.dim(
        'Closer: zml-lab analyze $quoted --request ${a.requests.first.id}'
        '  |  --json',
      ),
    ];
  }
  return [
    ...analysisTitle(a, name, s),
    '',
    '${s.headline(a.tps.toStringAsFixed(0))} tok/s, '
        '${s.bold('${(a.tps / a.fullSpeed * 100).round()}%')} of the '
        '${a.fullSpeed.toStringAsFixed(0)} that ${a.concurrency} slots always '
        'decoding at the best step would give',
    [
      if (a.ttfts.isNotEmpty) 'first token ${_spread(a.ttfts)}',
      if (a.itls.isNotEmpty)
        'between tokens ${_spread(a.itls)}, ${msLabel(a.itls.last)} at most',
    ].join(s.dim('  ·  ')),
    '',
    s.bold("Where the slots' time went"),
    for (final (label, share) in _slotLines(a))
      '${_pct(share).padLeft(6)}  ${label.padRight(46)} '
              '${s.dim(_bar(share))}'
          .trimRight(),
    '',
    if (a.problems.isEmpty)
      'Nothing stands out.'
    else ...[
      s.bold('What cost it, the most first'),
      ...problems,
    ],
    if (worst.isNotEmpty) ...[
      '',
      '${s.bold('Dips')}  ${a.dips.length}, taking '
          '${_pct(lost)} of throughput; '
          '${prefillDips == a.dips.length ? 'all' : '$prefillDips'} while '
          'someone prefills. The worst:',
      ..._dipTable(a, worst.take(5), s),
    ],
    if (a.notes.isNotEmpty) ...[
      '',
      s.bold('Notes'),
      for (final n in a.notes)
        for (final (i, l) in _wrap(n, wide - 2).indexed)
          s.dim('${i == 0 ? '- ' : '  '}$l'),
    ],
    '',
    s.dim(
      [
        'Closer: zml-lab analyze $quoted',
        if (worst.isNotEmpty)
          '--at ${(worst.first.from / 1e6).toStringAsFixed(1)}',
        '--request ${(worst.firstOrNull?.prefilling.firstOrNull ?? a.requests.first).id}',
        '--slowest 5',
        '--json',
      ].join('  |  ').replaceFirst('  |  ', ' '),
    ),
  ];
}

String _spread(List<double> us) =>
    '${msLabel(quantileCont(us, 0.5))} p50, ${msLabel(quantileCont(us, 0.99))} '
    'p99';

List<String> _dipTable(RunAnalysis a, Iterable<Dip> dips, TermStyle s) =>
    termTable(
      const [
        TermColumn('at', right: true),
        TermColumn('for', right: true),
        TermColumn('tok/s', right: true),
        TermColumn('lost', right: true),
        TermColumn('meanwhile'),
      ],
      [
        for (final d in dips)
          [
            _s(d.from),
            msLabel(d.to - d.from),
            '${d.usualTps.round()} → ${d.tps.round()}',
            '${d.lostTokens.round()} tok',
            d.prefilling.isEmpty
                ? 'nobody waiting'
                : [
                    for (final r in d.prefilling.take(2)) _prefill(a, r),
                    if (d.prefilling.length > 2)
                      '${d.prefilling.length - 2} more',
                  ].join(', '),
          ],
      ],
      style: s,
    );

/// `prefill of wNBG8Gp_51-7 (4.5k prompt)`.
String _prefill(RunAnalysis a, TraceRequest r) {
  final cost = a.prefills.firstWhere((p) => p.request == r);
  return 'prefill of ${r.id} (${cost.promptLabel} prompt)';
}

/// The run around [at] seconds: the whole dip when there's one there, else
/// half a second to either side.
List<String> momentText(
  RunAnalysis a,
  double at, {
  TermStyle style = TermStyle.plain,
}) {
  final s = style;
  final t = (at * 1e6).round();
  if (t < 0 || t > a.duration) {
    throw CliError('--at $at: the run goes from 0 to ${_s(a.duration)}');
  }
  final dip = a.dips
      .where((d) => t >= d.from - 500000 && t <= d.to + 500000)
      .sortedBy<num>((d) => math.max(d.from - t, t - d.to))
      .firstOrNull;
  final from = math.max(0, (dip?.from ?? t - 300000) - 200000);
  final to = math.min(a.duration, (dip?.to ?? t + 300000) + 200000);
  // Some twenty rows, each long enough for a few steps.
  final every = [(to - from) / 20, 4 * a.stepAt(t), 10000].reduce(math.max);
  final step = (every / 10000).ceil() * 10000;

  final happened = <(int, String)>[
    for (final r in a.requests) ...[
      if (r.sent >= from && r.sent <= to)
        (r.sent, '${r.id} sent: turn ${r.turn}, ${_promptOf(a, r)} prompt'),
      if (r.first case final f? when f >= from && f <= to)
        (f, '${r.id} first token, after ${msLabel(f - r.sent)}'),
      if (r.ended && r.over >= from && r.over <= to)
        (
          r.over,
          r.failed
              ? '${r.id} failed: ${r.error}'
              : '${r.id} done, ${r.tokens.length} tokens',
        ),
    ],
    for (final p in a.pauses)
      if (p.from >= from && p.from <= to)
        (
          p.from,
          'nothing arrives for ${msLabel(p.to - p.from)}, then '
              '${p.late ? '${(p.caughtUp * 100).round()}% of what was missing at once' : 'on as usual'}',
        ),
  ]..sort((a, b) => a.$1 - b.$1);
  final usual = a.stepAt(t);
  final chips = [
    for (final c in a.trace.chips)
      if (c.at >= from && c.at <= to) c,
  ];
  return [
    dip == null
        ? '${_s(from, 2)} to ${_s(to, 2)}: no dip here, those decoding kept '
              'their step'
        : '${s.bold('Dip at ${_s(dip.from, 2)}')}, ${msLabel(dip.to - dip.from)}: '
              '${dip.usualTps.round()} → ${dip.tps.round()} tok/s, '
              '${dip.lostTokens.round()} tokens lost',
    s.dim('usual step ${msLabel(usual)}'),
    '',
    ...termTable(
      [
        const TermColumn('from', right: true),
        TermColumn('tok/s', right: true, paint: s.green),
        const TermColumn('step', right: true),
        const TermColumn('decoding', right: true),
        const TermColumn('waiting', right: true),
      ],
      [
        for (final row in a.timeline(from, to, step))
          [
            _s(row.at, 2),
            '${row.tps.round()}',
            switch (row.step) {
              null => '–',
              final v when v > 1.6 * usual => s.red(msLabel(v)),
              final v => msLabel(v),
            },
            '${row.decoding}',
            '${row.waiting}',
          ],
      ],
      style: s,
    ),
    if (happened.isNotEmpty) ...[
      '',
      for (final (t, what) in happened) '${_s(t, 3).padLeft(10)}  $what',
    ],
    if (chips.isNotEmpty) ...[
      '',
      for (final c in chips)
        s.dim(
          '${_s(c.at, 3).padLeft(10)}  chip ${c.reading.device}: '
          '${[if (c.reading.utilPercent != null) '${c.reading.utilPercent}% busy', if (c.reading.powerW != null) '${c.reading.powerW!.round()} W', if (c.reading.clockGraphicsMhz != null) '${c.reading.clockGraphicsMhz} MHz'].join(', ')}',
        ),
    ],
  ];
}

String _promptOf(RunAnalysis a, TraceRequest r) =>
    a.prefills.firstWhere((p) => p.request == r).promptLabel;

/// The life of the request called [id].
List<String> requestText(
  RunAnalysis a,
  String id, {
  TermStyle style = TermStyle.plain,
}) {
  final s = style;
  final r = a.requests.firstWhereOrNull((r) => r.id == id);
  if (r == null) {
    final like = [
      for (final r in a.requests)
        if (r.id.toLowerCase().contains(id.toLowerCase())) r.id,
    ];
    throw CliError(
      'no request is called "$id"'
      '${like.isEmpty ? ': --slowest 5 and --json name some' : '; there is ${like.take(8).join(', ')}'}',
    );
  }
  final cost = a.prefills.firstWhere((p) => p.request == r);
  final rate = RunAnalysis.decodeRate(r);
  // The instant before: without itself.
  final decoding = a.decodingAt(r.sent);
  final waiting = a.waitingAt(r.sent) - 1;
  return [
    s.bold(r.id),
    'sent at ${_s(r.sent, 2)}, turn ${r.turn}, ${cost.promptLabel} tokens of '
        'prompt, with $decoding decoding and $waiting waiting',
    r.first == null
        ? 'no token came'
        : 'first token after ${s.bold(msLabel(r.first! - r.sent))}, '
              '${_rank(a.ttfts, (r.first! - r.sent).toDouble())}',
    if (cost.step != null)
      'meanwhile the others\' step was ${msLabel(cost.step!)} for '
          '${msLabel(a.stepAt(r.sent))} as usual: '
          '${cost.lostTokens.round()} tokens lost',
    if (rate != null)
      '${r.tokens.length} tokens at ${s.bold(rate.toStringAsFixed(0))} tok/s, '
          '${(1e6 / a.bestStep).toStringAsFixed(0)} at the best step',
    r.failed
        ? s.red('failed at ${_s(r.over, 2)}: ${r.error}')
        : r.ended
        ? 'done at ${_s(r.over, 2)}, ${_s(r.over - r.sent)} after it was sent'
        : "cut off by the run's end",
    if (r.tokens.length > 2) ...[
      '',
      s.bold('Its longest waits between tokens'),
      ...termTable(
        const [
          TermColumn('at', right: true),
          TermColumn('for', right: true),
          TermColumn('token', right: true),
          TermColumn('meanwhile'),
        ],
        [
          for (final g in a.longestGaps(r))
            [_s(g.at, 2), msLabel(g.length), '${g.token}', g.meanwhile],
        ],
        style: s,
      ),
    ],
  ];
}

/// `slower than 93% of them`.
String _rank(List<double> sorted, double value) {
  final below = sorted.where((v) => v < value).length / sorted.length;
  return below >= 0.5
      ? 'slower than ${(below * 100).round()}% of them'
      : 'faster than ${((1 - below) * 100).round()}% of them';
}

/// The [most] requests that waited longest for a first token, and the [most]
/// that decoded slowest.
List<String> slowestText(
  RunAnalysis a,
  int most, {
  TermStyle style = TermStyle.plain,
}) {
  final s = style;
  final first = a.requests
      .where((r) => r.first != null)
      .sortedBy<num>((r) => r.sent - r.first!)
      .take(most);
  final decoding = a.requests
      .where((r) => RunAnalysis.decodeRate(r) != null)
      .sortedBy<num>((r) => RunAnalysis.decodeRate(r)!)
      .take(most);
  return [
    s.bold('Slowest first tokens'),
    ...termTable(
      const [
        TermColumn('request'),
        TermColumn('first token', right: true),
        TermColumn('prompt', right: true),
        TermColumn('turn', right: true),
        TermColumn('sent at', right: true),
        TermColumn('others waiting', right: true),
        TermColumn('others lost', right: true),
      ],
      [
        for (final r in first)
          [
            r.id,
            msLabel(r.first! - r.sent),
            _promptOf(a, r),
            '${r.turn}',
            _s(r.sent),
            '${a.requests.where((o) => o != r && o.sent < r.waited && o.waited > r.sent).length}',
            '${a.prefills.firstWhere((p) => p.request == r).lostTokens.round()} tok',
          ],
      ],
      style: s,
    ),
    '',
    s.bold('Slowest decoding'),
    ...termTable(
      const [
        TermColumn('request'),
        TermColumn('tok/s', right: true),
        TermColumn('tokens', right: true),
        TermColumn('prompt', right: true),
        TermColumn('turn', right: true),
        TermColumn('from', right: true),
        TermColumn('to', right: true),
      ],
      [
        for (final r in decoding)
          [
            r.id,
            RunAnalysis.decodeRate(r)!.toStringAsFixed(0),
            '${r.tokens.length}',
            _promptOf(a, r),
            '${r.turn}',
            _s(r.first!),
            _s(r.last!),
          ],
      ],
      style: s,
    ),
  ];
}

/// Run [b] against run [a], in the same terms. A [CliError] when one got no
/// tokens back, as there's nothing to compare.
List<String> comparedText(
  RunAnalysis a,
  RunAnalysis b, {
  required String nameA,
  required String nameB,
  int? width,
  TermStyle style = TermStyle.plain,
}) {
  for (final (run, name) in [(a, nameA), (b, nameB)]) {
    if (run.tokens == 0) {
      throw CliError(
        'no tokens came back in "$name", so there is nothing to compare: '
        'analyze it on its own to see why',
      );
    }
  }
  final s = style;
  final differ = differences(a, b);
  // Then neither is better, they are two points of a sweep.
  final sweep = a.concurrency != b.concurrency;
  double q(List<double> v, double at) => v.isEmpty ? 0 : quantileCont(v, at);
  double dipShare(RunAnalysis a) => a.dips.map((d) => d.share).sum;

  /// [lower] is better, higher, or (null) neither. [points] for shares,
  /// [count] for things there are few of.
  List<String> row(
    String label,
    double x,
    double y,
    String Function(double) show, {
    bool? lower = true,
    bool points = false,
    bool count = false,
  }) {
    final change = count
        ? x == y
              ? ''
              : '${y > x ? '+' : '−'}${(y - x).abs().round()}'
        : points
        ? '${y >= x ? '+' : '−'}${((y - x).abs() * 100).toStringAsFixed(1)} pt'
        : x == 0
        ? ''
        : '${y >= x ? '+' : '−'}${((y / x - 1).abs() * 100).toStringAsFixed(1)}%';
    final small = points ? (y - x).abs() < 0.002 : (y - x).abs() < 0.01 * x;
    return [
      label,
      show(x),
      show(y),
      change.isEmpty || lower == null || small || sweep || count
          ? s.dim(change)
          : (y < x) == lower
          ? s.green(change)
          : s.red(change),
    ];
  }

  String tps(double v) => '${v.round()} tok/s';
  String whole(double v) => '${v.round()}';
  int ended(RunAnalysis a) => a.requests.where((r) => r.ended).length;
  final later = [_laterTurns(a), _laterTurns(b)];
  final paired = pairedFirstTurns(a, b);
  return [
    '${s.bold(nameA)} ${s.dim('→')} ${s.bold(nameB)}',
    if (differ.isEmpty)
      s.dim('Same model and settings.')
    else
      ..._wrap(
        'Not like for like: ${differ.join('; ')}',
        width ?? 110,
      ).map(s.yellow),
    '',
    ...termTable(
      [
        const TermColumn(''),
        TermColumn(_cut(nameA), right: true),
        TermColumn(_cut(nameB), right: true),
        const TermColumn('change', right: true),
      ],
      [
        row('throughput', a.tps, b.tps, tps, lower: false),
        row(
          '  of what it could be',
          a.tps / a.fullSpeed,
          b.tps / b.fullSpeed,
          _pct,
          lower: false,
          points: true,
        ),
        row('best step', a.bestStep, b.bestStep, msLabel),
        row(
          'cost: step growth',
          a.slots.growth,
          b.slots.growth,
          _pct,
          points: true,
        ),
        row(
          "cost: others' prefills",
          a.slots.prefills,
          b.slots.prefills,
          _pct,
          points: true,
        ),
        row('cost: stalls', a.slots.pauses, b.slots.pauses, _pct, points: true),
        row(
          'cost: waiting',
          a.slots.waiting,
          b.slots.waiting,
          _pct,
          points: true,
        ),
        row('cost: idle slots', a.slots.idle, b.slots.idle, _pct, points: true),
        row(
          'dips',
          a.dips.length.toDouble(),
          b.dips.length.toDouble(),
          whole,
          count: true,
        ),
        row('  their cost', dipShare(a), dipShare(b), _pct, points: true),
        row(
          'late deliveries',
          a.latePauses.length.toDouble(),
          b.latePauses.length.toDouble(),
          whole,
          count: true,
        ),
        row('first token p50', q(a.ttfts, 0.5), q(b.ttfts, 0.5), msLabel),
        row('first token p99', q(a.ttfts, 0.99), q(b.ttfts, 0.99), msLabel),
        row('between tokens p50', q(a.itls, 0.5), q(b.itls, 0.5), msLabel),
        row('between tokens p99', q(a.itls, 0.99), q(b.itls, 0.99), msLabel),
        row('between tokens, longest', q(a.itls, 1), q(b.itls, 1), msLabel),
      ],
      style: s,
    ),
    for (final note in [
      ?_batchCost(a, b),
      if (math.min(ended(a), ended(b)) < 50)
        '${ended(a)} and ${ended(b)} finished requests: a p99 to a first '
            'token is little more than the slowest one.',
      if ((later[0] - later[1]).abs() > 0.05 * math.max(later[0], later[1]))
        'Requests past a conversation\'s first turn: ${later[0]} → ${later[1]}. '
            'Their prompts are longer, which counts against the run with more.',
    ]) ...['', ..._wrap(note, width ?? 110)],
    if (paired != null) ...[
      '',
      'The ${paired.count} prompts both answered first in a conversation, one '
          'by one: first token ${_times(paired.ttft)}, decoding '
          '${_times(paired.rate)} as fast.',
    ],
    for (final (name, x) in [(nameA, a), (nameB, b)]) ...[
      '',
      s.bold(_cut(name, 60)),
      if (x.problems.isEmpty) '  nothing stands out',
      for (final p in x.problems)
        '  ${p.share == null ? '     ' : _pct(p.share!).padLeft(5)}  ${p.title}',
    ],
  ];
}

String _times(double ratio) => '${ratio.toStringAsFixed(2)}×';

String _cut(String text, [int width = 24]) =>
    text.length > width ? '${text.substring(0, width - 1)}…' : text;

/// What keeps [a] and [b] from being compared like for like.
List<String> differences(RunAnalysis a, RunAnalysis b) {
  const params = {
    'concurrency': 'concurrency',
    'duration_s': 'seconds',
    'max_completion_tokens': 'max tokens',
    'ignore_eos': 'ignore EOS',
    'reasoning_effort': 'reasoning effort',
    'prompts': 'prompts',
    'turns': 'turns',
    'warmup': 'warm-up',
  };
  double reasoning(RunAnalysis a) {
    final all = a.requests.map((r) => r.answerChars + r.reasoningChars).sum;
    return all == 0 ? 0 : a.requests.map((r) => r.reasoningChars).sum / all;
  }

  final models = [
    for (final x in [a, b]) runMetaField(x.meta, 'model.name'),
  ];
  return [
    if (models[0] != models[1]) 'model ${models[0]} → ${models[1]}',
    for (final MapEntry(:key, value: label) in params.entries)
      if (a.params[key] != b.params[key])
        '$label ${a.params[key] ?? 'none'} → ${b.params[key] ?? 'none'}',
    if ((reasoning(a) - reasoning(b)).abs() > 0.3)
      '${_pct(reasoning(a))} → ${_pct(reasoning(b))} of the text is reasoning, '
          "which isn't sent back with the next turn",
  ];
}

int _laterTurns(RunAnalysis a) => a.requests.length - _firstTurns(a).length;

/// What a step costs by how many decode in it, from two runs that differ in
/// that: the line through their best steps. Null when they don't tell.
String? _batchCost(RunAnalysis a, RunAnalysis b) {
  final (few, many) = a.usualBatch < b.usualBatch ? (a, b) : (b, a);
  if (few.someoneAlwaysWaits || many.someoneAlwaysWaits) return null;
  if (many.usualBatch < 1.5 * few.usualBatch || few.usualBatch == 0) {
    return null;
  }
  final each =
      (many.bestStep - few.bestStep) / (many.usualBatch - few.usualBatch);
  final fixed = few.bestStep - each * few.usualBatch;
  if (each <= 0 || fixed <= 0) return null;
  return 'The best step is ${msLabel(few.bestStep)} with ${few.usualBatch} '
      'decoding and ${msLabel(many.bestStep)} with ${many.usualBatch}: on the '
      'line through both, ${msLabel(fixed)} whatever the batch and '
      '${(each / 1000).toStringAsFixed(2)} ms for each request in it.';
}

/// Each conversation's first request: the ones whose prompt doesn't depend
/// on what the server answered before.
Map<String, TraceRequest> _firstTurns(RunAnalysis a) {
  final first = <String, TraceRequest>{};
  for (final r in a.requests) {
    final had = first[r.conversation];
    if (had == null || r.turn < had.turn) first[r.conversation] = r;
  }
  return {for (final r in first.values) r.id: r};
}

/// [b] over [a], the median over the first turns both had; null with under 5.
({int count, double ttft, double rate})? pairedFirstTurns(
  RunAnalysis a,
  RunAnalysis b,
) {
  final before = _firstTurns(a), after = _firstTurns(b);
  final ttft = <double>[], rate = <double>[];
  for (final MapEntry(key: id, value: x) in before.entries) {
    final y = after[id];
    if (y == null || x.first == null || y.first == null) continue;
    // The same id is the same prompt only from the same dataset.
    if (x.promptTokens != null &&
        y.promptTokens != null &&
        runMetaField(a.meta, 'model.name') ==
            runMetaField(b.meta, 'model.name') &&
        x.promptTokens != y.promptTokens) {
      continue;
    }
    ttft.add((y.first! - y.sent) / (x.first! - x.sent));
    if ((RunAnalysis.decodeRate(x), RunAnalysis.decodeRate(y)) case (
      final r0?,
      final r1?,
    )) {
      rate.add(r1 / r0);
    }
  }
  if (ttft.length < 5 || rate.length < 5) return null;
  return (
    count: ttft.length,
    ttft: quantileCont(ttft..sort(), 0.5),
    rate: quantileCont(rate..sort(), 0.5),
  );
}

/// [text] over as many lines as it takes at [width], broken between words.
List<String> _wrap(String text, int width) {
  final lines = <String>[''];
  // Runs of spaces are alignment: kept, as part of the word before.
  for (final word in RegExp(r'\S+\s*').allMatches(text).map((m) => m[0]!)) {
    if (lines.last.isNotEmpty &&
        lines.last.length + word.trimRight().length > width) {
      lines.add(word);
    } else {
      lines.last += word;
    }
  }
  return [for (final l in lines) l.trimRight()];
}
