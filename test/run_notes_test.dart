import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/widgets/widgets.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_files.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/edit_run_dialog.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/run_notes.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/save_run_dialog.dart';
import 'package:zml_lab/models/run_meta.dart';

import 'fixtures/saved_runs.dart';

void main() {
  /// An app of [size] showing [home]; returns a context to open dialogs from.
  Future<BuildContext> app(
    WidgetTester tester, {
    Size size = const Size(1240, 800),
    Widget home = const SizedBox(),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late BuildContext context;
    await tester.pumpWidget(
      WidgetsApp(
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
        home: Builder(
          builder: (c) {
            context = c;
            return SingleChildScrollView(child: home);
          },
        ),
      ),
    );
    return context;
  }

  String lines(int n) => [for (var i = 1; i <= n; i++) '--flag-$i'].join('\n');
  Finder notesField() => find.byType(AppTextField).last;

  testWidgets('a command opens on its first lines and copies whole', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    await app(tester, home: RunNotes(lines(13)));
    final folded = tester.getSize(find.byType(RunNotes)).height;
    // Fading out, which says there's more.
    expect(find.byType(ShaderMask), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pump(const Duration(seconds: 2));
    expect(copied, [lines(13)]);

    await tester.tap(find.text('Show all 13 lines'));
    await tester.pump();
    expect(tester.getSize(find.byType(RunNotes)).height, greaterThan(folded));
    expect(find.byType(ShaderMask), findsNothing);
    await tester.tap(find.text('Show less'));
    await tester.pump();
    expect(tester.getSize(find.byType(RunNotes)).height, folded);
  });

  testWidgets('short notes, and those in a picture, show whole', (
    tester,
  ) async {
    await app(tester, home: RunNotes(lines(4)));
    expect(find.textContaining('Show all'), findsNothing);
    expect(tester.widget<Text>(find.text(lines(4))).maxLines, isNull);

    await app(tester, home: RunNotes(lines(50), picture: true));
    expect(tester.widget<Text>(find.text(lines(50))).maxLines, isNull);
    expect(find.byType(AppButton), findsNothing);
  });

  testWidgets('saving asks for the name and the notes', (tester) async {
    final context = await app(tester);
    ({String name, String notes})? saved;
    showSaveRunDialog(
      context,
      title: 'Save benchmark',
      defaultName: 'local:8000',
    ).then((s) => saved = s);
    await tester.pumpAndSettle();
    await tester.enterText(notesField(), '${lines(3)}\n');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, (name: 'local:8000', notes: lines(3)));
  });

  testWidgets('the box grows with the notes, as far as the window lets it', (
    tester,
  ) async {
    Future<double> height(Size size, String notes) async {
      final context = await app(tester, size: size);
      showEditRunDialog(
        context,
        meta: RunDetails(label: 'run', notes: notes).toMeta(),
        sentModel: 'Qwen/Qwen3-8B',
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The buttons stay in the window.
      expect(tester.getRect(find.text('Save')).bottom, lessThan(size.height));
      final height = tester.getSize(notesField()).height;
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      return height;
    }

    const large = Size(1600, 1200), smallest = Size(960, 640);
    final short = await height(large, '');
    expect(await height(large, lines(20)), greaterThan(short));
    expect(await height(smallest, lines(100)), greaterThan(100));
  });

  test('notes go over the run file\'s, which has none when saved', () {
    final report = perfReport('p').copyWith(name: 'run', notes: lines(2));
    expect(perfShownMeta(report)['notes'], lines(2));
    expect(perfShownMeta(perfReport('p')), isNot(contains('notes')));
  });
}
