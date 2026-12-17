import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/util/snapshot.dart';
import 'package:zml_lab/core/widgets/widgets.dart';
import 'package:zml_lab/features/machines/application/machines_providers.dart';
import 'package:zml_lab/features/perf/domain/run_recorder_types.dart';
import 'package:zml_lab/features/saved_benchmarks/application/saved_benchmarks_providers.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/saved_benchmarks_screen.dart';
import 'package:zml_lab/features/saved_benchmarks/presentation/saved_table.dart';
import 'package:zml_lab/features/settings/application/settings_controller.dart';
import 'package:zml_lab/models/settings.dart' show SavedView;
import 'package:zml_lab/repositories/settings_repository.dart';

import 'fixtures/memory_settings.dart';
import 'fixtures/saved_runs.dart';

/// Notes the files it's given to import, and says they all went in.
class _Importer extends SavedBrowser {
  final files = <String>[];

  @override
  Future<RunImport> importRuns(Iterable<String> files) async {
    this.files.addAll(files);
    return RunImport()..imported.addAll(files);
  }
}

/// The unsaved runs, without their files.
class _Unsaved extends UnsavedFiles {
  _Unsaved(this.files);

  final List<UnsavedRunFile> files;

  @override
  List<UnsavedRunFile> build() => files;

  @override
  void refresh() {}
}

void main() {
  final reports = [
    perfReport(
      'gb300 qwen c64',
      model: 'Qwen/Qwen3-8B',
      concurrency: 64,
      tps: 3000,
      ttftP50: 400,
      createdAt: DateTime(2026, 10, 3),
    ),
    perfReport(
      'local llama',
      machine: 'local',
      model: '/Users/me/models/Llama-3.1-8B',
      tps: 500,
      ttftP50: 90,
      createdAt: DateTime(2026, 10, 2),
    ),
  ];
  final chats = [chatBenchmark('chat run', model: 'Qwen/Qwen3-8B')];

  Future<void> pump(
    WidgetTester tester, {
    double width = 1400,
    SavedBrowser Function() browser = SavedBrowser.new,
    MemorySettings? settings,
    List<String> unsaved = const [],
  }) async {
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          perfReportsStreamProvider.overrideWith(
            (ref) => Stream.value(reports),
          ),
          savedBenchmarksStreamProvider.overrideWith(
            (ref) => Stream.value(chats),
          ),
          savedBrowserProvider.overrideWith(browser),
          machinesStreamProvider.overrideWith((ref) => Stream.value(const [])),
          unsavedFilesProvider.overrideWith(
            () => _Unsaved([
              for (final name in unsaved)
                (path: name, modified: DateTime(2026, 10, 5)),
            ]),
          ),
          unsavedReportProvider.overrideWith(
            (ref, file) async => perfReport(file.path),
          ),
          settingsRepositoryProvider.overrideWithValue(
            settings ?? MemorySettings(),
          ),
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
          home: const SavedBenchmarksScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('filters narrow the runs; clearing brings them back', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('gb300 qwen c64'), findsOneWidget);
    expect(find.text('local llama'), findsOneWidget);
    expect(find.text('chat run'), findsOneWidget);
    expect(find.text('3 runs'), findsOneWidget);

    await tester.tap(find.text('Any machine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('local').last);
    await tester.pumpAndSettle();
    expect(find.text('gb300 qwen c64'), findsNothing);
    expect(find.text('local llama'), findsOneWidget);
    expect(find.text('chat run'), findsOneWidget);
    expect(find.text('2 of 3'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('gb300 qwen c64'), findsOneWidget);

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.text('gb300 qwen c64'), findsNothing);
    expect(find.text('chat run'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the unsaved runs are on their own, to open or save', (
    tester,
  ) async {
    await pump(tester, unsaved: ['forgotten', 'forgotten too']);
    expect(find.text('forgotten'), findsNothing);
    await tester.enterText(find.byType(AppSearchField), 'llama');
    await tester.pumpAndSettle();

    // None of the saved runs, nor what narrowed them.
    await tester.tap(find.text('Unsaved  2'));
    await tester.pumpAndSettle();
    expect(find.text('forgotten'), findsOneWidget);
    expect(find.text('forgotten too'), findsOneWidget);
    expect(find.text('local llama'), findsNothing);
    expect(find.text('2 runs'), findsOneWidget);
    expect(find.text('Chat'), findsNothing);
    expect(find.text('Import'), findsNothing);
    expect(find.text('llama'), findsNothing);

    // Save asks what to call it.
    await tester.tap(find.text('forgotten'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save report'));
    await tester.pumpAndSettle();
    expect(find.text('Save perf report'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Save report'), findsOneWidget);
    await tester.tap(find.byIcon(AppIcons.close).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saved').first);
    await tester.pumpAndSettle();
    expect(find.text('forgotten'), findsNothing);
    expect(find.text('3 runs'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("an unsaved run's popup fits a narrow window", (tester) async {
    await pump(tester, width: 520, unsaved: ['forgotten']);
    await tester.tap(find.text('Unsaved  1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('forgotten'));
    await tester.pumpAndSettle();
    expect(find.text('Save report'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Save report')).dy,
      greaterThan(tester.getBottomLeft(find.text('forgotten').last).dy),
    );
    expect(tester.takeException(), isNull);
  });

  for (final width in [520.0, 900.0, 1400.0]) {
    testWidgets('the table of unsaved runs fits at ${width.toInt()}', (
      tester,
    ) async {
      await pump(tester, width: width, unsaved: ['forgotten']);
      await tester.tap(find.text('Unsaved  1'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(AppIcons.table));
      await tester.pumpAndSettle();
      final mouse = await tester.createGesture(
        kind: ui.PointerDeviceKind.mouse,
      );
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.text('forgotten')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(AppIcons.save));
      await tester.pumpAndSettle();
      expect(find.text('Save perf report'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [520.0, 900.0, 1400.0]) {
    testWidgets('the table fits at ${width.toInt()} and sorts by a header', (
      tester,
    ) async {
      await pump(tester, width: width);
      await tester.tap(find.byIcon(AppIcons.table));
      await tester.pumpAndSettle();
      expect(find.byType(SavedTable), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      double y(String name) => tester.getTopLeft(find.text(name)).dy;
      expect(y('gb300 qwen c64'), lessThan(y('local llama')));
      // Slowest first: tok/s's second click (its first is fastest first).
      await tester.tap(find.text('tok/s').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('tok/s').first);
      await tester.pumpAndSettle();
      expect(y('local llama'), lessThan(y('gb300 qwen c64')));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the view last picked is there at the next launch', (
    tester,
  ) async {
    final settings = MemorySettings();
    await pump(tester, settings: settings);
    expect(find.byType(SavedTable), findsNothing);
    await tester.tap(find.byIcon(AppIcons.table));
    await tester.pumpAndSettle();
    expect(find.byType(SavedTable), findsNWidgets(2));

    // Another launch: new providers, the settings loaded before anything shows.
    final next = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
    );
    addTearDown(next.dispose);
    await next.read(settingsControllerProvider.notifier).load();
    expect(next.read(savedBrowserProvider).view, SavedView.table);
    next.read(savedBrowserProvider.notifier).setView(SavedView.cards);
    expect(next.read(savedBrowserProvider).view, SavedView.cards);
    expect(settings.rows['savedView'], 'cards');
  });

  testWidgets('two picked perf runs open side by side', (tester) async {
    await pump(tester);
    await tester.tap(find.byIcon(AppIcons.table));
    await tester.pumpAndSettle();
    // The header check box picks the whole perf table.
    await tester.tap(find.byType(AppCheckbox).first);
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppButton, 'Compare'));
    await tester.pumpAndSettle();
    expect(find.text('Comparing 2 perf reports'), findsOneWidget);
    // It opens on the charts; the table is the other view.
    expect(find.text('TTFT percentiles'), findsOneWidget);
    // Each view copies what it shows: the charts as a picture.
    expect(find.text('Copy graphs'), findsOneWidget);
    expect(find.text('Copy table'), findsNothing);

    // The picture: the runs' names over all of the charts, at twice the
    // size, with a margin around.
    final parts = [
      for (final w in tester.widgetList<RepaintBoundary>(
        find.byWidgetPredicate(
          (w) => w is RepaintBoundary && '${w.key}'.contains('compare '),
        ),
      ))
        w.key! as GlobalKey,
    ];
    expect(parts, hasLength(2));
    final sizes = [for (final k in parts) tester.getSize(find.byKey(k))];
    final png = await tester.runAsync(
      () => snapshotPng(parts, background: AppColors.dark.surface, gap: 0),
    );
    final decoded = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(png!);
      return (await codec.getNextFrame()).image;
    });
    expect(decoded!.width, (sizes[0].width + 32) * 2);
    expect(decoded.height, (sizes[0].height + sizes[1].height + 32) * 2);

    // Switching views moves neither the title nor the switch, though the
    // views don't have the same buttons.
    final titleAt = tester.getTopLeft(find.text('Comparing 2 perf reports'));
    final switchAt = tester.getRect(find.text('Table'));
    await tester.tap(find.text('Table'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Comparing 2 perf reports')), titleAt);
    expect(tester.getRect(find.text('Table')), switchAt);
    // The table as text, or as a picture too.
    expect(find.text('Copy table'), findsOneWidget);
    expect(find.text('Copy image'), findsOneWidget);
    // Oldest first: the local run (500 tok/s) is the baseline.
    expect(find.text('+500.0%'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The other run as the baseline turns the change around.
    await tester.tap(find.text('gb300 qwen c64').last);
    await tester.pumpAndSettle();
    expect(find.text('−83.3%'), findsOneWidget);
  });

  testWidgets('files dropped on the window are imported', (tester) async {
    const channel = MethodChannel('zml_lab/file_drop');
    final messenger = tester.binding.defaultBinaryMessenger;
    // What the window is told, then what it says as files are dragged.
    final told = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      told.add(call.method);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    Future<Object?> window(String method, [Object? arguments]) async {
      Object? answer;
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method, arguments)),
        (data) => answer = channel.codec.decodeEnvelope(data!),
      );
      await tester.pumpAndSettle();
      return answer;
    }

    final importer = _Importer();
    await pump(tester, browser: () => importer);
    expect(told, ['start']);
    expect(find.text('Drop to import'), findsNothing);

    // Over the window and away again: nothing happens.
    expect(await window('enter'), isTrue);
    expect(find.text('Drop to import'), findsOneWidget);
    await window('exit');
    expect(find.text('Drop to import'), findsNothing);
    expect(importer.files, isEmpty);

    await window('enter');
    await window('drop', ['/runs/a.jsonl.gz', '/runs/b.zip']);
    expect(importer.files, ['/runs/a.jsonl.gz', '/runs/b.zip']);
    expect(find.text('Drop to import'), findsNothing);
    expect(find.text('Imported 2 runs'), findsOneWidget);

    // With a dialog open (here the import's) files are refused.
    expect(await window('enter'), isFalse);
    expect(find.text('Drop to import'), findsNothing);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await window('enter'), isTrue);

    // Another tab takes no files.
    await tester.pumpWidget(const SizedBox());
    expect(told, ['start', 'stop']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a mixed pick can\'t be compared', (tester) async {
    await pump(tester);
    await tester.tap(find.byIcon(AppIcons.table));
    await tester.pumpAndSettle();
    final boxes = find.byType(AppCheckbox);
    // Rows: perf header, 2 perf runs, chat header, 1 chat run.
    await tester.tap(boxes.at(1));
    await tester.tap(boxes.at(4));
    await tester.pumpAndSettle();
    expect(find.text('compare one kind at a time'), findsOneWidget);
    // While picking, a row's click picks it too.
    await tester.tap(find.text('local llama'));
    await tester.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);
  });
}
