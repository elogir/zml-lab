import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/execution/native_io.dart';
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/util/image_clipboard.dart';
import 'package:zml_lab/core/util/snapshot.dart';
import 'package:zml_lab/features/benchmark/application/benchmark_controller.dart';
import 'package:zml_lab/features/benchmark/presentation/benchmark_view.dart';
import 'package:zml_lab/models/benchmark.dart';

/// A batch that has finished, not saved.
class _FinishedRun extends BenchmarkController {
  @override
  BenchmarkRun build(String jobId) => const BenchmarkRun(
    prompt: 'hi',
    batchSize: 2,
    requests: [
      BenchmarkRequest(
        index: 0,
        status: BenchmarkRequestStatus.done,
        text: 'hello',
        tokens: 40,
        tokensPerSecond: 20,
        ttftMs: 100,
        latencyMs: 2000,
      ),
      BenchmarkRequest(
        index: 1,
        status: BenchmarkRequestStatus.done,
        text: 'hello',
        tokens: 40,
        tokensPerSecond: 22,
        ttftMs: 120,
        latencyMs: 2000,
      ),
    ],
    samples: [
      BenchmarkSample(elapsedMs: 0, tps: 0, avgTps: 0, tokens: 0),
      BenchmarkSample(elapsedMs: 1000, tps: 40, avgTps: 20, tokens: 40),
      BenchmarkSample(elapsedMs: 2000, tps: 42, avgTps: 21, tokens: 80),
    ],
    frozenAggregate: 42,
  );
}

void main() {
  testWidgets('the Charts view of an unsaved run copies its graphs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          benchmarkControllerProvider('copy').overrideWith(_FinishedRun.new),
        ],
        child: WidgetsApp(
          color: const Color(0xFF000000),
          localizationsDelegates: const [
            DefaultMaterialLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          builder: (context, _) => AppTheme(
            colors: AppColors.dark,
            child: Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (context) => BenchmarkView(
                    jobId: 'copy',
                    jobName: 'x',
                    jobDescription: '',
                    machineName: 'local',
                    endpoint: '127.0.0.1:8000',
                    target: ChatEndpoint.hostPort('127.0.0.1', 8000),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // The grid has no graphs to copy.
    expect(find.text('Copy graphs'), findsNothing);
    await tester.tap(find.text('Charts'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Aggregate throughput'), findsOneWidget);
    expect(
      find.text('Copy graphs'),
      canCopyImages ? findsOneWidget : findsNothing,
    );

    // The picture is of both charts, at twice the size with a margin.
    final charts = find.byWidgetPredicate(
      (w) => w is RepaintBoundary && '${w.key}'.contains('benchmark charts'),
    );
    final key = tester.widget<RepaintBoundary>(charts).key! as GlobalKey;
    final size = tester.getSize(charts);
    final image = await tester.runAsync(() async {
      final png = await snapshotPng([key], background: AppColors.dark.window);
      final codec = await ui.instantiateImageCodec(png);
      return (await codec.getNextFrame()).image;
    });
    expect(image!.width, (size.width + 32) * 2);
    expect(image.height, (size.height + 32) * 2);
    // Both cards, though the view may show only part of them.
    expect(size.height, greaterThan(2 * 240));
    expect(tester.takeException(), isNull);
  });
}
