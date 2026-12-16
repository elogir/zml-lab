import 'dart:math' as math;

import 'style.dart';

/// A line of a chart: its points (x ascending, both from 0), and its color.
typedef TermLine = ({
  List<(double x, double y)> points,
  String Function(String)? paint,
});

/// The lines of a chart of one line, through [points]; see [termLines].
List<String> termChart(
  List<(double x, double y)> points, {
  required int width,
  int height = 8,
  double? maxX,
  String Function(double x) xLabel = _plain,
  TermStyle style = TermStyle.plain,
  String Function(String)? paint,
}) => termLines(
  [(points: points, paint: paint)],
  width: width,
  height: height,
  maxX: maxX,
  xLabel: xLabel,
  style: style,
);

/// The lines of a line chart, drawn in braille: every character is 2 dots
/// wide and 4 tall. Where several of [series] share a character it takes the
/// last one's color.
///
/// [width] is the whole chart's, axis labels included; [height] its plot's.
/// The x axis runs to [maxX] (a run's planned duration, say), or to the last
/// point.
List<String> termLines(
  List<TermLine> series, {
  required int width,
  int height = 8,
  double? maxX,
  String Function(double x) xLabel = _plain,
  TermStyle style = TermStyle.plain,
}) {
  final drawn = [
    for (final s in series)
      if (s.points.isNotEmpty) s,
  ];
  if (drawn.isEmpty) return const [];
  final top = niceMax(
    [for (final s in drawn) ...s.points.map((p) => p.$2)].reduce(math.max),
  );
  final right = [
    maxX ?? 0,
    for (final s in drawn) s.points.last.$1,
  ].reduce(math.max);

  final labels = {
    0: _plain(top),
    height ~/ 2: _plain(top * (1 - (height ~/ 2) / height)),
    height: '0',
  };
  final gutter = labels.values.map((l) => l.length).reduce(math.max);
  final cols = math.max(width - gutter - 2, 10);
  final dotsX = cols * 2;
  final dotsY = height * 4;

  final cells = List.generate(height, (_) => List.filled(cols, 0));
  // Whose color each character has.
  final owners = List.generate(height, (_) => List.filled(cols, 0));
  for (final (i, s) in drawn.indexed) {
    int? before;
    for (var x = 0; x < dotsX; x++) {
      final y = _at(
        s.points,
        right <= 0 ? 0 : x / (dotsX - 1) * right,
        right <= 0 ? 0 : right / (dotsX - 1) / 2,
      );
      if (y == null) {
        before = null;
        continue;
      }
      final row = ((1 - (y / top).clamp(0.0, 1.0)) * (dotsY - 1)).round();
      // Joined to the last dot, or a steep line falls apart.
      final from = before ?? row;
      for (var r = math.min(from, row); r <= math.max(from, row); r++) {
        cells[r ~/ 4][x ~/ 2] |= _dots[x % 2][r % 4];
        owners[r ~/ 4][x ~/ 2] = i;
      }
      before = row;
    }
  }

  String label(int row) => style.dim((labels[row] ?? '').padLeft(gutter));
  // A row, each stretch of one color painted once.
  String plot(int row) {
    final out = StringBuffer();
    for (var from = 0, to = 0; from < cols; from = to) {
      final owner = owners[row][from];
      while (to < cols && owners[row][to] == owner) {
        to++;
      }
      final text = String.fromCharCodes([
        for (final c in cells[row].getRange(from, to)) 0x2800 + c,
      ]);
      out.write(drawn[owner].paint?.call(text) ?? text);
    }
    return '$out';
  }

  final start = xLabel(0), end = xLabel(right);
  return [
    for (var r = 0; r < height; r++)
      '${label(r)} ${style.dim(labels.containsKey(r) ? '┤' : '│')}${plot(r)}',
    '${label(height)} ${style.dim('└${'─' * cols}')}',
    style.dim(
      '${' ' * (gutter + 2)}$start'
      '${' ' * math.max(1, cols - start.length - end.length)}$end',
    ),
  ];
}

/// Each dot's bit in a braille character, by column then row.
const _dots = [
  [0x01, 0x02, 0x04, 0x40],
  [0x08, 0x10, 0x20, 0x80],
];

/// The value at [x]: the mean of the points within [half] of it, else the
/// line between its neighbours. Null before the first point or past the last.
double? _at(List<(double, double)> points, double x, double half) {
  var lo = 0, hi = points.length;
  while (lo < hi) {
    final mid = (lo + hi) ~/ 2;
    points[mid].$1 < x - half ? lo = mid + 1 : hi = mid;
  }
  var sum = 0.0, n = 0;
  for (var i = lo; i < points.length && points[i].$1 <= x + half; i++) {
    sum += points[i].$2;
    n++;
  }
  if (n > 0) return sum / n;
  if (lo == 0 || lo == points.length) return null;
  final (x0, y0) = points[lo - 1];
  final (x1, y1) = points[lo];
  return y0 + (y1 - y0) * (x - x0) / (x1 - x0);
}

/// A round number at or just above [v], for an axis to end on.
double niceMax(double v) {
  if (!v.isFinite || v <= 0) return 1;
  final unit = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
  for (final step in const [1, 1.2, 1.5, 2, 2.5, 3, 4, 5, 6, 8, 10]) {
    if (v <= step * unit * (1 + 1e-9)) return step * unit;
  }
  return 10 * unit;
}

/// `2500`, `12.5`, `0.4`: no more digits than the number needs.
String _plain(double v) {
  if (v >= 100 || v == v.roundToDouble()) return v.toStringAsFixed(0);
  return v.toStringAsFixed(v >= 1 ? 1 : 2).replaceFirst(RegExp(r'0+$'), '');
}
