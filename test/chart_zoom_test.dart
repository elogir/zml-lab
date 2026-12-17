import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/widgets/chart_trackball.dart';
import 'package:zml_lab/core/widgets/chart_zoom.dart';
import 'package:zml_lab/features/perf/presentation/perf_charts.dart';
import 'package:zml_lab/models/perf_report.dart';

/// 0–120 s, as its axis, a point a second, its value the second it's at.
final _series = [
  for (var s = 0; s <= 120; s++)
    PerfSeriesPoint(elapsedMs: s * 1000, tps: s * 1.0, active: 8, requests: s),
];

void main() {
  late ScrollController scroll;

  Future<void> pump(WidgetTester tester, {bool live = false}) async {
    tester.view.physicalSize = const Size(900, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: AppTheme(
          colors: AppColors.dark,
          child: SingleChildScrollView(
            controller: scroll,
            child: Column(
              children: [
                SizedBox(
                  height: 300,
                  child: PerfSeriesChart(
                    series: _series,
                    value: (p) => p.tps,
                    color: const Color(0xFF3366FF),
                    live: live,
                  ),
                ),
                const SizedBox(height: 800),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Rect plot(WidgetTester tester) {
    final series = tester.allRenderObjects
        .whereType<CartesianSeriesRenderer<dynamic, dynamic>>()
        .first;
    return series.localToGlobal(Offset.zero) & series.size;
  }

  Future<TestGesture> mouse(WidgetTester tester) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    return mouse;
  }

  /// The second the readout shows with the pointer at [share] of the plot's
  /// width.
  Future<double?> secondAt(
    WidgetTester tester,
    TestGesture mouse,
    double share,
  ) async {
    final p = plot(tester);
    // The plot ends where the chart does: its last pixel, not the next one.
    await mouse.moveTo(Offset(p.left + (p.width - 1) * share, p.center.dy));
    await tester.pump();
    return tester
        .state<ChartTrackballState>(find.byType(ChartTrackball))
        .readout
        ?.x;
  }

  Future<void> drag(
    WidgetTester tester,
    TestGesture mouse,
    double from,
    double to,
  ) async {
    final p = plot(tester);
    Offset at(double share) => Offset(p.left + p.width * share, p.center.dy);
    await mouse.moveTo(at(from));
    await mouse.down(at(from));
    for (var i = 1; i <= 5; i++) {
      await mouse.moveTo(at(from + (to - from) * i / 5));
      await tester.pump();
    }
    await mouse.up();
    await tester.pumpAndSettle();
  }

  testWidgets('what is dragged across fills the chart, and again', (
    tester,
  ) async {
    await pump(tester);
    final m = await mouse(tester);
    expect(await secondAt(tester, m, 0), 0);
    expect(await secondAt(tester, m, 1), 120);

    await drag(tester, m, 0.25, 0.75);
    expect(await secondAt(tester, m, 0), 30);
    expect(await secondAt(tester, m, 0.5), 60);
    expect(await secondAt(tester, m, 1), 90);

    // Right to left as well, within what's shown.
    await drag(tester, m, 0.75, 0.25);
    expect(await secondAt(tester, m, 0), 45);
    expect(await secondAt(tester, m, 1), 75);

    // A double click shows all of it.
    await m.down(plot(tester).center);
    await m.up();
    await tester.pump(const Duration(milliseconds: 60));
    await m.down(plot(tester).center);
    await m.up();
    await tester.pumpAndSettle();
    expect(await secondAt(tester, m, 0), 0);
    expect(await secondAt(tester, m, 1), 120);
    expect(tester.takeException(), isNull);
  });

  test('a zoom starts on a round tick and ends where the drag did', () {
    ({double min, double max, double step}) range(double a, double b) {
      final r = chartRange(a, b);
      double short(double v) => double.parse(v.toStringAsFixed(6));
      return (min: short(r.min), max: short(r.max), step: short(r.step));
    }

    expect(range(6.513, 13.1), (min: 6, max: 13.1, step: 1));
    expect(range(30, 90), (min: 30, max: 90, step: 10));
    expect(range(70.36, 131), (min: 70, max: 131, step: 10));
    expect(range(29.8, 90), (min: 30, max: 90, step: 10));
    expect(range(0.42, 0.61), (min: 0.4, max: 0.61, step: 0.05));
  });

  test('the height fits what a zoom shows', () {
    ({double min, double max}) height(
      List<(double, double)> line, {
      double from = 10,
      double to = 20,
      ChartBetween between = ChartBetween.line,
    }) {
      final r = fittedRange(chartRange(from, to), [line], between: between);
      return (min: r.min, max: r.max);
    }

    List<(double, double)> line(double Function(double x) y) => [
      for (var x = 0.0; x <= 30; x++) (x, y(x)),
    ];
    // A dip in a steady run, which a scale from 0 would flatten; what's
    // outside the zoom doesn't count.
    expect(height(line((x) => x < 5 ? 0 : (x == 15 ? 2400 : 2800))), (
      min: 2400,
      max: 2800,
    ));
    // Next to nothing stays next to nothing.
    final steady = height(line((x) => x % 2 == 0 ? 2800 : 2801));
    expect(steady.max - steady.min, greaterThan(100));
    expect(steady.min, lessThan(2800));
    expect(height(line((_) => 0)).min, 0);
    expect(height(line((x) => x * 100)), (min: 1000, max: 2000));
    // Between two points, where a line still has a height.
    expect(height([(0, 0), (100, 100)], from: 40, to: 60), (min: 40, max: 60));
    final held = height(
      [(0, 8), (100, 2)],
      from: 40,
      to: 60,
      between: ChartBetween.step,
    );
    expect(held.min, closeTo(7.8, 1e-9));
    expect(held.max, closeTo(8.2, 1e-9));
  });

  testWidgets('the readout follows the drag, which stays in the plot', (
    tester,
  ) async {
    await pump(tester);
    final m = await mouse(tester);
    final p = plot(tester);
    await m.moveTo(p.center);
    await m.down(p.center);
    await m.moveTo(p.center + Offset(p.width / 4, 0));
    await tester.pump();
    expect(
      tester.state<ChartTrackballState>(find.byType(ChartTrackball)).readout!.x,
      90,
    );
    await m.moveTo(Offset(p.right + 200, p.center.dy));
    await m.up();
    await tester.pumpAndSettle();
    expect(await secondAt(tester, m, 0), 60);
    expect(await secondAt(tester, m, 1), 120);
  });

  testWidgets('a click, or a drag from outside the plot, does nothing', (
    tester,
  ) async {
    await pump(tester);
    final m = await mouse(tester);
    final p = plot(tester);
    await m.moveTo(p.center);
    await m.down(p.center);
    await m.moveTo(p.center + const Offset(2, 0));
    await m.up();
    await tester.pumpAndSettle();
    // From the time labels, under it.
    await m.moveTo(p.bottomLeft + const Offset(100, 12));
    await m.down(p.bottomLeft + const Offset(100, 12));
    await m.moveTo(p.bottomLeft + const Offset(400, 12));
    await m.up();
    await tester.pumpAndSettle();
    expect(await secondAt(tester, m, 0), 0);
    expect(await secondAt(tester, m, 1), 120);
  });

  testWidgets('the page still scrolls over it, by wheel or trackpad', (
    tester,
  ) async {
    await pump(tester);
    final center = plot(tester).center;
    final wheel = TestPointer(1, PointerDeviceKind.mouse)..hover(center);
    await tester.sendEventToBinding(wheel.scroll(const Offset(0, 60)));
    await tester.pumpAndSettle();
    expect(scroll.offset, 60);
    final trackpad = await tester.createGesture(
      kind: PointerDeviceKind.trackpad,
    );
    await trackpad.panZoomStart(center);
    await trackpad.panZoomUpdate(center, pan: const Offset(0, -80));
    await trackpad.panZoomEnd();
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(100));
  });

  testWidgets('a chart that still grows doesn\'t zoom', (tester) async {
    await pump(tester, live: true);
    expect(find.byType(ChartZoom), findsNothing);
    final m = await mouse(tester);
    await drag(tester, m, 0.2, 0.6);
    expect(await secondAt(tester, m, 0), 0);
    expect(await secondAt(tester, m, 1), 120);
  });
}
