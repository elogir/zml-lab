import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/widgets/widgets.dart';

void main() {
  /// A list at its top, scrolling as [behavior] says.
  Future<ScrollPosition> pump(
    WidgetTester tester,
    ScrollBehavior behavior,
  ) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ScrollConfiguration(
          behavior: behavior,
          child: ListView(
            children: [
              for (var i = 0; i < 50; i++)
                SizedBox(height: 40, key: ValueKey(i)),
            ],
          ),
        ),
      ),
    );
    return tester.state<ScrollableState>(find.byType(Scrollable)).position;
  }

  /// Where the first row is drawn: 0 at rest, further down when the list
  /// is pulled past its top.
  double firstRow(WidgetTester tester) =>
      tester.getTopLeft(find.byKey(const ValueKey(0))).dy;

  /// The first row's place over the next [n] frames.
  Future<List<double>> frames(WidgetTester tester, int n) async {
    final seen = <double>[];
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      seen.add(firstRow(tester));
    }
    return seen;
  }

  Future<TestGesture> trackpad(WidgetTester tester) =>
      tester.createGesture(kind: PointerDeviceKind.trackpad);

  /// All tests as on macOS, the trackpad's home.
  void onMac(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        try {
          await body(tester);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });

  onMac('a pull past the top stretches, with resistance', (tester) async {
    final position = await pump(tester, const AppScrollBehavior());
    final at = tester.getCenter(find.byType(ListView));
    final fingers = await trackpad(tester);
    await fingers.panZoomStart(at);
    await fingers.panZoomUpdate(at, pan: const Offset(0, 100));
    await tester.pump();
    // The scroll position stays at its end: it's the content that gives.
    expect(position.pixels, 0);
    final first = firstRow(tester);
    expect(first, greaterThan(20));
    expect(first, lessThan(100));
    // Further gives less.
    await fingers.panZoomUpdate(at, pan: const Offset(0, 300));
    await tester.pump();
    final further = firstRow(tester);
    expect(further, greaterThan(first));
    expect(further - first, lessThan(first * 2));
    // Held there while the fingers rest.
    expect(await frames(tester, 3), everyElement(further));

    // Let go: back to rest, always closer, never past it.
    await fingers.panZoomEnd();
    final back = await frames(tester, 40);
    for (var i = 1; i < back.length; i++) {
      expect(back[i], lessThanOrEqualTo(back[i - 1]));
      expect(back[i], greaterThanOrEqualTo(0));
    }
    // (The first frame only starts the spring.)
    expect(back[2], lessThan(further));
    await tester.pumpAndSettle();
    expect(firstRow(tester), 0);
    expect(position.pixels, 0);
  });

  onMac('fingers back on the trackpad don\'t stall the spring back', (
    tester,
  ) async {
    await pump(tester, const AppScrollBehavior());
    final at = tester.getCenter(find.byType(ListView));
    final pull = await trackpad(tester);
    await pull.panZoomStart(at);
    await pull.panZoomUpdate(at, pan: const Offset(0, 300));
    await tester.pump();
    await pull.panZoomEnd();
    final before = (await frames(tester, 4)).last;
    expect(before, greaterThan(10));

    // A touch that rests, then lifts, mid-way: it keeps coming back on
    // every frame (Flutter's own bounce stops dead here).
    final rest = await trackpad(tester);
    await rest.panZoomStart(at);
    final during = await frames(tester, 5);
    expect(during.first, lessThan(before));
    for (var i = 1; i < during.length; i++) {
      expect(during[i], lessThan(during[i - 1]));
    }
    await rest.panZoomEnd();
    final after = await frames(tester, 3);
    expect(after.first, lessThan(during.last));
    await tester.pumpAndSettle();
    expect(firstRow(tester), 0);
  });

  onMac('a new pull takes over a spring back where it is', (tester) async {
    await pump(tester, const AppScrollBehavior());
    final at = tester.getCenter(find.byType(ListView));
    final first = await trackpad(tester);
    await first.panZoomStart(at);
    await first.panZoomUpdate(at, pan: const Offset(0, 300));
    await tester.pump();
    await first.panZoomEnd();
    final midway = (await frames(tester, 4)).last;

    final second = await trackpad(tester);
    await second.panZoomStart(at);
    await second.panZoomUpdate(at, pan: const Offset(0, 10));
    await tester.pump();
    // A little further than where it was caught: no jump back to a full
    // stretch, none to rest.
    final caught = firstRow(tester);
    expect(caught, greaterThan(midway - 12));
    expect(caught, lessThan(midway + 10));
    await second.panZoomEnd();
    await tester.pumpAndSettle();
    expect(firstRow(tester), 0);
  });

  onMac('the bottom stretches the other way', (tester) async {
    final position = await pump(tester, const AppScrollBehavior());
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    final last = find.byKey(const ValueKey(49));
    final rest = tester.getBottomLeft(last).dy;
    final at = tester.getCenter(find.byType(ListView));
    final fingers = await trackpad(tester);
    await fingers.panZoomStart(at);
    await fingers.panZoomUpdate(at, pan: const Offset(0, -200));
    await tester.pump();
    expect(position.pixels, position.maxScrollExtent);
    expect(tester.getBottomLeft(last).dy, lessThan(rest - 20));
    await fingers.panZoomEnd();
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(last).dy, rest);
  });

  onMac('a fling that reaches the end bumps it', (tester) async {
    final position = await pump(tester, const AppScrollBehavior());
    // Flung from further down than the drag itself travels: it's the
    // momentum that gets it to the top.
    position.jumpTo(600);
    await tester.pump();
    await tester.fling(find.byType(ListView), const Offset(0, 60), 5000);
    // The first row's place once it's in sight (it isn't built before).
    final seen = <double>[];
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (tester.any(find.byKey(const ValueKey(0)))) seen.add(firstRow(tester));
    }
    // Out past the top a little, and back.
    expect(seen.reduce((a, b) => a > b ? a : b), greaterThan(2));
    await tester.pumpAndSettle();
    expect(firstRow(tester), 0);
    expect(position.pixels, 0);
  });

  onMac('a text field is left alone', (tester) async {
    final controller = TextEditingController(text: 'a line of text');
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      Localizations(
        locale: const Locale('en'),
        delegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        child: MediaQuery(
          data: const MediaQueryData(),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ScrollConfiguration(
              behavior: const AppScrollBehavior(),
              child: EditableText(
                controller: controller,
                focusNode: focus,
                style: const TextStyle(fontSize: 14),
                cursorColor: const Color(0xFF000000),
                backgroundCursorColor: const Color(0xFF000000),
              ),
            ),
          ),
        ),
      ),
    );
    // Flutter asks for no overscroll effect on a field's own line.
    expect(find.byType(Scrollable), findsOneWidget);
    expect(find.byType(ElasticOverscroll), findsNothing);
  });

  onMac('(Flutter\'s own bounce stalls under a resting touch)', (tester) async {
    final position = await pump(tester, const ScrollBehavior());
    final at = tester.getCenter(find.byType(ListView));
    final pull = await trackpad(tester);
    await pull.panZoomStart(at);
    await pull.panZoomUpdate(at, pan: const Offset(0, 300));
    await tester.pump();
    expect(position.pixels, lessThan(0));
    await pull.panZoomEnd();
    await frames(tester, 4);
    final rest = await trackpad(tester);
    await rest.panZoomStart(at);
    final during = await frames(tester, 5);
    expect(during.toSet(), hasLength(1));
    await rest.panZoomEnd();
    await tester.pumpAndSettle();
  });
}
