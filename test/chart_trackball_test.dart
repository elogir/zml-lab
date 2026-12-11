import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/widgets/chart_trackball.dart';
import 'package:zml_lab/features/perf/presentation/perf_charts.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/compare_charts.dart';
import 'package:zml_lab/models/perf_report.dart';

typedef _P = (double, double);

enum _Kind { line, step, area, column }

const _colors = [Color(0xFF3366FF), Color(0xFFFF6633), Color(0xFF33AA66)];

CartesianSeries<_P, double> _series(_Kind kind, int i, List<_P> points) =>
    switch (kind) {
      _Kind.line => LineSeries<_P, double>(
        dataSource: points,
        name: 'run $i',
        xValueMapper: (p, _) => p.$1,
        yValueMapper: (p, _) => p.$2,
        color: _colors[i],
        animationDuration: 0,
      ),
      _Kind.step => StepLineSeries<_P, double>(
        dataSource: points,
        name: 'run $i',
        xValueMapper: (p, _) => p.$1,
        yValueMapper: (p, _) => p.$2,
        color: _colors[i],
        animationDuration: 0,
      ),
      _Kind.area => AreaSeries<_P, double>(
        dataSource: points,
        name: 'run $i',
        xValueMapper: (p, _) => p.$1,
        yValueMapper: (p, _) => p.$2,
        color: _colors[i].withValues(alpha: 0.14),
        borderColor: _colors[i],
        borderWidth: 2,
        animationDuration: 0,
      ),
      _Kind.column => ColumnSeries<_P, double>(
        dataSource: points,
        name: 'run $i',
        xValueMapper: (p, _) => p.$1,
        yValueMapper: (p, _) => p.$2,
        color: _colors[i],
        animationDuration: 0,
      ),
    };

/// An 800×300 chart of [series] over 0–100 on both axes.
Widget _chart(List<List<_P>> series, {_Kind kind = _Kind.line}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: AppTheme(
        colors: AppColors.dark,
        child: Center(
          child: SizedBox(
            width: 800,
            height: 300,
            child: ChartTrackball(
              xLabel: (x) => '${chartNumber(x)}s',
              child: SfCartesianChart(
                primaryXAxis: const NumericAxis(minimum: 0, maximum: 100),
                primaryYAxis: const NumericAxis(minimum: 0, maximum: 100),
                series: [
                  for (final (i, points) in series.indexed)
                    _series(kind, i, points),
                ],
              ),
            ),
          ),
        ),
      ),
    );

ChartReadout? _readout(WidgetTester tester) =>
    tester.state<ChartTrackballState>(find.byType(ChartTrackball)).readout;

/// The plot area, on screen.
Rect _plot(WidgetTester tester) {
  final series = tester.allRenderObjects
      .whereType<CartesianSeriesRenderer<dynamic, dynamic>>()
      .first;
  return series.localToGlobal(Offset.zero) & series.size;
}

Future<TestGesture> _mouse(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  addTearDown(mouse.removePointer);
  await mouse.addPointer(location: Offset.zero);
  return mouse;
}

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(900, 400);
    view.devicePixelRatio = 1;
    addTearDown(view.reset);
  });

  testWidgets('series on different x steps all read, wherever the pointer is', (
    tester,
  ) async {
    // Two straight lines, sampled every 2 and every 2.5: between its points
    // a line reads exactly what it draws.
    final a = [for (var i = 0; i <= 50; i++) (i * 2.0, i * 1.6)];
    final b = [for (var i = 0; i <= 40; i++) (i * 2.5, 90 - i * 2.0)];
    await tester.pumpWidget(_chart([a, b]));
    final plot = _plot(tester);
    final mouse = await _mouse(tester);

    var positions = 0;
    for (var x = plot.left + 1; x < plot.right; x += 7.3) {
      await mouse.moveTo(Offset(x, plot.center.dy));
      await tester.pump();
      final r = _readout(tester)!;
      positions++;
      expect(r.readings.map((e) => e.name), ['run 0', 'run 1']);
      expect(r.readings.map((e) => e.color), _colors.take(2));
      expect(r.readings[0].value, closeTo(r.x * 0.8, 1e-9));
      expect(r.readings[1].value, closeTo(90 - r.x * 0.8, 1e-9));
      expect(r.header, '${chartNumber(r.x)}s');
      // On a point of one of the two, the nearest to the pointer.
      final onA = (r.x / 2 - (r.x / 2).round()).abs() < 1e-9;
      final onB = (r.x / 2.5 - (r.x / 2.5).round()).abs() < 1e-9;
      expect(onA || onB, isTrue);
      final at = (x - plot.left) / plot.width * 100;
      expect((r.x - at).abs(), lessThanOrEqualTo(1.0 + 1e-9));
    }
    expect(positions, greaterThan(80));

    // Off the chart: nothing.
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(_readout(tester), isNull);
  });

  testWidgets('a series that ended is left out', (tester) async {
    final long = [for (var i = 0; i <= 10; i++) (i * 10.0, 50.0)];
    final short = [for (var i = 0; i <= 4; i++) (i * 10.0, 20.0)];
    await tester.pumpWidget(_chart([short, long]));
    final plot = _plot(tester);
    final mouse = await _mouse(tester);

    await mouse.moveTo(Offset(plot.left + plot.width * 0.8, plot.center.dy));
    await tester.pump();
    final r = _readout(tester)!;
    expect(r.x, 80);
    // Only the one still running, under its own name and colour.
    expect(r.readings.map((e) => (e.name, e.text, e.color)), [
      ('run 1', '50', _colors[1]),
    ]);

    // Back where both have data: both.
    await mouse.moveTo(Offset(plot.left + plot.width * 0.2, plot.center.dy));
    await tester.pump();
    expect(_readout(tester)!.readings.map((e) => (e.name, e.text)), [
      ('run 0', '20'),
      ('run 1', '50'),
    ]);
  });

  testWidgets('points at the very top and bottom of the plot read too', (
    tester,
  ) async {
    // Lots of points, swinging from the axis' minimum to its maximum.
    final spikes = [
      for (var i = 0; i <= 20000; i++) (i / 200.0, i.isEven ? 100.0 : 0.0),
    ];
    final wave = [
      for (var i = 0; i <= 20000; i++) (i / 200.0, 50 + 50 * math.sin(i / 300)),
    ];
    for (final kind in [_Kind.area, _Kind.line]) {
      await tester.pumpWidget(_chart([spikes, wave], kind: kind));
      final plot = _plot(tester);
      final mouse = await _mouse(tester);
      for (var x = plot.left + 1; x < plot.right; x += 11.7) {
        await mouse.moveTo(Offset(x, plot.top + 2));
        await tester.pump();
        final r = _readout(tester)!;
        final i = (r.x * 200).round();
        expect(r.readings[0].value, i.isEven ? 100 : 0);
        expect(r.readings[1].value, closeTo(50 + 50 * math.sin(i / 300), 1e-9));
      }
      await mouse.removePointer();
    }
  });

  testWidgets('a stepped series holds its value until its next point', (
    tester,
  ) async {
    final a = [(0.0, 10.0), (50.0, 40.0), (100.0, 70.0)];
    final b = [(0.0, 5.0), (30.0, 25.0), (100.0, 60.0)];
    await tester.pumpWidget(_chart([a, b], kind: _Kind.step));
    final plot = _plot(tester);
    final mouse = await _mouse(tester);

    // Nearest point: b's, at 30 — where a still holds its first value.
    await mouse.moveTo(Offset(plot.left + plot.width * 0.33, plot.center.dy));
    await tester.pump();
    final r = _readout(tester)!;
    expect(r.x, 30);
    expect(r.readings.map((e) => e.value), [10, 25]);
  });

  testWidgets('bars read on their own category', (tester) async {
    final a = [(10.0, 30.0), (50.0, 60.0), (90.0, 20.0)];
    final b = [(10.0, 35.0), (50.0, 55.0), (90.0, 25.0)];
    await tester.pumpWidget(_chart([a, b], kind: _Kind.column));
    final plot = _plot(tester);
    final mouse = await _mouse(tester);

    await mouse.moveTo(Offset(plot.left + plot.width * 0.6, plot.center.dy));
    await tester.pump();
    final r = _readout(tester)!;
    expect(r.x, 50);
    expect(r.readings.map((e) => e.value), [60, 55]);
  });

  testWidgets('a resting pointer keeps the readout up, with new values', (
    tester,
  ) async {
    // A live run: one more second of data per update, rate climbing (so
    // both axes' ranges change along the way).
    List<PerfSeriesPoint> upTo(int seconds) => [
      for (var s = 0; s <= seconds; s++)
        PerfSeriesPoint(
          elapsedMs: s * 1000,
          tps: 100.0 * s,
          active: 4,
          requests: s,
        ),
    ];
    Widget chart(int seconds) => Directionality(
      textDirection: TextDirection.ltr,
      child: AppTheme(
        colors: AppColors.dark,
        child: Center(
          child: SizedBox(
            width: 500,
            height: 200,
            child: PerfSeriesChart(
              series: upTo(seconds),
              value: (s) => s.tps,
              color: const Color(0xFF00AA00),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(chart(4));
    final mouse = await _mouse(tester);
    // Rest mid-chart.
    await mouse.moveTo(_plot(tester).center);
    await tester.pump();
    final before = _readout(tester)!;
    expect(before.header, '2s');
    expect(before.readings.single.text, '200');
    expect(before.readings.single.color, const Color(0xFF00AA00));

    // Updates keep coming; the pointer doesn't move. Every frame has a
    // readout, read off the data that frame drew.
    for (final seconds in [5, 6, 7, 8, 12, 20, 40]) {
      await tester.pumpWidget(chart(seconds));
      final r = _readout(tester);
      expect(r, isNotNull, reason: 'no readout at ${seconds}s');
      expect(r!.readings.single.value, r.x * 100);
    }
    // Let the axis finish easing to its new range.
    await tester.pump(const Duration(milliseconds: 300));
    // The axis stretched under the pointer: it now reads a later point.
    expect(_readout(tester)!.x, greaterThan(before.x));

    // Leaving the chart hides it.
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(_readout(tester), isNull);
  });

  testWidgets('a comparison reads every run, on lines and on bars', (
    tester,
  ) async {
    const runs = ['first run', 'second run'];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: AppTheme(
          colors: AppColors.dark,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 600,
              child: CompareCharts(
                names: runs,
                colors: _colors.take(2).toList(),
                charts: [
                  CompareChart(
                    title: 'Throughput',
                    unit: 'tok/s',
                    series: [
                      [for (var i = 0; i <= 30; i++) (i * 1.0, 1000.0)],
                      // Sampled at other times, and over sooner.
                      [for (var i = 0; i <= 15; i++) (i * 1.3, 500.0)],
                    ],
                  ),
                  const CompareChart(
                    title: 'TTFT percentiles',
                    unit: 'ms',
                    categories: ['p50', 'p90', 'p99'],
                    series: [
                      [(0, 100), (1, 200), (2, 400)],
                      [(0, 150), (1, 250), (2, 450)],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final plots = [
      for (final chart in find.byType(SfCartesianChart).evaluate())
        () {
          final series = tester.allRenderObjects
              .whereType<CartesianSeriesRenderer<dynamic, dynamic>>()
              .firstWhere((s) {
                RenderObject? o = s;
                while (o != null && o != chart.renderObject) {
                  o = o.parent;
                }
                return o != null;
              });
          return series.localToGlobal(Offset.zero) & series.size;
        }(),
    ];
    expect(plots, hasLength(2));
    ChartReadout shown() => tester
        .stateList<ChartTrackballState>(find.byType(ChartTrackball))
        .map((s) => s.readout)
        .nonNulls
        .single;
    final mouse = await _mouse(tester);

    // The lines: both runs at every x of the first half…
    for (var f = 0.02; f < 0.6; f += 0.031) {
      await mouse.moveTo(
        Offset(plots[0].left + plots[0].width * f, plots[0].center.dy),
      );
      await tester.pump();
      final r = shown();
      expect(r.header, '${chartNumber(r.x)}s');
      expect(r.readings.map((e) => e.name), runs);
      expect(r.readings.map((e) => e.text), ['1000', '500'], reason: r.header);
    }
    // …and only the longer one past the other's end.
    await mouse.moveTo(
      Offset(plots[0].left + plots[0].width * 0.9, plots[0].center.dy),
    );
    await tester.pump();
    expect(shown().readings.map((e) => (e.name, e.text)), [
      ('first run', '1000'),
    ]);

    // The bars: the category by name, both runs.
    await mouse.moveTo(plots[1].center);
    await tester.pump();
    expect(shown().header, 'p90');
    expect(shown().readings.map((e) => e.text), ['200', '250']);
  });

  test('a value between two points', () {
    final xs = <num>[0, 10, 20, 20, 30];
    final ys = [0.0, 100.0, 50.0, 80.0, double.nan];
    double? at(double x, ChartBetween between) =>
        chartValueAt(xs, (i) => ys[i], xs.length, x, between);

    expect(at(5, ChartBetween.line), 50);
    expect(at(5, ChartBetween.step), 0);
    expect(at(5, ChartBetween.none), isNull);
    expect(at(10, ChartBetween.none), 100);
    expect(at(12, ChartBetween.line), 90);
    // Two points on one x: the later one.
    expect(at(20, ChartBetween.line), 80);
    // No value next to a gap, and none outside the series.
    expect(at(25, ChartBetween.line), isNull);
    expect(at(25, ChartBetween.step), 80);
    expect(at(30, ChartBetween.line), isNull);
    expect(at(-1, ChartBetween.line), isNull);
    expect(at(31, ChartBetween.step), isNull);
    expect(chartValueAt(const [], (_) => 0, 0, 1, ChartBetween.line), isNull);
  });

  test('chart values as text', () {
    expect(chartNumber(148.874), '148.87');
    expect(chartNumber(397.5), '397.5');
    expect(chartNumber(14), '14');
    expect(chartNumber(100), '100');
    expect(chartNumber(-0.001), '0');
  });

  test('axis maxima move in coarse steps, with headroom', () {
    expect(stableAxisMax(0), 1);
    expect(stableAxisMax(940), 1000);
    expect(stableAxisMax(960), 2000);
    expect(stableAxisMax(180), 200);
    expect(stableAxisMax(230), 250);
    expect(stableAxisMax(16), 20);
    // Many live values share a maximum, so the range rarely changes.
    expect(
      {for (var v = 400.0; v < 900; v += 10) stableAxisMax(v)},
      {500.0, 1000.0},
    );
  });
}
