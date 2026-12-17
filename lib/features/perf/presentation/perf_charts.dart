import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/chart_trackball.dart';
import '../../../core/widgets/chart_zoom.dart';
import '../../../core/widgets/smooth_live_series.dart';
import '../../../models/perf_report.dart';

/// Chart styling shared with the chat-benchmark charts: flat area fills,
/// hairline grid, mono axis labels, trackball instead of tooltips.

/// How long an axis takes to settle on a new range.
const _rescale = Duration(milliseconds: 250);

/// A step giving ~5 ticks over a [maxX]-second axis, on round times (…, 5s,
/// 10s, 30s, 1 min, …).
double niceTimeStep(double maxX) {
  final target = maxX <= 0 ? 1.0 : maxX / 5.0;
  const steps = [0.5, 1, 2, 5, 10, 15, 30, 60, 120, 300, 600, 1200];
  for (final s in steps) {
    if (target <= s) return s.toDouble();
  }
  return 3600;
}

/// The live charts while a run streams: the server's token throughput and
/// the requests in flight — drawn every frame, the newest stretch gliding
/// between samples (see [SmoothLiveSeries]).
class PerfLiveCharts extends StatelessWidget {
  const PerfLiveCharts({super.key, required this.series, this.live = true});

  final List<PerfSeriesPoint> series;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SmoothLiveSeries<PerfSeriesPoint>(
      points: series,
      live: live,
      timeMs: (p) => p.elapsedMs,
      lerp: (a, b, t, atMs) => PerfSeriesPoint(
        elapsedMs: atMs,
        tps: a.tps + (b.tps - a.tps) * t,
        active: (a.active + (b.active - a.active) * t).round(),
        waiting: (a.waiting + (b.waiting - a.waiting) * t).round(),
        requests: a.requests,
      ),
      builder: (context, shown) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PerfChartCard(
            title: 'Throughput',
            unit: 'tok/s',
            height: 200,
            child: PerfSeriesChart(
              series: shown,
              live: live,
              value: (s) => s.tps,
              color: c.statusRunning,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PerfRequestsCard(series: shown, height: 160, live: live),
        ],
      ),
    );
  }
}

/// Requests in flight over the run, and — shaded over them — how many were
/// still waiting for their first token (queued, or in prefill).
class PerfRequestsCard extends StatelessWidget {
  const PerfRequestsCard({
    super.key,
    required this.series,
    required this.height,
    this.live = false,
  });

  final List<PerfSeriesPoint> series;
  final double height;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PerfChartCard(
      title: 'Requests in flight',
      unit: 'waiting for a first token shaded',
      height: height,
      child: PerfSeriesChart(
        series: series,
        live: live,
        value: (s) => s.active.toDouble(),
        name: 'in flight',
        color: c.accent,
        overlay: (
          value: (s) => s.waiting.toDouble(),
          name: 'waiting',
          color: c.statusStarting,
        ),
        stepped: true,
      ),
    );
  }
}

/// A bordered card holding one chart, matching the benchmark tab's cards.
class PerfChartCard extends StatelessWidget {
  const PerfChartCard({
    super.key,
    required this.title,
    required this.unit,
    required this.height,
    required this.child,
    this.expanded = false,
    this.onExpand,
  });

  final String title;
  final String unit;

  /// The chart's height; null when the card fills the height it's given.
  final double? height;
  final Widget child;

  /// With [onExpand], a button in the corner asks for the chart to fill the
  /// view — or, once [expanded], to go back among the others.
  final bool expanded;
  final VoidCallback? onExpand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // The unit at the right, or (narrow) under the title.
    final heading = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: 2,
      children: [
        Text(title, style: context.text.bodyStrong),
        Text(unit, style: context.text.smallMuted),
      ],
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: c.borderMuted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onExpand == null)
            heading
          else
            Row(
              children: [
                Expanded(child: heading),
                const SizedBox(width: AppSpacing.sm),
                Semantics(
                  button: true,
                  label: expanded ? 'Back to all charts' : 'Fill the view',
                  child: AppIconButton(
                    icon: expanded
                        ? AppIcons.exitFullscreen
                        : AppIcons.fullscreen,
                    size: 12,
                    padding: const EdgeInsets.all(3),
                    onPressed: onExpand,
                  ),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.sm),
          if (height == null)
            Expanded(child: child)
          else
            SizedBox(height: height, child: child),
        ],
      ),
    );
  }
}

/// Time series over the run — an area (throughput) or step line (requests),
/// with an optional [overlay] series drawn over it.
class PerfSeriesChart extends StatelessWidget {
  const PerfSeriesChart({
    super.key,
    required this.series,
    required this.value,
    required this.color,
    this.name,
    this.overlay,
    this.stepped = false,
    this.live = false,
  });

  final List<PerfSeriesPoint> series;

  /// While the run streams: the chart doesn't zoom (see [ChartZoom]).
  final bool live;
  final double Function(PerfSeriesPoint) value;
  final Color color;

  /// The series' name in the hover readout (needed once there are two).
  final String? name;
  final ({double Function(PerfSeriesPoint) value, String name, Color color})?
  overlay;
  final bool stepped;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (series.length < 2) {
      return Center(
        child: Text('Not enough data yet', style: context.text.smallMuted),
      );
    }
    final label = context.text.monoSmall.copyWith(color: c.textFaint);
    final maxSec = series.last.elapsedMs / 1000.0;
    // Ranges that move in steps, not with every live update.
    final step = niceTimeStep(maxSec);
    final maxY = series.map(value).fold(0.0, math.max);
    final maxima = Offset((maxSec / step).ceil() * step, stableAxisMax(maxY));
    // When a range steps up the plot rescales over a moment, not in one
    // frame — outside ChartTrackball, so each frame of it refreshes the
    // readout too.
    return TweenAnimationBuilder<Offset>(
      tween: Tween(end: maxima),
      duration: _rescale,
      curve: Curves.easeOut,
      builder: (context, max, _) {
        Widget chart(BuildContext context, [ChartRange? zoom]) {
          final y = zoom == null
              ? null
              : fittedRange(zoom, [
                  for (final value in [value, ?overlay?.value])
                    [for (final s in series) (s.elapsedMs / 1000.0, value(s))],
                ], between: stepped ? ChartBetween.step : ChartBetween.line);
          return ChartTrackball(
            xLabel: (x) => '${chartNumber(x)}s',
            child: SfCartesianChart(
              backgroundColor: const Color(0x00000000),
              plotAreaBorderWidth: 0,
              margin: EdgeInsets.zero,
              primaryXAxis: NumericAxis(
                minimum: zoom?.min ?? 0,
                maximum: zoom?.max ?? max.dx,
                interval: zoom?.step ?? step,
                labelFormat: '{value}s',
                labelStyle: label,
                axisLine: AxisLine(width: 0.5, color: c.borderMuted),
                majorTickLines: const MajorTickLines(size: 0),
                majorGridLines: MajorGridLines(
                  width: 0.5,
                  color: c.borderMuted,
                ),
              ),
              primaryYAxis: NumericAxis(
                minimum: y?.min ?? 0,
                maximum: y?.max ?? max.dy,
                interval: y?.step,
                labelStyle: label,
                axisLine: const AxisLine(width: 0),
                majorTickLines: const MajorTickLines(size: 0),
                majorGridLines: MajorGridLines(
                  width: 0.5,
                  color: c.borderMuted,
                ),
              ),
              // No animation: shown as is, live or finished (see ChartTrackball).
              series: <CartesianSeries<PerfSeriesPoint, double>>[
                if (stepped) ...[
                  StepAreaSeries<PerfSeriesPoint, double>(
                    dataSource: series,
                    name: name,
                    xValueMapper: (s, _) => s.elapsedMs / 1000.0,
                    yValueMapper: (s, _) => value(s),
                    color: color.withValues(alpha: 0.14),
                    borderColor: color,
                    borderWidth: 2,
                    animationDuration: 0,
                  ),
                  if (overlay case final o?)
                    StepAreaSeries<PerfSeriesPoint, double>(
                      dataSource: series,
                      name: o.name,
                      xValueMapper: (s, _) => s.elapsedMs / 1000.0,
                      yValueMapper: (s, _) => o.value(s),
                      color: o.color.withValues(alpha: 0.30),
                      borderColor: o.color,
                      borderWidth: 1,
                      animationDuration: 0,
                    ),
                ] else
                  AreaSeries<PerfSeriesPoint, double>(
                    dataSource: series,
                    xValueMapper: (s, _) => s.elapsedMs / 1000.0,
                    yValueMapper: (s, _) => value(s),
                    color: color.withValues(alpha: 0.14),
                    borderColor: color,
                    borderWidth: 2,
                    animationDuration: 0,
                  ),
              ],
            ),
          );
        }

        return live ? chart(context) : ChartZoom(builder: chart);
      },
    );
  }
}

class _Bin {
  const _Bin(this.x, this.count);

  final double x;
  final int count;
}

/// Latency distribution as columns, from a pre-bucketed [PerfHistogram].
class PerfHistogramChart extends StatelessWidget {
  PerfHistogramChart.fromHistogram({
    super.key,
    required PerfHistogram histogram,
    required this.color,
  }) : _bins = [
         for (var i = 0; i < histogram.counts.length; i++)
           _Bin(
             histogram.binStartMs + (i + 0.5) * histogram.binWidthMs,
             histogram.counts[i],
           ),
       ];

  final List<_Bin> _bins;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bins = _bins;
    if (bins.isEmpty) {
      return Center(child: Text('No data', style: context.text.smallMuted));
    }
    final label = context.text.monoSmall.copyWith(color: c.textFaint);
    return ChartZoom(
      builder: (context, zoom) => ChartTrackball(
        xLabel: (x) => '${chartNumber(x)}ms',
        child: SfCartesianChart(
          backgroundColor: const Color(0x00000000),
          plotAreaBorderWidth: 0,
          margin: EdgeInsets.zero,
          primaryXAxis: NumericAxis(
            minimum: zoom?.min,
            maximum: zoom?.max,
            interval: zoom?.step,
            labelFormat: '{value}ms',
            labelStyle: label,
            axisLine: AxisLine(width: 0.5, color: c.borderMuted),
            majorTickLines: const MajorTickLines(size: 0),
            majorGridLines: const MajorGridLines(width: 0),
          ),
          primaryYAxis: NumericAxis(
            labelStyle: label,
            axisLine: const AxisLine(width: 0),
            majorTickLines: const MajorTickLines(size: 0),
            majorGridLines: MajorGridLines(width: 0.5, color: c.borderMuted),
          ),
          series: <CartesianSeries<_Bin, double>>[
            ColumnSeries<_Bin, double>(
              dataSource: bins,
              xValueMapper: (b, _) => b.x,
              yValueMapper: (b, _) => b.count,
              color: color.withValues(alpha: 0.45),
              borderColor: color,
              borderWidth: 1,
              width: 0.92,
              animationDuration: 0,
            ),
          ],
        ),
      ),
    );
  }
}
