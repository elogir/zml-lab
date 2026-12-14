import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zml_lab/core/providers/undo_queue.dart';
import 'package:zml_lab/core/shell/undo_toasts.dart';
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/widgets/widgets.dart';

void main() {
  // testWidgets for its fake clock: the windows are timers.
  testWidgets('an offer lasts its window, then finishes', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final queue = container.read(undoQueueProvider.notifier);
    final log = <String>[];

    queue.offer(
      'Deleted a',
      restore: () async => log.add('restore a'),
      finish: () async => log.add('finish a'),
    );
    expect(container.read(undoQueueProvider).single.label, 'Deleted a');
    await tester.pump(undoWindow - const Duration(milliseconds: 1));
    expect(container.read(undoQueueProvider), hasLength(1));
    await tester.pump(const Duration(milliseconds: 1));
    expect(container.read(undoQueueProvider), isEmpty);
    expect(log, ['finish a']);
  });

  testWidgets('undo restores instead, and its window is over', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final queue = container.read(undoQueueProvider.notifier);
    final log = <String>[];

    queue.offer(
      'Deleted a',
      restore: () async => log.add('restore a'),
      finish: () async => log.add('finish a'),
    );
    await queue.undo(container.read(undoQueueProvider).single.id);
    expect(container.read(undoQueueProvider), isEmpty);
    await tester.pump(undoWindow);
    expect(log, ['restore a']);
  });

  testWidgets('a held offer stays; released, it gets a whole window', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final queue = container.read(undoQueueProvider.notifier);
    var finished = false;

    queue.offer(
      'Deleted a',
      restore: () async {},
      finish: () async => finished = true,
    );
    final id = container.read(undoQueueProvider).single.id;
    queue.hold(id);
    expect(container.read(undoQueueProvider).single.expiresAt, isNull);
    await tester.pump(undoWindow * 3);
    expect(container.read(undoQueueProvider), hasLength(1));

    queue.release(id);
    await tester.pump(undoWindow - const Duration(milliseconds: 1));
    expect(finished, isFalse);
    await tester.pump(const Duration(milliseconds: 1));
    expect(finished, isTrue);
  });

  testWidgets('one offer too many ends the oldest', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final queue = container.read(undoQueueProvider.notifier);
    final finished = <int>[];

    for (var i = 0; i <= maxPendingUndos; i++) {
      queue.offer(
        'Deleted $i',
        restore: () async {},
        finish: () async => finished.add(i),
      );
    }
    expect(finished, [0]);
    expect(
      [for (final p in container.read(undoQueueProvider)) p.label],
      [for (var i = 1; i <= maxPendingUndos; i++) 'Deleted $i'],
    );
    await tester.pump(undoWindow);
  });

  testWidgets('the toast undoes, and stays off the Benchmark tab', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final queue = container.read(undoQueueProvider.notifier);
    Widget page(BuildContext context, GoRouterState state) => const Stack(
      children: [Positioned(right: 0, bottom: 0, child: UndoToasts())],
    );
    final router = GoRouter(
      initialLocation: '/machines',
      routes: [
        GoRoute(path: '/', builder: page),
        GoRoute(path: '/machines', builder: page),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: WidgetsApp.router(
          color: const Color(0xFF000000),
          localizationsDelegates: const [
            DefaultMaterialLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          routerConfig: router,
          builder: (context, child) =>
              AppTheme(colors: AppColors.dark, child: child!),
        ),
      ),
    );
    expect(find.byType(AppButton), findsNothing);

    var restored = false;
    queue.offer('Deleted machine orion', restore: () async => restored = true);
    // Not pumpAndSettle: the countdown animates for the whole window.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Deleted machine orion'), findsOneWidget);

    // Not painted over the Benchmark tab, but still offered after it.
    router.go('/');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Deleted machine orion'), findsNothing);
    router.go('/machines');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Deleted machine orion'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(restored, isTrue);
    expect(find.text('Deleted machine orion'), findsNothing);

    // Unused, it goes when its window closes.
    queue.offer('Deleted endpoint OpenAI', restore: () async {});
    await tester.pump();
    expect(find.text('Deleted endpoint OpenAI'), findsOneWidget);
    await tester.pump(undoWindow);
    await tester.pump();
    expect(find.text('Deleted endpoint OpenAI'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
