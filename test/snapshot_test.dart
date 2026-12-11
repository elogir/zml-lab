import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/core/theme/app_theme.dart';
import 'package:zml_lab/core/util/image_clipboard.dart';
import 'package:zml_lab/core/util/snapshot.dart';
import 'package:zml_lab/core/widgets/widgets.dart';

/// [png]'s size and a way to read its pixels (as 0xAARRGGBB).
Future<({int width, int height, int Function(int x, int y) at})> _decode(
  Uint8List png,
) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  final rgba = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  return (
    width: image.width,
    height: image.height,
    at: (int x, int y) {
      final i = (y * image.width + x) * 4;
      return rgba.getUint8(i + 3) << 24 |
          rgba.getUint8(i) << 16 |
          rgba.getUint8(i + 1) << 8 |
          rgba.getUint8(i + 2);
    },
  );
}

void main() {
  testWidgets('boundaries stack into one picture, whole', (tester) async {
    tester.view.physicalSize = const Size(400, 200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final top = GlobalKey();
    final tall = GlobalKey();
    const red = Color(0xFFFF0000);
    const green = Color(0xFF00FF00);
    const blue = Color(0xFF0000FF);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RepaintBoundary(
              key: top,
              child: const SizedBox(
                width: 100,
                height: 20,
                child: ColoredBox(color: red),
              ),
            ),
            // Taller than the window: most of it is scrolled out of sight.
            Expanded(
              child: SingleChildScrollView(
                child: RepaintBoundary(
                  key: tall,
                  child: const Column(
                    children: [
                      SizedBox(
                        width: 60,
                        height: 300,
                        child: ColoredBox(color: green),
                      ),
                      SizedBox(
                        width: 60,
                        height: 300,
                        child: ColoredBox(color: blue),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    const background = Color(0xFF102030);
    final image = await tester.runAsync(() async {
      final png = await snapshotPng(
        [top, tall, GlobalKey()], // the last isn't on screen: skipped
        background: background,
        padding: 10,
        gap: 5,
        pixelRatio: 2,
      );
      return _decode(png);
    });
    // Twice the logical size: the widest part plus the padding, the parts
    // and the gap between them plus the padding.
    expect(image!.width, (100 + 2 * 10) * 2);
    expect(image.height, (20 + 5 + 600 + 2 * 10) * 2);
    expect(image.at(0, 0), background.toARGB32());
    expect(image.at(30, 30), red.toARGB32());
    // Under the first part, past the narrower second part's edge.
    expect(image.at(200, 100), background.toARGB32());
    expect(image.at(30, 100), green.toARGB32());
    // The half that was scrolled out of the window is there too.
    expect(image.at(30, (20 + 5 + 10 + 450) * 2), blue.toARGB32());
    expect(image.at(30, image.height - 5), background.toARGB32());
  });

  testWidgets('nothing on screen to capture is an error', (tester) async {
    await tester.pumpWidget(const SizedBox());
    Object? error;
    await tester.runAsync(() async {
      try {
        await snapshotPng([GlobalKey()], background: const Color(0xFF000000));
      } catch (e) {
        error = e;
      }
    });
    expect(error, isStateError);
  });

  testWidgets('the copy button says how it went', (tester) async {
    final copied = <Uint8List>[];
    var fail = false;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: AppTheme(
          colors: AppColors.dark,
          child: Center(
            child: CopyImageButton(
              label: 'Copy graphs',
              pngBuilder: () async => Uint8List.fromList([1, 2, 3]),
              copy: (png) async {
                if (fail) throw StateError('no clipboard');
                copied.add(png);
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Copy graphs'));
    await tester.pump();
    expect(copied.single, [1, 2, 3]);
    expect(find.text('Copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Copy graphs'), findsOneWidget);

    fail = true;
    await tester.tap(find.text('Copy graphs'));
    await tester.pump();
    expect(find.text('Couldn\'t copy'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Copy graphs'), findsOneWidget);
  });

  test('a PNG lands on a pasteboard as PNG and TIFF', () async {
    // A 2×1 picture, made here so the test needs no file.
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      const Rect.fromLTWH(0, 0, 2, 1),
      Paint()..color = const Color(0xFF3366FF),
    );
    final image = await recorder.endRecording().toImage(2, 1);
    final png = (await image.toByteData(
      format: ui.ImageByteFormat.png,
    ))!.buffer.asUint8List();

    // Its own pasteboard, not the clipboard: the test leaves what the
    // person running it has copied alone.
    final name = 'zml-lab-test-${DateTime.now().microsecondsSinceEpoch}';
    await copyPngToClipboard(png, pasteboard: name);

    final read = await Process.run('/usr/bin/osascript', [
      '-l',
      'JavaScript',
      '-e',
      '''
ObjC.import("AppKit");
function run(argv) {
  const pb = \$.NSPasteboard.pasteboardWithName(argv[0]);
  const png = pb.dataForType("public.png");
  const out = JSON.stringify({
    types: ObjC.deepUnwrap(pb.types),
    png: png.isNil() ? null : ObjC.unwrap(png.base64EncodedStringWithOptions(0)),
  });
  pb.releaseGlobally;
  return out;
}
''',
      name,
    ]);
    expect(read.exitCode, 0, reason: '${read.stderr}');
    final got = jsonDecode(read.stdout as String) as Map<String, dynamic>;
    expect(got['types'], containsAll(['public.png', 'public.tiff']));
    expect(base64Decode(got['png'] as String), png);

    // What isn't a picture is refused, not put there.
    await expectLater(
      copyPngToClipboard(Uint8List.fromList([1, 2, 3]), pasteboard: name),
      throwsA(isA<ProcessException>()),
    );
  }, skip: canCopyImages ? false : 'copying images is macOS only');
}
