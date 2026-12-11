import 'package:flutter/material.dart' show DefaultMaterialLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/widgets/widgets.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_entry.dart';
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

    // The second chart's button: that chart alone, the view grown to the
    // window, the runs' names still above it.
    await tester.tap(find.byIcon(AppIcons.fullscreen).at(1));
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

    // Its button brings the others back.
    await tester.tap(find.byIcon(AppIcons.exitFullscreen));
    await tester.pumpAndSettle();
    expect(find.byType(SfCartesianChart), findsNWidgets(3));
    expect(tester.getSize(find.byType(AppPanel)), panel);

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
