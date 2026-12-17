import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart'
    show DefaultCupertinoLocalizations;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;

import '../core/theme/app_theme.dart';
import '../core/util/format.dart';
import '../core/util/snapshot.dart';
import '../core/widgets/widgets.dart';
import '../features/benchmark/presentation/benchmark_charts.dart';
import '../features/perf/presentation/perf_report_view.dart';
import '../features/saved_benchmarks/domain/saved_entry.dart';
import '../features/saved_benchmarks/presentation/compare_view.dart';
import '../features/saved_benchmarks/presentation/run_details_summary.dart';
import '../features/saved_benchmarks/presentation/run_notes.dart';
import '../models/run_meta.dart';
import 'cli_error.dart';

/// [entry] as a PNG: its title, then what the app shows of it — a perf run's
/// report, a chat benchmark's numbers and charts. It's [pixels] wide, or as
/// wide as reads well.
Future<Uint8List> runPicture(
  SavedEntry entry, {
  required AppColors colors,
  int? pixels,
}) => drawOffscreen(
  _RunPicture(entry),
  colors: colors,
  // Any narrower and the report's tables would scroll, cut off in a picture.
  least: 860,
  pixels: pixels,
);

/// [entries] side by side as a PNG, as the app's Compare has them: the table
/// against the first one, and the charts. [pixels] as for [runPicture].
Future<Uint8List> comparePicture(
  List<SavedEntry> entries, {
  required AppColors colors,
  int? pixels,
}) => drawOffscreen(
  ComparePicture(entries: entries),
  colors: colors,
  least: ComparePicture.widthFor(entries.length),
  pixels: pixels,
);

/// [png], [width] pixels wide, cut in strips to show one under the other:
/// each some [rowHeight]-pixel rows, at most [most]. The last one is filled
/// up with [background] to whole rows.
Future<List<({Uint8List png, int rows})>> cutInStrips(
  Uint8List png, {
  required int width,
  required int rowHeight,
  required int most,
  required Color background,
}) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  try {
    // Drawn to this width, give or take a pixel of rounding.
    final scale = width / image.width;
    final rows = (image.height * scale / rowHeight).ceil();
    final strips = <({Uint8List png, int rows})>[];
    for (var row = 0; row < rows; row += most) {
      final n = math.min(most, rows - row);
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..drawColor(background, BlendMode.src)
        ..translate(0, -row * rowHeight.toDouble())
        ..scale(scale)
        ..drawImage(image, Offset.zero, Paint());
      final picture = recorder.endRecording();
      final strip = await picture.toImage(width, n * rowHeight);
      picture.dispose();
      final bytes = await strip.toByteData(format: ui.ImageByteFormat.png);
      strip.dispose();
      strips.add((png: bytes!.buffer.asUint8List(), rows: n));
    }
    return strips;
  } finally {
    image.dispose();
    codec.dispose();
  }
}

class _RunPicture extends StatelessWidget {
  const _RunPicture(this.entry);

  final SavedEntry entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final (String where, RunDetails details) = switch (e) {
      PerfEntry(:final report) => (report.endpoint, report.details),
      ChatEntry(:final benchmark) => (benchmark.endpoint, benchmark.details),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(e.name, style: context.text.title),
        const SizedBox(height: AppSpacing.xs),
        Text(
          [
            where,
            if (e.model.isNotEmpty) modelLabel(e.model),
            formatDay(e.createdAt),
          ].join('  ·  '),
          style: context.text.monoSmall,
        ),
        RunDetailsSummary(
          details: details,
          hardware: e is PerfEntry ? e.hardwareLabel : null,
        ),
        const SizedBox(height: AppSpacing.lg),
        ...switch (e) {
          PerfEntry(:final report) => [
            PerfReportView(report: report, picture: true),
          ],
          ChatEntry(:final benchmark) => [
            AppPanel(
              color: context.colors.surfaceMuted,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: StatGrid(
                cellWidth: 160,
                children: [
                  _stat(context, 'AGGREGATE', e.throughput, 'tok/s'),
                  _stat(
                    context,
                    'AVG / REQ',
                    benchmark.averageTokensPerSecond,
                    'tok/s',
                  ),
                  _stat(
                    context,
                    'COMPLETED',
                    benchmark.completed,
                    '/ ${benchmark.batchSize}',
                  ),
                  _stat(context, 'MEDIAN TTFT', benchmark.medianTtftMs, 'ms'),
                  _stat(context, 'ELAPSED', e.seconds, 's'),
                ],
              ),
            ),
            if (benchmark.notes.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              RunNotes(benchmark.notes, picture: true),
            ],
            if (benchmark.samples.length >= 2) ...[
              const SizedBox(height: AppSpacing.lg),
              BenchmarkCharts(samples: benchmark.samples, scrolls: false),
            ],
          ],
        },
      ],
    );
  }

  Widget _stat(BuildContext context, String label, num value, String unit) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.text.columnHeader),
          const SizedBox(height: AppSpacing.xs),
          Text.rich(
            TextSpan(
              text: value is int ? '$value' : value.toStringAsFixed(1),
              style: context.text.mono.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              children: [
                TextSpan(text: ' $unit', style: context.text.monoSmall),
              ],
            ),
          ),
        ],
      );
}

/// Draws [child] as tall as it needs, and returns the picture: no window,
/// nothing on screen. The picture is [pixels] wide; when that's too few to
/// give [child] its [least] width (in logical pixels), everything in it is
/// smaller instead.
Future<Uint8List> drawOffscreen(
  Widget child, {
  required AppColors colors,
  required double least,
  int? pixels,
}) async {
  const margin = 24.0;
  // Two pixels per logical one, unless that leaves too little room.
  final width = math.max(
    least,
    pixels == null ? 1100.0 : pixels / 2 - 2 * margin,
  );
  final pixelRatio = pixels == null ? 2.0 : pixels / (width + 2 * margin);
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final previous = FlutterError.onError;
  FlutterErrorDetails? failed;
  FlutterError.onError = (details) => failed ??= details;
  final picture = GlobalKey(debugLabel: 'offscreen picture');
  try {
    runWidget(
      View(
        view: _OffscreenView(Size(width, 800), pixelRatio),
        child: WidgetsApp(
          color: colors.window,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: const [
            DefaultMaterialLocalizations.delegate,
            DefaultCupertinoLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          builder: (context, _) => AppTheme(
            colors: colors,
            child: Builder(
              builder: (context) => DefaultTextStyle(
                style: context.text.body,
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: RepaintBoundary(key: picture, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Nothing asks for frames without a screen, so they're made here: charts
    // measure themselves, then draw.
    var now = Duration.zero;
    Future<void> frames(int n) async {
      for (var i = 0; i < n; i++) {
        // Lets runWidget's timer, and what the last frame started, run.
        await Future<void>.delayed(const Duration(milliseconds: 1));
        binding
          ..handleBeginFrame(now += const Duration(milliseconds: 16))
          ..handleDrawFrame();
      }
    }

    await frames(7);
    if (failed case final f?) {
      throw CliError("couldn't draw the picture: ${f.exception}");
    }
    return await snapshotPng(
      [picture],
      background: colors.window,
      padding: margin,
      pixelRatio: pixelRatio,
    );
  } finally {
    FlutterError.onError = previous;
  }
}

/// A view that's only there to be laid out in.
class _OffscreenView implements ui.FlutterView {
  _OffscreenView(this._size, this.devicePixelRatio);

  final Size _size;

  @override
  final double devicePixelRatio;

  /// No view the engine makes has it.
  @override
  int get viewId => 0x7a6d6c;

  @override
  ui.PlatformDispatcher get platformDispatcher =>
      ui.PlatformDispatcher.instance;

  @override
  Size get physicalSize => _size * devicePixelRatio;

  @override
  ui.ViewConstraints get physicalConstraints =>
      ui.ViewConstraints.tight(physicalSize);

  @override
  ui.ViewPadding get padding => ui.ViewPadding.zero;

  @override
  ui.ViewPadding get viewInsets => ui.ViewPadding.zero;

  @override
  ui.ViewPadding get viewPadding => ui.ViewPadding.zero;

  @override
  ui.ViewPadding get systemGestureInsets => ui.ViewPadding.zero;

  @override
  ui.GestureSettings get gestureSettings => const ui.GestureSettings();

  @override
  List<ui.DisplayFeature> get displayFeatures => const [];

  @override
  ui.DisplayCornerRadii? get displayCornerRadii => null;

  @override
  ui.Display get display => platformDispatcher.displays.first;

  @override
  void render(ui.Scene scene, {Size? size}) {}

  @override
  void updateSemantics(ui.SemanticsUpdate update) {}

  // A getter a later Flutter adds: an error that names it.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
