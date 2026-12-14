import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/execution/native_io.dart';
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/widgets/widgets.dart';
import 'package:zml_lab/features/benchmark/presentation/benchmark_view.dart';

void main() {
  // From the narrowest the terminal split allows to a full window, and short
  // windows too (below a minimum the view scrolls instead of overflowing).
  for (final (width, height) in [
    (340.0, 800.0),
    (520.0, 800.0),
    (650.0, 800.0),
    (900.0, 800.0),
    (1000.0, 800.0),
    (1100.0, 800.0),
    (1400.0, 800.0),
    (1700.0, 800.0),
    (340.0, 420.0),
    (900.0, 420.0),
  ]) {
    testWidgets('controls line up at ${width.toInt()}x${height.toInt()}', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, height);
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
            // An Overlay for the preset menu (the app's router provides one).
            builder: (context, _) => AppTheme(
              colors: AppColors.dark,
              child: Overlay(
                initialEntries: [
                  OverlayEntry(
                    builder: (context) => BenchmarkView(
                      jobId: 'layout',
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
      expect(tester.takeException(), isNull);

      // Fields by what they are (their order changes with the layout).
      Finder field(bool Function(AppTextField f) test) =>
          find.byWidgetPredicate((w) => w is AppTextField && test(w)).first;
      Rect rect(Finder f) => tester.getRect(f);
      final batchField = field(
        (f) => f.prefix == null && f.placeholder == null && f.suffix != null,
      );
      final batch = rect(batchField);
      final maxTokens = rect(field((f) => f.placeholder == '∞'));
      final contextSize = rect(field((f) => f.placeholder == 'off'));
      final temp = rect(field((f) => f.placeholder == 'auto'));
      // (Before the server's models are known.)
      final model = rect(field((f) => f.placeholder == 'from /v1/models'));
      final prompt = rect(field((f) => f.prefix == '>'));
      final reasoning = rect(field((f) => f.placeholder == 'default'));
      // The visible button (the first is a hidden copy reserving its width).
      final send = rect(find.widgetWithText(AppButton, 'Send batch').last);

      // The number fields line up, on one line or two of two.
      expect(maxTokens.top, closeTo(batch.top, 0.01));
      expect(contextSize.height, closeTo(batch.height, 0.01));
      expect(temp.top, closeTo(contextSize.top, 0.01));
      expect(temp.left, greaterThan(contextSize.right));
      if (width >= 480) {
        // One line: Batch, Max tokens, Context, Temp.
        expect(contextSize.top, closeTo(batch.top, 0.01));
        expect(contextSize.left, greaterThan(maxTokens.right));
      } else {
        // Two lines of two.
        expect(contextSize.top, greaterThan(batch.bottom));
        expect(contextSize.left, closeTo(batch.left, 0.01));
        expect(temp.right, closeTo(maxTokens.right, 0.01));
      }
      expect(maxTokens.height, closeTo(batch.height, 0.01));
      // Reasoning is a field's height and wider than the numbers (room for a
      // name like "minimal"): after them, or (narrowest) beside the model.
      expect(reasoning.height, closeTo(batch.height, 0.01));
      expect(reasoning.width, closeTo(140, 0.01));
      if (width >= 620) {
        expect(reasoning.top, closeTo(batch.top, 0.01));
        expect(reasoning.left, greaterThan(temp.right));
      } else {
        expect(reasoning.top, closeTo(model.top, 0.01));
        expect(reasoning.left, greaterThan(model.right));
        expect(reasoning.right, closeTo(width, 1));
      }
      // Send is exactly a field's height, on the model's line — narrowest,
      // on the line under it, the model then starting a line of its own.
      expect(send.height, closeTo(model.height, 0.01));
      if (width >= 620) {
        expect(send.top, closeTo(model.top, 0.01));
      } else {
        expect(send.top, greaterThan(model.bottom));
        expect(model.left, closeTo(0, 1));
      }
      // Very wide: the prompt joins the settings' line at the same height.
      if (width >= 1700) {
        expect(prompt.top, closeTo(batch.top, 0.01));
        expect(prompt.height, closeTo(batch.height, 0.01));
      } else {
        expect(prompt.bottom, lessThan(batch.top));
      }
      // No trailing gap: Send ends where the row ends (the settings fill it).
      expect(send.right, closeTo(width, 1));
      // Send follows the prompt on the one-row layout, the model otherwise,
      // with Ignore EOS between them; narrowest, Ignore EOS starts Send's
      // line. Batch always starts the settings at the left edge.
      final beforeSend = width >= 1700 ? prompt : model;
      final toggle = rect(find.widgetWithText(CheckToggle, 'Ignore EOS').last);
      expect(toggle.center.dy, closeTo(send.center.dy, 1));
      if (width >= 620) {
        expect(toggle.left - beforeSend.right, lessThan(20));
        expect(send.left - toggle.right, lessThan(20));
      } else {
        expect(toggle.left, closeTo(0, 1));
      }
      expect(batch.left, closeTo(0, 1));
      // Room for a 4-digit batch size beside the dropdown segment (120 px
      // on one line; an equal share of the row when stacked).
      expect(batch.width, greaterThanOrEqualTo(width >= 1130 ? 120 : 100));
      // Room for a model name, however the row wraps (~200 px in the app;
      // less here, the test font being much wider).
      expect(model.width, greaterThanOrEqualTo(100));

      // Stats form a grid: every label starts at one of the first row's
      // column edges, whether they fit on one line or wrap.
      final stats = [
        'AGGREGATE',
        'AVG / REQ',
        'COMPLETED',
        'MEDIAN TTFT',
        'ELAPSED',
      ].map((t) => tester.getRect(find.text(t))).toList();
      final firstRow = stats.where((r) => r.top == stats.first.top).toList();
      // Packed from the left at a fixed pitch, not spread across the bar.
      if (firstRow.length > 1) {
        expect(firstRow[1].left - firstRow[0].left, closeTo(132, 0.5));
      }
      final columns = firstRow.map((r) => r.left).toList();
      for (final r in stats) {
        expect(
          columns.any((x) => (x - r.left).abs() < 0.5),
          isTrue,
          reason: 'stat at ${r.left} is off the column grid $columns',
        );
      }

      // The dropdown segment (the field's right end, full height) opens the
      // presets; picking one fills the field. Tapped near its bottom edge, so
      // this also checks the whole segment is the target.
      await tester.ensureVisible(batchField);
      final b = tester.getRect(batchField);
      await tester.tapAt(Offset(b.right - 8, b.bottom - 4));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1024').last);
      await tester.pumpAndSettle();
      expect(tester.widget<AppTextField>(batchField).controller!.text, '1024');
      expect(find.text('512'), findsNothing); // the menu closed

      // Filled, Max tokens and Context show their × and still fit.
      for (final placeholder in ['∞', 'off']) {
        final f = field((f) => f.placeholder == placeholder);
        await tester.ensureVisible(f);
        await tester.enterText(
          find.descendant(of: f, matching: find.byType(EditableText)),
          placeholder == '∞' ? '32768' : '512k',
        );
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      expect(
        find.widgetWithIcon(AppIconButton, AppIcons.close),
        findsNWidgets(2),
      );
    });
  }
}
