import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:args/args.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../core/util/format.dart';
import '../features/perf/domain/report_text.dart';
import '../features/perf/presentation/perf_report_view.dart' show formatStat;
import '../features/saved_benchmarks/domain/saved_entry.dart';
import '../features/saved_benchmarks/domain/saved_files.dart';
import '../models/perf_report.dart';
import '../models/run_meta.dart';
import '../models/saved_benchmark.dart';
import 'cli_error.dart';
import 'picture.dart';
import 'term/chart.dart';
import 'term/kitty.dart';
import 'term/style.dart';
import 'term/table.dart';

/// The options of every command that has a picture to show.
void addPictureOptions(ArgParser parser) => parser
  ..addOption(
    'png',
    valueHelp: 'file',
    help: 'Write it as the app shows it, as a picture.',
  )
  ..addOption(
    'theme',
    allowed: ['dark', 'light'],
    help: "The picture's colors (the app's, unless given).",
  )
  ..addFlag(
    'text',
    negatable: false,
    help: 'Print text even where the terminal can show the picture.',
  );

/// Draws a command's picture, [pixels] wide (its own choice when null).
typedef DrawPicture = Future<Uint8List> Function(AppColors colors, int? pixels);

/// Writes the --png file, if [args] ask for one.
Future<void> writePicture(
  ArgResults args,
  ProviderContainer container,
  DrawPicture draw,
) async {
  final file = args.option('png');
  if (file == null) return;
  final png = await draw(_colors(args, container), null);
  await writeFile(file, (f) => f.writeAsBytes(png));
  stderr.writeln('Wrote $file');
}

/// Shows the picture in the terminal. False when it can't, or [args] ask for
/// text: then that's what to print.
Future<bool> showPicture(
  ArgResults args,
  ProviderContainer container,
  DrawPicture draw,
) async {
  if (args.flag('text')) return false;
  final cell = await imageCell();
  if (cell == null) return false;
  final colors = _colors(args, container);
  final columns = math.min(stdout.terminalColumns, 130);
  // Pixel for pixel what the terminal shows, so the strips join up.
  final pixels = columns * cell.width;
  final strips = await cutInStrips(
    await draw(colors, pixels),
    width: pixels,
    rowHeight: cell.height,
    most: math.max(1, math.min(stdout.terminalLines - 2, 24)),
    background: colors.window,
  );
  for (final strip in strips) {
    stdout.write(kittyImage(strip.png, columns: columns, rows: strip.rows));
  }
  return true;
}

/// The options of every command that ends on a run's report.
void addOutputOptions(ArgParser parser) {
  addPictureOptions(parser);
  parser
    ..addFlag('csv', negatable: false, help: 'Print the statistics as CSV.')
    ..addFlag(
      'json',
      negatable: false,
      help: 'Print the whole report as JSON (Import takes it).',
    );
}

/// Says [entry] the way [args] (see [addOutputOptions]) ask: on stdout as
/// the picture, text, CSV or JSON, and to the --png file.
Future<void> printRun(
  SavedEntry entry,
  ArgResults args,
  ProviderContainer container,
) async {
  Future<Uint8List> draw(AppColors colors, int? pixels) =>
      runPicture(entry, colors: colors, pixels: pixels);
  await writePicture(args, container, draw);
  if (args.flag('json')) {
    stdout.writeln(
      jsonEncode(switch (entry) {
        PerfEntry(:final report) => perfReportToJson(report),
        ChatEntry(:final benchmark) => chatBenchmarkToJson(benchmark),
      }),
    );
  } else if (args.flag('csv')) {
    stdout.write(switch (entry) {
      PerfEntry(:final report) => perfReportCsv(report),
      ChatEntry() => throw const CliError(
        '--csv is for perf reports; a chat benchmark has --json',
      ),
    });
  } else if (!await showPicture(args, container, draw)) {
    runText(
      entry,
      width: columnsOf(stdout),
      style: TermStyle.of(stdout),
    ).forEach(stdout.writeln);
  }
}

/// Runs [write] on the file at [path], saying why when it can't be written.
Future<void> writeFile(String path, Future<void> Function(File) write) async {
  try {
    await write(File(path));
  } on FileSystemException catch (e) {
    throw CliError("can't write $path: ${e.osError?.message ?? e.message}");
  }
}

AppColors _colors(ArgResults args, ProviderContainer container) {
  // The app's theme may be the system's, which the binding knows.
  WidgetsFlutterBinding.ensureInitialized();
  return switch (args.option('theme')) {
    'dark' => AppColors.dark,
    'light' => AppColors.light,
    _ => container.read(appColorsProvider),
  };
}

/// [entry]'s report as text, at most [width] wide; without one, as when it's
/// not for a terminal, without the charts.
List<String> runText(
  SavedEntry entry, {
  int? width,
  TermStyle style = TermStyle.plain,
}) => switch (entry) {
  PerfEntry(:final report) => _perfText(entry, report, width, style),
  ChatEntry(:final benchmark) => _chatText(entry, benchmark, width, style),
};

/// A chart this wide reads well; wider only stretches it.
const _widestChart = 110;

List<String> _title(
  SavedEntry e,
  String where,
  List<String> more,
  TermStyle s,
) {
  return [
    s.bold(e.name),
    s.dim(
      [
        where,
        if (e.model.isNotEmpty) modelLabel(e.model),
        ...more,
        formatDay(e.createdAt),
      ].join(' · '),
    ),
  ];
}

/// What was typed for a run: what it ran on, its server and tags, then its
/// notes, whole.
List<String> _details(String? hardware, RunDetails d, TermStyle s) {
  final server = [
    if (d.serverVersion.isNotEmpty) d.serverVersion,
    if (d.serverCommit.isNotEmpty) '@ ${d.serverCommit}',
  ].join(' ');
  final line = [
    ?hardware,
    if (server.isNotEmpty) server,
    ...d.tags.map((t) => '#$t'),
  ].join(' · ');
  return [if (line.isNotEmpty) s.dim(line), if (d.notes.isNotEmpty) d.notes];
}

List<String> _perfText(PerfEntry e, PerfReport r, int? width, TermStyle s) {
  final p = r.params;
  final chartWidth = math.min(width ?? 0, _widestChart);
  return [
    ..._title(e, r.endpoint, [
      '${p.sequenceType} prompts',
      'turns ${p.mode}',
      if (p.maxCompletionTokens != null) 'max ${p.maxCompletionTokens} tok',
      if (p.ignoreEos) 'ignore EOS',
      if (p.reasoningEffort.isNotEmpty) 'reasoning ${p.reasoningEffort}',
    ], s),
    ..._details(e.hardwareLabel, r.details, s),
    '',
    [
      '${s.headline(r.tokensPerSecond.toStringAsFixed(1))} tok/s',
      '${s.bold(r.requestsPerSecond.toStringAsFixed(2))} req/s',
      '${s.bold('${r.totalRequests}')} requests',
      '${s.bold('${p.concurrency}')} at once',
      '${s.bold(r.totalSeconds.toStringAsFixed(1))} s',
      if (r.joulesPerToken case final j?)
        '${s.bold(j.toStringAsFixed(j < 1 ? 3 : 2))} J/tok',
    ].join(s.dim('  ·  ')),
    if (r.cancelled)
      s.yellow('Stopped early: the numbers cover the partial run.'),
    if (r.errorCount > 0)
      s.red(
        '${r.errorCount} ${r.errorCount == 1 ? 'request' : 'requests'} '
        'failed${r.errorSample == null ? '' : ': ${r.errorSample}'}',
      ),
    '',
    ...termTable(
      [
        const TermColumn('statistic'),
        for (final h in const [
          'avg', 'min', 'max', 'p50', 'p75', 'p90', 'p95', 'p99', 'p99.9', //
        ])
          TermColumn(h, right: true),
      ],
      [
        for (final row in r.stats)
          [
            '${row.label} (${row.unit})',
            for (final v in [row.avg, row.min, row.max, ...row.percentiles])
              formatStat(v),
          ],
      ],
      style: s,
    ),
    if (r.chips.isNotEmpty) ...['', ..._chips(r.chips, s)],
    if (width != null && r.series.length >= 2) ...[
      '',
      '${s.bold('Throughput')} ${s.dim('tok/s')}',
      ...termChart(
        [for (final t in r.series) (t.elapsedMs / 1000, t.tps)],
        width: chartWidth,
        xLabel: secondsLabel,
        style: s,
        paint: s.green,
      ),
      '',
      s.bold('Requests in flight'),
      ...termChart(
        [for (final t in r.series) (t.elapsedMs / 1000, t.active.toDouble())],
        width: chartWidth,
        height: 4,
        xLabel: secondsLabel,
        style: s,
        paint: s.blue,
      ),
    ],
  ];
}

List<String> _chips(List<PerfChipStat> chips, TermStyle s) {
  String or(num? v, String unit) => v == null ? '–' : '${v.round()}$unit';
  String gib(int bytes) => (bytes / (1 << 30)).toStringAsFixed(1);
  return termTable(
    const [
      TermColumn('chip'),
      TermColumn('util avg', right: true),
      TermColumn('max', right: true),
      TermColumn('power avg', right: true),
      TermColumn('max', right: true),
      TermColumn('temp max', right: true),
      TermColumn('memory peak', right: true),
    ],
    [
      for (final c in chips)
        [
          '${c.device} ${c.name ?? c.kind}',
          or(c.utilAvg, '%'),
          or(c.utilMax, '%'),
          or(c.powerAvgW, ' W'),
          or(c.powerMaxW, ' W'),
          or(c.temperatureMaxC, ' °C'),
          switch ((c.memPeakBytes, c.memTotalBytes)) {
            (final used?, final total?) => '${gib(used)} / ${gib(total)} GiB',
            (final used?, null) => '${gib(used)} GiB',
            _ => '–',
          },
        ],
    ],
    style: s,
  );
}

List<String> _chatText(ChatEntry e, SavedBenchmark b, int? width, TermStyle s) {
  final prompt = b.prompt.replaceAll(RegExp(r'\s+'), ' ').trim();
  final room = math.max(20, (width ?? 100) - 2);
  return [
    ..._title(e, b.endpoint, [
      'batch ${b.batchSize}',
      if (b.maxTokens != null) 'max ${b.maxTokens} tok',
      if (b.ignoreEos) 'ignore EOS',
      if (b.reasoningEffort.isNotEmpty) 'reasoning ${b.reasoningEffort}',
    ], s),
    ..._details(e.hardware, b.details, s),
    '${s.green('>')} '
        '${prompt.length > room ? '${prompt.substring(0, room - 1)}…' : prompt}',
    '',
    [
      '${s.headline(b.aggregateTokensPerSecond.toStringAsFixed(1))} tok/s',
      '${s.bold(b.averageTokensPerSecond.toStringAsFixed(1))} per request',
      '${s.bold('${b.completed}')} of ${b.batchSize} completed',
      'TTFT ${s.bold('${b.medianTtftMs}')} ms',
      '${s.bold((b.elapsedMs / 1000).toStringAsFixed(1))} s',
    ].join(s.dim('  ·  ')),
    if (b.requests.isNotEmpty) ...[
      '',
      ...termTable(
        const [
          TermColumn('#', right: true),
          TermColumn('status'),
          TermColumn('tokens', right: true),
          TermColumn('tok/s', right: true),
          TermColumn('ttft', right: true),
          TermColumn('latency', right: true),
        ],
        [
          for (final r in b.requests)
            [
              '${r.index + 1}',
              r.status.label,
              '${r.tokens}',
              r.tokensPerSecond.toStringAsFixed(1),
              r.ttftMs == null ? '–' : '${r.ttftMs} ms',
              r.latencyMs == null ? '–' : formatMillis(r.latencyMs!),
            ],
        ],
        style: s,
      ),
    ],
    if (width != null && b.samples.length >= 2) ...[
      '',
      '${s.bold('Aggregate throughput')} ${s.dim('tok/s')}',
      ...termChart(
        [for (final t in b.samples) (t.elapsedMs / 1000, t.tps)],
        width: math.min(width, _widestChart),
        xLabel: secondsLabel,
        style: s,
        paint: s.green,
      ),
    ],
  ];
}

/// `30s`, `2.5s`.
String secondsLabel(double s) =>
    '${s == s.roundToDouble() || s >= 10 ? s.round() : s.toStringAsFixed(1)}s';
