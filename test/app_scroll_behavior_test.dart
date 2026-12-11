import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/widgets/widgets.dart';

void main() {
  /// A list at its top, scrolling as [behavior] says, on macOS.
  Future<ScrollController> pump(
    WidgetTester tester,
    ScrollBehavior behavior,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ScrollConfiguration(
          behavior: behavior,
          child: ListView(
            controller: controller,
            children: [
              for (var i = 0; i < 50; i++)
                SizedBox(height: 40, key: ValueKey(i)),
            ],
          ),
        ),
      ),
    );
    return controller;
  }

  /// How far past its top the list is while a trackpad pulls it down.
  Future<double> pulledPastTop(WidgetTester tester) async {
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final trackpad = await tester.createGesture(
      kind: PointerDeviceKind.trackpad,
    );
    await trackpad.panZoomStart(tester.getCenter(find.byType(ListView)));
    await trackpad.panZoomUpdate(
      tester.getCenter(find.byType(ListView)),
      pan: const Offset(0, 200),
    );
    await tester.pump();
    final pixels = position.pixels;
    await trackpad.panZoomEnd();
    await tester.pumpAndSettle();
    return pixels;
  }

  testWidgets('a list stops at its end under a trackpad', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      final controller = await pump(tester, const AppScrollBehavior());
      expect(await pulledPastTop(tester), 0);
      // And at the bottom.
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pump();
      final position = controller.position;
      final trackpad = await tester.createGesture(
        kind: PointerDeviceKind.trackpad,
      );
      await trackpad.panZoomStart(tester.getCenter(find.byType(ListView)));
      await trackpad.panZoomUpdate(
        tester.getCenter(find.byType(ListView)),
        pan: const Offset(0, -200),
      );
      await tester.pump();
      expect(position.pixels, position.maxScrollExtent);
      await trackpad.panZoomEnd();
      await tester.pumpAndSettle();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('(Flutter\'s own macOS scrolling pulls past it)', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      await pump(tester, const ScrollBehavior());
      expect(await pulledPastTop(tester), lessThan(0));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
