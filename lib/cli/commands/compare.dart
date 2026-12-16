import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../features/saved_benchmarks/domain/saved_entry.dart';
import '../../features/saved_benchmarks/presentation/compare_view.dart';
import '../cli_error.dart';
import '../output.dart';
import '../picture.dart';
import '../runs.dart';
import '../term/chart.dart';
import '../term/style.dart';
import '../term/table.dart';

/// `zml-lab compare`: runs side by side, as the app's Compare.
class CompareCommand extends Command<int> {
  CompareCommand(this._container) {
    addPictureOptions(argParser);
    argParser
      ..addFlag(
        'markdown',
        negatable: false,
        help: 'Print the table as Markdown, to paste.',
      )
      ..addFlag('json', negatable: false, help: 'For scripts.');
  }

  final ProviderContainer _container;

  @override
  String get name => 'compare';

  @override
  List<String> get aliases => const ['diff'];

  @override
  String get description =>
      'Compare runs side by side: what differs in their setup, and their '
      'results against the first one.\n\n'
      'Each <run> is a number from zml-lab ls (1 is the newest, u1 the last '
      'one not saved), a name or a part of one (quoted if it has spaces), or '
      'the path of a .jsonl.gz file. The charts take up to $maxCompared runs; the table any number.';

  @override
  String get summary => 'Compare runs side by side.';

  @override
  String get invocation => 'zml-lab compare <run> <run>… [options]';

  @override
  Future<int> run() async {
    final args = argResults!;
    if (args.rest.length < 2) usageException('Which runs? At least two.');
    final saved = await savedRuns(_container);
    final runs = withDistinctNames([
      for (final what in args.rest) await findRun(what, saved),
    ]);
    if ({for (final r in runs) r.kind}.length > 1) {
      throw const CliError(
        "perf reports and chat benchmarks don't measure the same things: "
        'compare one kind at a time',
      );
    }

    final drawable = runs.length <= maxCompared;
    if (args.option('png') != null && !drawable) {
      throw CliError(
        'the picture takes up to $maxCompared runs, not ${runs.length}',
      );
    }
    Future<Uint8List> draw(AppColors colors, int? pixels) =>
        comparePicture(runs, colors: colors, pixels: pixels);
    await writePicture(args, _container, draw);

    if (args.flag('json')) {
      stdout.writeln(
        const JsonEncoder.withIndent('  ').convert(compareJson(runs)),
      );
    } else if (args.flag('markdown')) {
      stdout.writeln(compareMarkdown(runs, 0));
    } else if (!drawable || !await showPicture(args, _container, draw)) {
      compareText(
        runs,
        width: columnsOf(stdout),
        style: TermStyle.of(stdout),
      ).forEach(stdout.writeln);
      if (!drawable && !args.flag('text') && stderr.hasTerminal) {
        stderr.writeln(
          TermStyle.of(stderr).dim(
            'Up to $maxCompared runs show as the app has them, with all its charts.',
          ),
        );
      }
    }
    return 0;
  }
}

/// The comparison for scripts: each run's setup and results, with the
/// change from the first run where there's a better direction.
List<Map<String, Object?>> compareJson(List<SavedEntry> runs) {
  String key(String label) => label.toLowerCase().replaceAll(' ', '_');
  final facts = compareFacts(runs), measures = compareMeasures(runs);
  return [
    for (final (i, r) in runs.indexed)
      {
        'name': r.name,
        'id': r.id,
        'setup': {for (final f in facts) key(f.label): f.text(r)},
        'results': {
          for (final m in measures)
            key(m.label): {
              'value': m.value(r),
              if (m.unit.isNotEmpty) 'unit': m.unit,
              'change_percent': ?m.change(r, runs.first, isBase: i == 0),
            },
        },
      },
  ];
}

/// The comparison as text: what all [runs] share in a line, what differs and
/// the results in a table, a column per run. Runs that don't fit in [width]
/// go in further tables, each starting with the first run again: it's what
/// the others are measured against.
List<String> compareText(
  List<SavedEntry> runs, {
  int? width,
  TermStyle style = TermStyle.plain,
}) {
  final shared = <String>[];
  final differing = <CompareFact>[];
  for (final fact in compareFacts(runs)) {
    final texts = {for (final r in runs) fact.text(r)};
    texts.length == 1
        ? shared.add('${fact.label.toLowerCase()} ${texts.single}')
        : differing.add(fact);
  }
  final measures = compareMeasures(runs);

  // Each run's column, the first without changes to show.
  final rows = <(String label, List<String> cells)>[
    for (final fact in differing)
      (
        fact.label.toLowerCase(),
        [for (final r in runs) _cut(fact.text(r), _widest)],
      ),
    for (final m in measures)
      (
        m.unit.isEmpty
            ? m.label.toLowerCase()
            : '${m.label.toLowerCase()} (${m.unit})',
        [
          for (final (i, r) in runs.indexed)
            _result(m, r, runs.first, isBase: i == 0, style: style),
        ],
      ),
  ];
  final names = [for (final r in runs) _cut(r.name, _widest)];
  final columns = [
    for (final (i, name) in names.indexed)
      [
        termWidth(name),
        for (final (_, cells) in rows) termWidth(cells[i]),
      ].reduce(math.max),
  ];
  final labels = rows.map((r) => r.$1.length).fold(0, math.max);

  // Which runs go in which table.
  final tables = <List<int>>[
    [0],
  ];
  var taken = labels + 2 + columns[0];
  for (var i = 1; i < runs.length; i++) {
    if (width != null &&
        tables.last.length > 1 &&
        taken + 2 + columns[i] > width) {
      tables.add([0]);
      taken = labels + 2 + columns[0];
    }
    tables.last.add(i);
    taken += 2 + columns[i];
  }

  return [
    if (shared.isNotEmpty) ...[
      ..._wrap(
        ['Same in all: ${shared.first}', ...shared.skip(1)],
        ' · ',
        width,
      ).map(style.dim),
      '',
    ],
    for (final (n, table) in tables.indexed) ...[
      if (n > 0) '',
      ...termTable(
        [
          const TermColumn(''),
          for (final i in table)
            TermColumn(style.run(i, names[i], bold: true), right: true),
        ],
        [
          for (final (label, cells) in rows)
            [label, for (final i in table) cells[i]],
        ],
        style: style,
        // Painted already, in the colors of the chart's lines.
        header: (s) => s,
      ),
    ],
    // Without colors nobody could tell the lines apart.
    if (style.color) ..._throughput(runs, names, width, style),
  ];
}

/// The runs' throughput over time, a line each.
List<String> _throughput(
  List<SavedEntry> runs,
  List<String> names,
  int? width,
  TermStyle style,
) {
  final lines = <TermLine>[
    for (final (i, r) in runs.indexed)
      (
        points: switch (r) {
          PerfEntry(:final report) => [
            for (final s in report.series) (s.elapsedMs / 1000, s.tps),
          ],
          ChatEntry(:final benchmark) => [
            for (final s in benchmark.samples) (s.elapsedMs / 1000, s.tps),
          ],
        },
        paint: (s) => style.run(i, s),
      ),
  ];
  if (lines.every((l) => l.points.length < 2)) return const [];
  return [
    '',
    ..._wrap(
      [
        '${style.bold('Throughput')} ${style.dim('tok/s')}',
        for (final (i, n) in names.indexed) style.run(i, '━ $n'),
      ],
      '  ',
      width,
    ),
    ...termLines(
      lines,
      width: math.min(width ?? 100, 130),
      height: 12,
      xLabel: secondsLabel,
      style: style,
    ),
  ];
}

/// Model names are long, and only there to tell the runs apart.
const _widest = 24;

String _cut(String text, int width) {
  final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return line.length > width ? '${line.substring(0, width - 1)}…' : line;
}

String _result(
  CompareMeasure m,
  SavedEntry run,
  SavedEntry base, {
  required bool isBase,
  required TermStyle style,
}) {
  final v = m.value(run);
  final number = v == null ? '–' : v.toStringAsFixed(m.digits);
  if (isBase || m.better == null) return number;
  final change = m.change(run, base, isBase: false);
  // Under one another, whatever their lengths.
  final shown = (change == null ? '' : signedPercent(change)).padLeft(8);
  return '$number${switch (change == null ? null : m.improves(change)) {
    true => style.green(shown),
    false => style.red(shown),
    null => style.dim(shown),
  }}';
}

/// [parts] with [between] them, over as many lines as it takes at [width].
List<String> _wrap(List<String> parts, String between, int? width) {
  if (width == null) return [parts.join(between)];
  final lines = <String>[''];
  for (final part in parts) {
    final joined = lines.last.isEmpty ? part : '${lines.last}$between$part';
    if (termWidth(joined) > width && lines.last.isNotEmpty) {
      lines.add(part);
    } else {
      lines.last = joined;
    }
  }
  return lines;
}
