import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/chart_trackball.dart';
import '../../../core/widgets/chart_zoom.dart';
import '../../../models/benchmark.dart';
import '../../../models/perf_report.dart';
import '../../../models/saved_benchmark.dart';
import '../../perf/presentation/perf_charts.dart';
import '../domain/saved_entry.dart';

/// One chart of a comparison: a line per run over a number axis, or — with
/// [categories] — a group of bars per category.
class CompareChart {
  const CompareChart({
    required this.title,
    required this.unit,
    required this.series,
    this.categories,
    this.xFormat = '{value}s',
    this.xMax,
    this.yMax,
    this.stepped = false,
    this.markers = false,
  });

  final String title;

  /// The y axis' unit, and whatever else reads the chart.
  final String unit;

  /// Each run's points, in the runs' order: `(x, y)`, or for bars `(index
  /// into [categories], value)`. Empty for a run that has none.
  final List<List<(double, double)>> series;
  final List<String>? categories;

  /// The x axis' labels (`{value}s`, …); seconds get round time steps.
  final String xFormat;

  /// Where the x axis (from 0) ends; null = a round number over the data's.
  final double? xMax;

  /// The y axis' top; null = a round number over the data's.
  final double? yMax;

  /// Lines that hold their value until the next point (counts).
  final bool stepped;

  /// A dot on every point: few of them, down to a single one.
  final bool markers;

  /// Points a run needs to be drawn: a line takes two.
  int get _minPoints => categories != null || markers ? 1 : 2;

  /// The runs with something to draw, by index.
  List<int> get drawn => [
    for (final (i, s) in series.indexed)
      if (s.length >= _minPoints) i,
  ];

  bool get hasData => drawn.isNotEmpty;

  /// [drawn], without the runs in [hidden].
  List<int> shown(Set<int> hidden) => [
    for (final i in drawn)
      if (!hidden.contains(i)) i,
  ];
}

/// The charts comparing [entries] (one kind), those none of them has data
/// for left out.
List<CompareChart> compareCharts(List<SavedEntry> entries) {
  final charts = switch (entries.first.kind) {
    SavedKind.perf => _perfCharts([
      for (final e in entries) (e as PerfEntry).report,
    ]),
    SavedKind.chat => _chatCharts([
      for (final e in entries) (e as ChatEntry).benchmark,
    ]),
  };
  return [
    for (final c in charts)
      if (c.hasData) c,
  ];
}

const _percentiles = ['p50', 'p75', 'p90', 'p95', 'p99', 'p99.9'];

List<CompareChart> _perfCharts(List<PerfReport> runs) {
  List<List<(double, double)>> over(double Function(PerfSeriesPoint) y) => [
    for (final r in runs)
      [for (final p in r.series) (p.elapsedMs / 1000, y(p))],
  ];
  CompareChart percentiles(String title, String stat) => CompareChart(
    title: title,
    unit: 'ms',
    categories: _percentiles,
    series: [
      for (final r in runs)
        [
          if (r.stat(stat) case final s?)
            for (final (i, v) in s.percentiles.indexed) (i.toDouble(), v),
        ],
    ],
  );
  CompareChart distribution(
    String title,
    String of,
    PerfHistogram Function(PerfReport) histogram,
  ) => CompareChart(
    title: title,
    unit: 'cumulative % of $of',
    xFormat: '{value}ms',
    yMax: 100,
    series: [for (final r in runs) cumulativeShare(histogram(r))],
  );
  final anyWaiting = runs.any((r) => r.series.any((p) => p.waiting > 0));
  return [
    CompareChart(
      title: 'Throughput',
      unit: 'tok/s',
      series: over((p) => p.tps),
    ),
    CompareChart(
      title: 'Requests in flight',
      unit: 'requests',
      stepped: true,
      series: over((p) => p.active.toDouble()),
    ),
    percentiles('TTFT percentiles', 'Time to first token'),
    percentiles('ITL percentiles', 'Inter-token latency'),
    distribution('TTFT distribution', 'requests', (r) => r.ttftHistogram),
    distribution('ITL distribution', 'gaps', (r) => r.itlHistogram),
    percentiles('Request latency percentiles', 'Request latency'),
    // Reports saved before it was counted have none.
    if (anyWaiting)
      CompareChart(
        title: 'Waiting for a first token',
        unit: 'requests',
        stepped: true,
        series: over((p) => p.waiting.toDouble()),
      ),
  ];
}

/// [h] as a cumulative curve: at each bucket's upper edge, the percent of
/// values under it. The last bucket is left out: it also holds the values
/// beyond the histogram's range, so its edge isn't theirs.
List<(double, double)> cumulativeShare(PerfHistogram h) {
  final total = h.counts.fold(0, (a, b) => a + b);
  if (total == 0) return const [];
  var seen = 0;
  return [
    (h.binStartMs, 0),
    for (var i = 0; i < h.counts.length - 1; i++)
      (
        h.binStartMs + (i + 1) * h.binWidthMs,
        (seen += h.counts[i]) / total * 100,
      ),
  ];
}

/// Past this many requests a run's dots would run into each other.
const _maxMarkers = 32;

List<CompareChart> _chatCharts(List<SavedBenchmark> runs) {
  List<List<(double, double)>> over(double Function(BenchmarkSample) y) => [
    for (final r in runs)
      [for (final s in r.samples) (s.elapsedMs / 1000, y(s))],
  ];
  // A run's requests in order of [value], spread over 0–100% of the batch
  // so batches of different sizes share an axis.
  CompareChart ranked(
    String title,
    String unit,
    double? Function(BenchmarkRequest) value,
  ) {
    final sorted = [
      for (final r in runs) [for (final q in r.requests) ?value(q)]..sort(),
    ];
    return CompareChart(
      title: title,
      unit: unit,
      xFormat: '{value}%',
      xMax: 100,
      markers: sorted.every((v) => v.length <= _maxMarkers),
      series: [
        for (final v in sorted)
          [
            for (final (i, y) in v.indexed)
              (v.length == 1 ? 50.0 : i / (v.length - 1) * 100, y),
          ],
      ],
    );
  }

  return [
    CompareChart(
      title: 'Aggregate throughput',
      unit: 'tok/s',
      series: over((s) => s.tps),
    ),
    CompareChart(
      title: 'Average per request',
      unit: 'tok/s',
      series: over((s) => s.avgTps),
    ),
    CompareChart(
      title: 'Tokens generated',
      unit: 'tokens',
      series: over((s) => s.tokens.toDouble()),
    ),
    ranked(
      'Speed by request',
      'tok/s, slowest first',
      (q) => q.tokensPerSecond > 0 ? q.tokensPerSecond : null,
    ),
    ranked(
      'TTFT by request',
      'ms, quickest first',
      (q) => q.ttftMs?.toDouble(),
    ),
    ranked(
      'Latency by request',
      'ms, quickest first',
      (q) => q.latencyMs?.toDouble(),
    ),
  ];
}

/// [charts] in a grid, two across when there's room, each run drawn in its
/// color (the run headers above are the legend).
class CompareCharts extends StatelessWidget {
  const CompareCharts({
    super.key,
    required this.charts,
    required this.names,
    required this.colors,
    this.hidden = const {},
    this.onExpand,
    this.cardKeys,
  });

  final List<CompareChart> charts;

  /// The runs' names and colors, in the order of every chart's series.
  final List<String> names;
  final List<Color> colors;

  /// The runs (by index) left out of every chart; the others keep their
  /// colors, and the axes fit them.
  final Set<int> hidden;

  /// Asks for a chart (an index into [charts]) to be shown alone; without
  /// it the charts have no button for that.
  final ValueChanged<int>? onExpand;

  /// A key per chart, on its card: where it is in the grid, for whoever
  /// moves it out of there.
  final List<GlobalKey>? cardKeys;

  /// Narrower than this, one chart per row.
  static const _twoAcross = 720.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = AppSpacing.lg;
      final width = constraints.maxWidth < _twoAcross
          ? constraints.maxWidth
          : (constraints.maxWidth - gap) / 2;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (i, chart) in charts.indexed)
            SizedBox(
              key: cardKeys?[i],
              width: width,
              child: CompareChartCard(
                chart: chart,
                names: names,
                colors: colors,
                hidden: hidden,
                onExpand: switch (onExpand) {
                  null => null,
                  final ask => () => ask(i),
                },
              ),
            ),
        ],
      );
    },
  );
}

/// One [chart] of a comparison in its card: at the grid's height, or
/// ([alone]) filling the height it's given.
class CompareChartCard extends StatelessWidget {
  const CompareChartCard({
    super.key,
    required this.chart,
    required this.names,
    required this.colors,
    this.hidden = const {},
    this.alone = false,
    this.onExpand,
  });

  final CompareChart chart;
  final List<String> names;
  final List<Color> colors;
  final Set<int> hidden;
  final bool alone;

  /// The corner button: this chart alone, or ([alone]) back with the
  /// others.
  final VoidCallback? onExpand;

  @override
  Widget build(BuildContext context) {
    final runs = chart.shown(hidden);
    return PerfChartCard(
      title: chart.title,
      unit: chart.unit,
      height: alone ? null : 180,
      expanded: alone,
      onExpand: onExpand,
      child: runs.isEmpty
          // Only the hidden runs have this chart's data.
          ? Center(
              child: Text(
                'Nothing from the runs shown',
                style: context.text.smallMuted,
              ),
            )
          : chart.categories == null
          ? _Lines(chart: chart, runs: runs, names: names, colors: colors)
          : _Bars(chart: chart, runs: runs, names: names, colors: colors),
    );
  }
}

/// The axes' shared look: hairlines one shade off the surface, faint mono
/// labels.
({TextStyle label, AxisLine axis, MajorGridLines grid}) _chrome(
  BuildContext context,
) {
  final c = context.colors;
  return (
    label: context.text.monoSmall.copyWith(color: c.textFaint),
    axis: AxisLine(width: 0.5, color: c.borderMuted),
    grid: MajorGridLines(width: 0.5, color: c.borderMuted),
  );
}

/// A step giving ~5 ticks up to [max]: 1, 2, 2.5 or 5 × 10ⁿ.
double _roundStep(double max) {
  if (max <= 0 || max.isNaN) return 1;
  final target = max / 5;
  final magnitude = math
      .pow(10, (math.log(target) / math.ln10).floor())
      .toDouble();
  for (final m in const [1.0, 2.0, 2.5, 5.0]) {
    if (m * magnitude >= target) return m * magnitude;
  }
  return 10 * magnitude;
}

/// The y axis' top for the [runs] of [chart] that are drawn.
double _top(CompareChart chart, List<int> runs) =>
    chart.yMax ??
    stableAxisMax(
      runs.expand((i) => chart.series[i]).map((p) => p.$2).fold(0.0, math.max),
    );

class _Lines extends StatelessWidget {
  const _Lines({
    required this.chart,
    required this.runs,
    required this.names,
    required this.colors,
  });

  final CompareChart chart;

  /// The runs to draw, by index.
  final List<int> runs;
  final List<String> names;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final look = _chrome(context);
    final last = runs
        .expand((i) => chart.series[i])
        .map((p) => p.$1)
        .fold(0.0, math.max);
    // Round ticks from 0: seconds on time steps (…, 5s, 10s, 30s, …), the
    // rest on 1, 2, 2.5, 5 × 10ⁿ. A set range keeps the chart's own.
    final step = chart.xMax != null
        ? null
        : chart.xFormat == '{value}s'
        ? niceTimeStep(last)
        : _roundStep(last);
    final maxX = chart.xMax ?? (last / step!).ceil() * step;
    final markers = MarkerSettings(
      isVisible: chart.markers,
      height: 6,
      width: 6,
    );
    return ChartZoom(
      builder: (context, zoom) {
        final y = zoom == null
            ? null
            : fittedRange(
                zoom,
                [for (final i in runs) chart.series[i]],
                between: chart.stepped ? ChartBetween.step : ChartBetween.line,
              );
        return ChartTrackball(
          xLabel: (x) => chart.xFormat.replaceFirst('{value}', chartNumber(x)),
          child: SfCartesianChart(
            backgroundColor: const Color(0x00000000),
            plotAreaBorderWidth: 0,
            margin: EdgeInsets.zero,
            primaryXAxis: NumericAxis(
              minimum: zoom?.min ?? 0,
              maximum: zoom?.max ?? maxX,
              interval: zoom?.step ?? step,
              // The last label stays inside the card.
              edgeLabelPlacement: EdgeLabelPlacement.shift,
              labelFormat: chart.xFormat,
              labelStyle: look.label,
              axisLine: look.axis,
              majorTickLines: const MajorTickLines(size: 0),
              majorGridLines: look.grid,
            ),
            primaryYAxis: NumericAxis(
              minimum: y?.min ?? 0,
              maximum: y?.max ?? _top(chart, runs),
              interval: y?.step,
              labelStyle: look.label,
              axisLine: const AxisLine(width: 0),
              majorTickLines: const MajorTickLines(size: 0),
              majorGridLines: look.grid,
            ),
            series: <CartesianSeries<(double, double), double>>[
              for (final i in runs)
                if (chart.stepped)
                  StepLineSeries<(double, double), double>(
                    dataSource: chart.series[i],
                    name: names[i],
                    xValueMapper: (p, _) => p.$1,
                    yValueMapper: (p, _) => p.$2,
                    color: colors[i],
                    width: 2,
                    animationDuration: 0,
                  )
                else
                  LineSeries<(double, double), double>(
                    dataSource: chart.series[i],
                    name: names[i],
                    xValueMapper: (p, _) => p.$1,
                    yValueMapper: (p, _) => p.$2,
                    color: colors[i],
                    width: 2,
                    markerSettings: markers,
                    animationDuration: 0,
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({
    required this.chart,
    required this.runs,
    required this.names,
    required this.colors,
  });

  final CompareChart chart;

  /// The runs to draw, by index.
  final List<int> runs;
  final List<String> names;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final look = _chrome(context);
    final categories = chart.categories!;
    return ChartTrackball(
      // A category axis counts its categories from 0.
      xLabel: (x) => categories.elementAtOrNull(x.round()) ?? '',
      child: SfCartesianChart(
        backgroundColor: const Color(0x00000000),
        plotAreaBorderWidth: 0,
        margin: EdgeInsets.zero,
        primaryXAxis: CategoryAxis(
          labelStyle: look.label,
          axisLine: look.axis,
          majorTickLines: const MajorTickLines(size: 0),
          majorGridLines: const MajorGridLines(width: 0),
        ),
        primaryYAxis: NumericAxis(
          minimum: 0,
          maximum: _top(chart, runs),
          labelStyle: look.label,
          axisLine: const AxisLine(width: 0),
          majorTickLines: const MajorTickLines(size: 0),
          majorGridLines: look.grid,
        ),
        series: <CartesianSeries<(double, double), String>>[
          for (final i in runs)
            ColumnSeries<(double, double), String>(
              dataSource: chart.series[i],
              name: names[i],
              xValueMapper: (p, _) => categories[p.$1.toInt()],
              yValueMapper: (p, _) => p.$2,
              color: colors[i],
              // A group takes most of its category; a sliver of surface
              // between its bars.
              width: 0.8,
              spacing: 0.15,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(2),
              ),
              animationDuration: 0,
            ),
        ],
      ),
    );
  }
}
