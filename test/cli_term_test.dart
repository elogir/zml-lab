// What the zml-lab command draws in a terminal: tables that fit, charts in
// braille, and pictures through kitty's protocol.
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/cli/picture.dart';
import 'package:zml_lab/cli/term/chart.dart';
import 'package:zml_lab/cli/term/kitty.dart';
import 'package:zml_lab/cli/term/style.dart';
import 'package:zml_lab/cli/term/table.dart';

void main() {
  group('table', () {
    const columns = [
      TermColumn('name', shrinks: true),
      TermColumn('c', right: true),
      TermColumn('model', shrinks: true),
    ];
    const rows = [
      ['a quite long name for a run', '4', 'Qwen/Qwen3-8B'],
      ['short', '128', '–'],
    ];

    test('columns line up, numbers at the right', () {
      expect(termTable(columns, rows), [
        'name                           c  model',
        'a quite long name for a run    4  Qwen/Qwen3-8B',
        'short                        128  –',
      ]);
    });

    test('the widest columns give way until it fits', () {
      final lines = termTable(columns, rows, width: 34);
      expect(lines[1], 'a quite long …    4  Qwen/Qwen3-8B');
      expect(lines.every((l) => l.length <= 34), isTrue);
      // Never past what's still readable.
      expect(termTable(columns, rows, width: 5)[2], 'short     128  –');
    });

    test('colors go around the padded cells', () {
      const style = TermStyle(color: true);
      final lines = termTable(
        [TermColumn('n', right: true, paint: style.green)],
        [
          ['1'],
          ['10'],
        ],
        style: style,
      );
      expect(lines[1], '\x1b[32m 1\x1b[0m');
      expect(TermStyle.plain.green('1'), '1');
    });
  });

  group('chart', () {
    test('a flat line at the top, and its axes', () {
      expect(termChart([(0, 4), (10, 4)], width: 14, height: 2), [
        '4 ┤⠉⠉⠉⠉⠉⠉⠉⠉⠉⠉⠉',
        '2 ┤⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀',
        '0 └───────────',
        '   0        10',
      ]);
    });

    test('a ramp goes corner to corner', () {
      final lines = termChart([(0, 0), (1, 1)], width: 14, height: 2);
      expect(lines[0].endsWith('⠉'), isFalse);
      expect(lines[0].codeUnits.last, isNot(0x2800));
      expect(lines[1].codeUnits[3], isNot(0x2800));
      expect(lines[1].codeUnits.last, 0x2800);
    });

    test('a planned end leaves the rest of the run empty', () {
      final row = termChart(
        [(0, 4), (5, 4)],
        width: 14,
        height: 1,
        maxX: 10,
      ).first;
      final cells = row.codeUnits.sublist(3);
      expect(cells.first, isNot(0x2800));
      expect(cells.last, 0x2800);
    });

    test('many points per dot are averaged', () {
      // Alternating 0 and 10: a line through the middle, not a solid block.
      final lines = termChart(
        [for (var i = 0; i < 4000; i++) (i.toDouble(), i.isEven ? 0.0 : 10.0)],
        width: 24,
        height: 4,
      );
      expect(lines[0].substring(4).codeUnits.toSet(), {0x2800});
      expect(lines[3].substring(4).codeUnits.toSet(), {0x2800});
    });

    test('lines share the axes, each in its color', () {
      final lines = termLines(
        [
          (points: [(0, 10), (10, 10)], paint: (s) => '<$s>'),
          (points: [(0, 1), (5, 1)], paint: (s) => '[$s]'),
          (points: const [], paint: null),
        ],
        width: 15,
        height: 2,
      );
      expect(lines[0], '10 ┤<⠉⠉⠉⠉⠉⠉⠉⠉⠉⠉⠉>');
      // The second ends halfway.
      expect(lines[1], matches(r'^ 5 ┤\[[^⠀\]]{5,6}\]<⠀+>$'));
    });

    test('nothing to draw, or nothing but zeros', () {
      expect(termChart([], width: 20), isEmpty);
      expect(termChart([(0, 0), (1, 0)], width: 20, height: 2), hasLength(4));
    });

    test('axes end on round numbers', () {
      expect(niceMax(2834), 3000);
      expect(niceMax(100), 100);
      expect(niceMax(101), 120);
      expect(niceMax(0.031), closeTo(0.04, 1e-12));
      expect(niceMax(0), 1);
    });
  });

  group('pictures', () {
    test('a PNG goes in pieces that add up to it', () {
      final png = Uint8List.fromList([
        for (var i = 0; i < 10000; i++) i * 31 % 256,
      ]);
      final pieces = RegExp('\x1b_G([^;]*);([^\x1b]*)\x1b\\\\')
          .allMatches(kittyImage(png, columns: 80, rows: 12))
          .toList();
      expect(pieces.length, 4);
      expect(pieces.first[1], 'f=100,a=T,C=1,q=2,c=80,r=12,m=1');
      expect([for (final p in pieces.skip(1)) p[1]], ['m=1', 'm=1', 'm=0']);
      expect(pieces.every((p) => p[2]!.length <= 4096), isTrue);
      expect(base64Decode(pieces.map((p) => p[2]).join()), png);
      // Room for it first, then back up to draw, then down under it.
      expect(
        kittyImage(Uint8List(3), columns: 10, rows: 2),
        '\n\n\x1b[2A'
        '\x1b_Gf=100,a=T,C=1,q=2,c=10,r=2,m=0;AAAA\x1b\\'
        '\x1b[2B\r',
      );
    });

    test('whether the terminal draws them is its answer', () {
      const device = '\x1b[?62;22c';
      const yes = '\x1b_Gi=31;OK\x1b\\';
      expect(readImageCell('$yes\x1b[6;34;16t$device'), (
        width: 16,
        height: 34,
      ));
      // It draws, but doesn't say how big its characters are.
      expect(readImageCell('$yes$device'), isNotNull);
      expect(readImageCell('\x1b[6;34;16t$device'), isNull);
      expect(readImageCell('\x1b_Gi=31;ENOTSUP\x1b\\$device'), isNull);
      expect(readImageCell(''), isNull);
    });

    testWidgets('a tall one is cut in strips of whole rows', (tester) async {
      await tester.runAsync(() async {
        // 100 wide, 70 tall: a color every 10 pixels down.
        Color band(int y) => Color.fromARGB(255, y ~/ 10 * 30, 0, 0);
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        for (var y = 0; y < 70; y += 10) {
          canvas.drawRect(
            Rect.fromLTWH(0, y.toDouble(), 100, 10),
            Paint()..color = band(y),
          );
        }
        final whole = await recorder.endRecording().toImage(100, 70);
        final png = (await whole.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();

        const background = Color(0xFF00FF00);
        final strips = await cutInStrips(
          png,
          width: 100,
          rowHeight: 20,
          most: 3,
          background: background,
        );
        // 70 pixels are 3.5 rows of 20: four, the last half filled.
        expect([for (final s in strips) s.rows], [3, 1]);
        var y = 0;
        for (final strip in strips) {
          final codec = await ui.instantiateImageCodec(strip.png);
          final image = (await codec.getNextFrame()).image;
          expect((image.width, image.height), (100, strip.rows * 20));
          final pixels = (await image.toByteData())!;
          for (var row = 5; row < image.height; row += 10) {
            final rgba = pixels.getUint32(row * 400);
            final color = Color((rgba >> 8) | 0xFF000000);
            expect(color, y + row < 70 ? band(y + row) : background);
          }
          y += image.height;
        }
      });
    });
  });
}
