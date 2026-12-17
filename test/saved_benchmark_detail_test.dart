import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/util/image_clipboard.dart';
import 'package:zml_lab/core/util/snapshot.dart';
import 'package:zml_lab/features/saved_benchmarks/application/saved_benchmarks_providers.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/saved_benchmark_detail.dart';
import 'package:zml_lab/models/benchmark.dart';
import 'package:zml_lab/models/saved_benchmark.dart';

import 'fixtures/saved_runs.dart';

void main() {
  // A prompt long enough to fill most of the popup, eight responses and a
  // time series. (A short tok/s: the test font's wide digits would spill
  // out of a stat's cell.)
  final benchmark = chatBenchmark('long prompt', tps: 20).copyWith(
    prompt: [for (var i = 0; i < 14; i++) 'line $i of the prompt'].join('\n'),
    requests: [
      for (var i = 0; i < 8; i++)
        BenchmarkRequest(
          index: i,
          status: BenchmarkRequestStatus.done,
          text: 'reply $i',
          tokens: 40,
          tokensPerSecond: 20,
          ttftMs: 100,
          latencyMs: 2000,
        ),
    ],
    samples: const [
      BenchmarkSample(elapsedMs: 0, tps: 0, avgTps: 0, tokens: 0),
      BenchmarkSample(elapsedMs: 1000, tps: 40, avgTps: 20, tokens: 40),
      BenchmarkSample(elapsedMs: 2000, tps: 42, avgTps: 21, tokens: 80),
    ],
  );

  // What the saved runs' stream emits while the popup is open.
  late StreamController<List<SavedBenchmark>> saved;
  setUp(() => saved = StreamController.broadcast());
  tearDown(() => saved.close());

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          savedBenchmarksStreamProvider.overrideWith((ref) => saved.stream),
        ],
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
    showSavedBenchmarkDetail(
      tester.element(find.byKey(const Key('home'))),
      benchmark,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('everything under the title scrolls; the switch stays', (
    tester,
  ) async {
    await open(tester);
    expect(tester.takeException(), isNull);
    final scroll = find.byType(CustomScrollView);
    final title = tester.getTopLeft(find.text('long prompt')).dy;
    // The numbers and the long prompt fill the popup: the responses and
    // their switch start below it.
    expect(find.text('AGGREGATE').hitTestable(), findsOneWidget);
    expect(find.text('Charts'), findsNothing);
    expect(find.text('reply 0'), findsNothing);

    // Scrolled, they go up and out; the title stays, and the switch stops
    // at the top of the scrolled part.
    await tester.drag(scroll, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('long prompt')).dy, title);
    expect(find.text('AGGREGATE'), findsNothing);
    final top = tester.getTopLeft(scroll).dy;
    final pinned = tester.getRect(find.text('Charts'));
    expect(pinned.top, greaterThanOrEqualTo(top));
    expect(pinned.top, lessThan(top + 16));
    // To the end: the last response (its number) is reached, under the
    // switch, which hasn't moved.
    await tester.drag(scroll, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Charts')), pinned);
    expect(tester.getTopLeft(find.text('07')).dy, greaterThan(pinned.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an open run follows what zml-lab edit changes', (tester) async {
    await open(tester);
    expect(find.text('4x TPU v7x'), findsNothing);
    saved.add([
      chatBenchmark('another'),
      benchmark.copyWith(name: 'renamed', hardware: '4x TPU v7x'),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('renamed'), findsOneWidget);
    expect(find.text('4x TPU v7x'), findsOneWidget);
    // Deleted there, it stays up here.
    saved.add(const []);
    await tester.pumpAndSettle();
    expect(find.text('renamed'), findsOneWidget);
  });

  testWidgets('the Charts view copies its graphs', (tester) async {
    await open(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Copy graphs'), findsNothing);
    await tester.tap(find.text('Charts'));
    await tester.pumpAndSettle();
    expect(find.text('Aggregate throughput'), findsOneWidget);
    expect(
      find.text('Copy graphs'),
      canCopyImages ? findsOneWidget : findsNothing,
    );

    // The picture has both charts, though the popup shows less.
    final charts = find.byWidgetPredicate(
      (w) => w is RepaintBoundary && '${w.key}'.contains('saved benchmark'),
    );
    final key = tester.widget<RepaintBoundary>(charts).key! as GlobalKey;
    final size = tester.getSize(charts);
    expect(size.height, greaterThan(2 * 240));
    final image = await tester.runAsync(() async {
      final png = await snapshotPng([key], background: AppColors.dark.surface);
      final codec = await ui.instantiateImageCodec(png);
      return (await codec.getNextFrame()).image;
    });
    expect(image!.width, (size.width + 32) * 2);
    expect(image.height, (size.height + 32) * 2);

    // Both are reached by scrolling the popup.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Average per request').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
