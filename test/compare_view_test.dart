import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/widgets/widgets.dart';
import 'package:zml_lab/features/perf/presentation/perf_charts.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_entry.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/compare_charts.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/compare_view.dart';

import 'fixtures/saved_runs.dart';

/// Opens Compare on [entries], in a 1200×800 window.
Future<void> _open(WidgetTester tester, List<SavedEntry> entries) async {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: WidgetsApp(
        color: const Color(0xFF000000),
        localizationsDelegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
        builder: (context, child) =>
            AppTheme(colors: AppColors.dark, child: child!),
        home: const SizedBox.expand(key: Key('home')),
      ),
    ),
  );
  showCompare(tester.element(find.byKey(const Key('home'))), entries);
  await tester.pumpAndSettle();
}

List<SavedEntry> _runs() => [
  PerfEntry(
    perfReport(
      'a',
      name: 'first run',
      tps: 1000,
      ttftP50: 400,
      createdAt: DateTime(2026, 10, 1),
    ),
  ),
  PerfEntry(
    perfReport(
      'b',
      name: 'second run',
      tps: 500,
      ttftP50: 300,
      createdAt: DateTime(2026, 10, 2),
    ),
  ),
];

void main() {
  testWidgets('a chart fills the window, and goes back among the others', (
    tester,
  ) async {
    await _open(tester, _runs());
    expect(find.byType(SfCartesianChart), findsNWidgets(3));
    final small = tester.getSize(find.byType(SfCartesianChart).first);
    final panel = tester.getSize(find.byType(AppPanel));

    // The second chart's button: the chart grows out of its place as the
    // view grows to the window, the others fading behind it…
    final from = tester.getRect(
      find.ancestor(
        of: find.text('Requests in flight'),
        matching: find.byType(PerfChartCard),
      ),
    );
    Rect alone() => tester.getRect(find.byType(CompareChartCard).last);
    await tester.tap(find.byIcon(AppIcons.fullscreen).at(1));
    await tester.pump();
    expect(alone(), from);
    final sizes = <Size>[];
    final panels = <double>[];
    for (var i = 0; i < 40 && tester.binding.hasScheduledFrame; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      sizes.add(alone().size);
      panels.add(tester.getSize(find.byType(AppPanel)).width);
      expect(tester.takeException(), isNull);
    }
    expect(sizes.length, greaterThan(8), reason: 'not in one step');
    for (var i = 1; i < sizes.length; i++) {
      expect(sizes[i].width, greaterThanOrEqualTo(sizes[i - 1].width));
      expect(sizes[i].height, greaterThanOrEqualTo(sizes[i - 1].height));
      expect(panels[i], greaterThanOrEqualTo(panels[i - 1]));
    }
    expect(sizes.first.width, lessThan(from.width * 1.2));
    // …to that chart alone, the runs' names still above it.
    await tester.pumpAndSettle();
    expect(find.byType(SfCartesianChart), findsOneWidget);
    expect(find.text('Requests in flight'), findsOneWidget);
    expect(find.text('Throughput'), findsNothing);
    expect(find.text('first run'), findsOneWidget);
    expect(find.text('second run'), findsOneWidget);
    final big = tester.getSize(find.byType(SfCartesianChart));
    expect(big.width, greaterThan(1000));
    expect(big.height, greaterThan(500));
    expect(big.height, greaterThan(small.height * 2));
    expect(
      tester.getSize(find.byType(AppPanel)).width,
      greaterThan(panel.width),
    );
    expect(tester.takeException(), isNull);

    // Its button brings the others back: it shrinks to where it came from.
    await tester.tap(find.byIcon(AppIcons.exitFullscreen));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    final midway = alone().size;
    expect(midway.width, inExclusiveRange(from.width, big.width));
    await tester.pump(const Duration(milliseconds: 120));
    expect(alone().width, lessThan(midway.width));
    await tester.pumpAndSettle();
    expect(find.byType(SfCartesianChart), findsNWidgets(3));
    expect(tester.getSize(find.byType(AppPanel)), panel);
    expect(
      tester.getRect(
        find.ancestor(
          of: find.text('Requests in flight'),
          matching: find.byType(PerfChartCard),
        ),
      ),
      from,
    );

    // So does Escape — which only then closes the view.
    await tester.tap(find.byIcon(AppIcons.fullscreen).first);
    await tester.pumpAndSettle();
    expect(find.byType(SfCartesianChart), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(SfCartesianChart), findsNWidgets(3));
    expect(find.text('Comparing 2 perf reports'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Comparing 2 perf reports'), findsNothing);
  });

  testWidgets('the picture of a chart that fills the window is that chart', (
    tester,
  ) async {
    await _open(tester, _runs());
    // What the copy button would put on the clipboard, in pixels.
    Future<Size> picture() async {
      final button = tester.widget<CopyImageButton>(
        find.byType(CopyImageButton),
      );
      final image = await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(await button.pngBuilder());
        return (await codec.getNextFrame()).image;
      });
      return Size(image!.width.toDouble(), image.height.toDouble());
    }

    Size part(String label) => tester.getSize(
      find.byWidgetPredicate(
        (w) => w is RepaintBoundary && '${w.key}'.contains(label),
      ),
    );

    // All of them: the names over the whole grid.
    expect(find.text('Copy graphs'), findsOneWidget);
    final names = part('compare names');
    final grid = part('compare content');
    expect(
      await picture(),
      Size((names.width + 32) * 2, (names.height + grid.height + 32) * 2),
    );

    // One alone: the names over that chart, and none of the others.
    await tester.tap(find.byIcon(AppIcons.fullscreen).at(1));
    await tester.pumpAndSettle();
    expect(find.text('Copy graph'), findsOneWidget);
    expect(find.text('Copy graphs'), findsNothing);
    final wide = part('compare names');
    final chart = part('compare chart alone');
    expect(chart, tester.getSize(find.byType(CompareChartCard).last));
    expect(
      await picture(),
      Size(
        (wide.width + 32) * 2,
        (wide.height + AppSpacing.lg + chart.height + 32) * 2,
      ),
    );

    // Back among the others: all of them again.
    await tester.tap(find.byIcon(AppIcons.exitFullscreen));
    await tester.pumpAndSettle();
    expect(find.text('Copy graphs'), findsOneWidget);
    expect(
      await picture(),
      Size((names.width + 32) * 2, (names.height + grid.height + 32) * 2),
    );
  });

  testWidgets('a click on a run takes it out of the charts, or back in', (
    tester,
  ) async {
    await _open(tester, _runs());
    // What every chart in sight draws, by run.
    List<String> drawn() {
      final names = <String>[];
      void visit(RenderObject o) {
        if (o is CartesianSeriesRenderer<dynamic, dynamic>) names.add(o.name);
        o.visitChildren(visit);
      }

      for (final chart in find.byType(SfCartesianChart).evaluate()) {
        visit(chart.renderObject!);
      }
      return names..sort();
    }

    // The y axis' top label of the first chart (Throughput).
    double top() =>
        (tester
                    .widget<SfCartesianChart>(
                      find.byType(SfCartesianChart).first,
                    )
                    .primaryYAxis
                as NumericAxis)
            .maximum!;
    const first = 'first run';
    const second = 'second run';
    expect(drawn(), [first, first, first, second, second, second]);
    expect(top(), 2000);

    await tester.tap(find.text(first));
    await tester.pumpAndSettle();
    expect(drawn(), [second, second, second]);
    expect(find.text('hidden'), findsOneWidget);
    // The axes fit what's left: 500 tok/s rather than 1000.
    expect(top(), 1000);
    // One run always stays.
    await tester.tap(find.text(second));
    await tester.pumpAndSettle();
    expect(drawn(), [second, second, second]);

    // A chart alone leaves it out too.
    await tester.tap(find.byIcon(AppIcons.fullscreen).first);
    await tester.pumpAndSettle();
    expect(drawn(), [second]);
    await tester.tap(find.text(first));
    await tester.pumpAndSettle();
    expect(drawn(), [first, second]);
    await tester.tap(find.byIcon(AppIcons.exitFullscreen));
    await tester.pumpAndSettle();
    expect(drawn(), [first, first, first, second, second, second]);
    expect(find.text('hidden'), findsNothing);

    // The table keeps every run, hidden from the charts or not: there a
    // click picks the baseline.
    await tester.tap(find.text(second));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Table'));
    await tester.pumpAndSettle();
    expect(find.text('hidden'), findsNothing);
    expect(find.text('1000.0 tok/s'), findsOneWidget);
    expect(find.text('500.0 tok/s'), findsOneWidget);
    expect(find.text('−50.0%'), findsOneWidget);
    await tester.tap(find.text(second));
    await tester.pumpAndSettle();
    expect(find.text('+100.0%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a name cut short shows whole under the pointer', (tester) async {
    const long =
        'a saved run with a name far too long for the column it is given '
        'in a comparison of two';
    await _open(tester, [
      _runs().first,
      PerfEntry(
        perfReport('b', name: long, tps: 500, createdAt: DateTime(2026, 10, 2)),
      ),
    ]);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);

    // The name is there once, cut to its column.
    expect(find.text(long), findsOneWidget);
    final column = tester.getSize(find.text(long));
    expect(column.width, lessThan(600));

    // The pointer rests on it: the whole name, in a box under it, inside
    // the window.
    await mouse.moveTo(tester.getCenter(find.text(long)));
    await tester.pump();
    expect(find.text(long), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(long), findsNWidgets(2));
    final name = tester.getRect(find.text(long).first);
    final whole = tester.getRect(find.text(long).last);
    expect(whole.top, greaterThan(name.bottom));
    expect(whole.left, greaterThanOrEqualTo(0));
    expect(whole.right, lessThanOrEqualTo(1200));
    expect(whole.height, greaterThan(name.height), reason: 'on several lines');

    // It leaves with the pointer.
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(find.text(long), findsOneWidget);

    // A name that fits has nothing more to show.
    await mouse.moveTo(tester.getCenter(find.text('first run')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('first run'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the table leaves a chart that filled the window', (
    tester,
  ) async {
    await _open(tester, _runs());
    final panel = tester.getSize(find.byType(AppPanel));
    await tester.tap(find.byIcon(AppIcons.fullscreen).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Table'));
    await tester.pumpAndSettle();
    expect(find.text('SETUP'), findsOneWidget);
    expect(tester.getSize(find.byType(AppPanel)), panel);
    // Back on the charts: all of them.
    await tester.tap(find.text('Charts'));
    await tester.pumpAndSettle();
    expect(find.byType(SfCartesianChart), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}
