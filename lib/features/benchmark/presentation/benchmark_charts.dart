import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/chart_trackball.dart';
import '../../../core/widgets/chart_zoom.dart';
import '../../../core/widgets/smooth_live_series.dart';
import '../../../models/benchmark.dart';

/// A whole-number-ish axis step giving ~5 ticks over a [maxSec]-long run, so
/// the time axis lands on clean values (…, 1s, 2s, 5s, 10s, 30s, …).
double _niceStep(double maxSec) {
  final target = maxSec <= 0 ? 1.0 : maxSec / 5.0;
  const steps = [0.5, 1, 2, 5, 10, 15, 30, 60, 120, 300, 600, 1200];
  for (final s in steps) {
    if (target <= s) return s.toDouble();
  }
  return 3600;
}

/// The benchmark charts, shared by the live view and the saved-run detail: two
/// throughput time-series, so the slope is the story — the batch's aggregate
/// tok/s, and the average tok/s across only the still-running requests.
class BenchmarkCharts extends StatelessWidget {
  const BenchmarkCharts({
    super.key,
    required this.samples,
    this.live = false,
    this.scrolls = true,
    this.snapshotKey,
  });

  final List<BenchmarkSample> samples;

  /// Whether the charts scroll on their own when they don't fit. False
  /// where they sit in a view that already scrolls.
  final bool scrolls;

  /// Put on a [RepaintBoundary] around both charts, for a picture of them
  /// (`snapshotPng`): all of them, whatever is scrolled into sight.
  final GlobalKey? snapshotKey;

  /// While a batch streams: drawn every frame, the newest stretch gliding
  /// between samples (see [SmoothLiveSeries]).
  final bool live;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SmoothLiveSeries<BenchmarkSample>(
      points: samples,
      live: live,
      timeMs: (s) => s.elapsedMs,
      lerp: (a, b, t, atMs) => BenchmarkSample(
        elapsedMs: atMs,
        tps: a.tps + (b.tps - a.tps) * t,
        avgTps: a.avgTps + (b.avgTps - a.avgTps) * t,
        tokens: (a.tokens + (b.tokens - a.tokens) * t).round(),
      ),
      builder: (context, samples) => _charts(context, c, samples),
    );
  }

  Widget _charts(
    BuildContext context,
    AppColors c,
    List<BenchmarkSample> samples,
  ) {
    final charts = RepaintBoundary(
      key: snapshotKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ChartCard(
            title: 'Aggregate throughput',
            unit: 'tok/s',
            height: 240,
            child: _ThroughputChart(
              samples: samples,
              value: (s) => s.tps,
              color: c.statusRunning,
              live: live,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _ChartCard(
            title: 'Average per request',
            unit: 'tok/s',
            height: 240,
            child: _ThroughputChart(
              samples: samples,
              value: (s) => s.avgTps,
              color: c.accent,
              live: live,
            ),
          ),
        ],
      ),
    );
    return scrolls ? SingleChildScrollView(child: charts) : charts;
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.unit,
    required this.height,
    required this.child,
  });

  final String title;
  final String unit;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title, style: context.text.bodyStrong),
              const SizedBox(width: AppSpacing.sm),
              Text(unit, style: context.text.smallMuted),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(height: height, child: child),
        ],
      ),
    );
  }
}

class _ThroughputChart extends StatelessWidget {
  const _ThroughputChart({
    required this.samples,
    required this.value,
    required this.color,
    required this.live,
  });

  final List<BenchmarkSample> samples;
  final bool live;
  final double Function(BenchmarkSample) value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (samples.length < 2) {
      return Center(
        child: Text('Not enough data yet', style: context.text.smallMuted),
      );
    }
    final label = context.text.monoSmall.copyWith(color: c.textFaint);
    final maxSec = samples.last.elapsedMs / 1000.0;
    // Ranges that move in steps, not with every live update.
    final step = _niceStep(maxSec);
    final maxY = samples.map(value).fold(0.0, math.max);
    final maxima = Offset((maxSec / step).ceil() * step, stableAxisMax(maxY));
    // When a range steps up the plot rescales over a moment, not in one
    // frame — outside ChartTrackball, so each frame of it refreshes the
    // readout too.
    return TweenAnimationBuilder<Offset>(
      tween: Tween(end: maxima),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      builder: (context, max, _) {
        Widget chart(BuildContext context, [ChartRange? zoom]) {
          final y = zoom == null
              ? null
              : fittedRange(zoom, [
                  [for (final s in samples) (s.elapsedMs / 1000.0, value(s))],
                ]);
          return ChartTrackball(
            xLabel: (x) => '${chartNumber(x)}s',
            child: SfCartesianChart(
              backgroundColor: const Color(0x00000000),
              plotAreaBorderWidth: 0,
              margin: EdgeInsets.zero,
              primaryXAxis: NumericAxis(
                // Start at 0 with a whole-number interval so labels read 0s, 1s,
                // 2s… rather than the axis's data-driven 0.11s / 0.61s.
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
              series: <CartesianSeries<BenchmarkSample, double>>[
                AreaSeries<BenchmarkSample, double>(
                  dataSource: samples,
                  xValueMapper: (s, _) => s.elapsedMs / 1000.0,
                  yValueMapper: (s, _) => value(s),
                  name: 'tok/s',
                  color: color.withValues(alpha: 0.14),
                  borderColor: color,
                  borderWidth: 2,
                  // Live and readable (see ChartTrackball).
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
