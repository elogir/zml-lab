import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../theme/app_theme.dart';

/// One series' value where the pointer is.
class ChartReading {
  const ChartReading({
    required this.name,
    required this.color,
    required this.value,
    required this.text,
  });

  final String name;
  final Color color;

  final double value;

  /// [value] as shown.
  final String text;
}

/// What the hover readout of a chart shows: one x, every series' value there.
class ChartReadout {
  const ChartReadout({
    required this.x,
    required this.header,
    required this.readings,
  });

  final double x;
  final String header;

  /// One per series that has a value there, in the chart's order. A series
  /// has none before its first point, after its last, or between two bars.
  final List<ChartReading> readings;
}

/// The hover readout of the [child] chart: a line at the data point nearest
/// the pointer, a dot where each series crosses it, and one box listing the
/// value at that x of every series that has one.
///
/// The values are read off the chart's own series, each time it paints, so:
///  - series sampled at different x all show — a line reads between its two
///    neighbouring points, a stepped one holds its last, bars only on their
///    own category; a series that hasn't started or is over is left out;
///  - the box always shows, however high or low the points are;
///  - a live chart updates under a resting pointer.
///
/// (The charts library's own trackball lists a series only when its nearest
/// point has exactly the x of the closest one, and draws nothing for a point
/// whose label doesn't fit above or below it.)
///
/// Pair it with axis maxima from [stableAxisMax] and `animationDuration: 0`
/// on the series, so a live chart doesn't rescale or replay under the
/// pointer.
class ChartTrackball extends StatefulWidget {
  const ChartTrackball({
    super.key,
    required this.child,
    this.xLabel = chartNumber,
    this.yLabel = chartNumber,
  });

  /// The chart (an `SfCartesianChart`, without a trackball of its own).
  final Widget child;

  /// The header: the x the values are read at.
  final String Function(double x) xLabel;
  final String Function(double y) yLabel;

  @override
  State<ChartTrackball> createState() => ChartTrackballState();
}

class ChartTrackballState extends State<ChartTrackball> {
  /// Where the pointer is over the chart (global), null when it isn't.
  final _pointer = ValueNotifier<Offset?>(null);

  /// What the readout shows now; null when nothing is under the pointer.
  ChartReadout? get readout => _hit()?.readout;

  @override
  void dispose() {
    _pointer.dispose();
    super.dispose();
  }

  _Hit? _hit() {
    final pointer = _pointer.value;
    if (!mounted || pointer == null) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return _read(box, pointer, widget.xLabel, widget.yLabel);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return MouseRegion(
      opaque: false,
      onEnter: (e) => _pointer.value = e.position,
      onHover: (e) => _pointer.value = e.position,
      onExit: (_) => _pointer.value = null,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _pointer.value = e.position,
        onPointerMove: (e) => _pointer.value = e.position,
        // A mouse is still over the chart after a click; a finger is gone.
        onPointerUp: (e) {
          if (e.kind != PointerDeviceKind.mouse) _pointer.value = null;
        },
        onPointerCancel: (_) => _pointer.value = null,
        child: CustomPaint(
          foregroundPainter: _ReadoutPainter(
            hit: _hit,
            repaint: _pointer,
            line: c.borderStrong,
            surface: c.surface,
            header: t.monoSmall.copyWith(color: c.textSecondary),
            name: t.small.copyWith(color: c.textSecondary),
            value: t.monoSmall.copyWith(color: c.textPrimary),
            direction: Directionality.maybeOf(context) ?? TextDirection.ltr,
            scaler:
                MediaQuery.maybeTextScalerOf(context) ?? TextScaler.noScaling,
          ),
          // Nothing of the chart's own takes the pointer.
          child: IgnorePointer(child: widget.child),
        ),
      ),
    );
  }
}

/// A readout and where to draw it, in the trackball's own coordinates.
class _Hit {
  const _Hit({
    required this.readout,
    required this.named,
    required this.plot,
    required this.pointer,
    required this.lineX,
    required this.dots,
  });

  final ChartReadout readout;

  /// Whether each value goes with its series' name: a chart of one series
  /// needs none.
  final bool named;
  final Rect plot;
  final Offset pointer;
  final double lineX;
  final List<(Offset, Color)> dots;
}

typedef _Series = CartesianSeriesRenderer<dynamic, dynamic>;

/// The chart's series under [root], in their order.
List<_Series> _seriesUnder(RenderObject root) {
  final found = <_Series>[];
  void visit(RenderObject o) {
    if (o is _Series) {
      if (o.attached &&
          o.hasSize &&
          o.controller.isVisible &&
          math.min(o.dataCount, o.xValues.length) > 0) {
        found.add(o);
      }
      return;
    }
    o.visitChildren(visit);
  }

  root.visitChildren(visit);
  return found..sort((a, b) => a.index.compareTo(b.index));
}

/// Where the chart under [box] draws its series, in [box]'s coordinates; null
/// when it has none.
Rect? chartPlotArea(RenderBox box) {
  // Every series fills the plot area.
  final series = _seriesUnder(box).firstOrNull;
  return series == null
      ? null
      : MatrixUtils.transformRect(
          series.getTransformTo(box),
          Offset.zero & series.size,
        );
}

/// The x value drawn at [dx], in [box]'s coordinates, by the chart under it;
/// null when it has no series.
double? chartXAt(RenderBox box, double dx) {
  final series = _seriesUnder(box).firstOrNull;
  if (series == null) return null;
  final at = series.globalToLocal(box.localToGlobal(Offset(dx, 0))).dx;
  final zero = series.pointToPixelX(0, 0);
  return (at - zero) / (series.pointToPixelX(1, 0) - zero);
}

bool _ascending(List<num> xs, int n) {
  for (var i = 1; i < n; i++) {
    if (xs[i] < xs[i - 1]) return false;
  }
  return true;
}

/// The index of the point of [s] drawn nearest to pixel [px], and its pixel.
(int, double) _nearest(_Series s, int n, bool sorted, double px) {
  final xs = s.xValues;
  double at(int i) => s.pointToPixelX(xs[i], 0);
  if (!sorted) {
    var best = 0;
    var bestPx = at(0);
    for (var i = 1; i < n; i++) {
      final p = at(i);
      if ((p - px).abs() < (bestPx - px).abs()) {
        best = i;
        bestPx = p;
      }
    }
    return (best, bestPx);
  }
  var lo = 0;
  var hi = n - 1;
  var loPx = at(lo);
  var hiPx = at(hi);
  // Either way round: an inversed axis draws ascending x right to left.
  final rising = hiPx >= loPx;
  while (hi - lo > 1) {
    final mid = (lo + hi) >> 1;
    final p = at(mid);
    if ((p <= px) == rising) {
      lo = mid;
      loPx = p;
    } else {
      hi = mid;
      hiPx = p;
    }
  }
  return (px - loPx).abs() <= (hiPx - px).abs() ? (lo, loPx) : (hi, hiPx);
}

/// How a series reads between two of its points.
enum ChartBetween {
  /// A straight line from one to the next.
  line,

  /// The earlier point's value, until the next.
  step,

  /// Nothing: a value only on a point.
  none,
}

ChartBetween _between(_Series s) => switch (s) {
  StepLineSeriesRenderer() || StepAreaSeriesRenderer() => ChartBetween.step,
  LineSeriesRenderer() || AreaSeriesRenderer() => ChartBetween.line,
  _ => ChartBetween.none,
};

/// The value at [x] of a series with ascending [xs] (its first [n] points,
/// [y] giving each one's value); null where it has none.
double? chartValueAt(
  List<num> xs,
  double Function(int index) y,
  int n,
  double x,
  ChartBetween between,
) {
  if (n == 0 || x < xs[0] || x > xs[n - 1]) return null;
  // The last point at or before x.
  var lo = 0;
  var hi = n - 1;
  while (lo < hi) {
    final mid = (lo + hi + 1) >> 1;
    if (xs[mid] <= x) {
      lo = mid;
    } else {
      hi = mid - 1;
    }
  }
  final v = y(lo);
  if (xs[lo] == x) return v.isNaN ? null : v;
  switch (between) {
    case ChartBetween.none:
      return null;
    case ChartBetween.step:
      return v.isNaN ? null : v;
    case ChartBetween.line:
      final next = y(lo + 1);
      if (v.isNaN || next.isNaN) return null;
      final t = (x - xs[lo]) / (xs[lo + 1] - xs[lo]);
      return v + (next - v) * t;
  }
}

/// A series' own colour: its outline when it has one (an area's fill is a
/// faint wash of it).
Color? _colorOf(_Series s) {
  final border = switch (s) {
    AreaSeriesRenderer() => s.borderColor,
    StepAreaSeriesRenderer() => s.borderColor,
    ColumnSeriesRenderer() => s.borderColor,
    _ => null,
  };
  if (border != null && border.a > 0 && s.borderWidth > 0) return border;
  return s.color;
}

_Hit? _read(
  RenderBox box,
  Offset globalPointer,
  String Function(double) xLabel,
  String Function(double) yLabel,
) {
  final all = _seriesUnder(box);
  if (all.isEmpty) return null;
  // Every series fills the plot area.
  final toBox = all.first.getTransformTo(box);
  final local = all.first.globalToLocal(globalPointer);
  final area = Offset.zero & all.first.size;
  if (!area.inflate(1).contains(local)) return null;

  // Each series' nearest point; the nearest of them all sets the x.
  final counts = <int>[];
  final sorted = <bool>[];
  double? x;
  var lineX = 0.0;
  for (final s in all) {
    final n = math.min(s.dataCount, s.xValues.length);
    final asc = _ascending(s.xValues, n);
    counts.add(n);
    sorted.add(asc);
    final (i, px) = _nearest(s, n, asc, local.dx);
    if (x == null || (px - local.dx).abs() < (lineX - local.dx).abs()) {
      x = s.xValues[i].toDouble();
      lineX = px;
    }
  }
  if (x == null || lineX < area.left - 1 || lineX > area.right + 1) return null;

  final readings = <ChartReading>[];
  final dots = <(Offset, Color)>[];
  for (final (k, s) in all.indexed) {
    final n = counts[k];
    double y(int i) => s.trackballYValue(i).toDouble();
    double? value;
    if (sorted[k]) {
      value = chartValueAt(s.xValues, y, n, x, _between(s));
    } else {
      // Points in no order: only one drawn right on the line counts.
      final (i, px) = _nearest(s, n, false, lineX);
      if ((px - lineX).abs() <= 0.5 && !y(i).isNaN) value = y(i);
    }
    // Nothing there (not started, or over): not listed.
    if (value == null) continue;
    final color = _colorOf(s) ?? const Color(0xFF808080);
    readings.add(
      ChartReading(
        name: s.name,
        color: color,
        value: value,
        text: yLabel(value),
      ),
    );
    if (s is ColumnSeriesRenderer) continue;
    final at = Offset(lineX, s.pointToPixelY(x, value));
    if (area.inflate(1).contains(at)) {
      dots.add((MatrixUtils.transformPoint(toBox, at), color));
    }
  }
  if (readings.isEmpty) return null;
  return _Hit(
    readout: ChartReadout(x: x, header: xLabel(x), readings: readings),
    named: all.length > 1,
    plot: MatrixUtils.transformRect(toBox, area),
    pointer: MatrixUtils.transformPoint(toBox, local),
    lineX: MatrixUtils.transformPoint(toBox, Offset(lineX, 0)).dx,
    dots: dots,
  );
}

class _ReadoutPainter extends CustomPainter {
  _ReadoutPainter({
    required this.hit,
    required Listenable repaint,
    required this.line,
    required this.surface,
    required this.header,
    required this.name,
    required this.value,
    required this.direction,
    required this.scaler,
  }) : super(repaint: repaint);

  final _Hit? Function() hit;
  final Color line;
  final Color surface;
  final TextStyle header;
  final TextStyle name;
  final TextStyle value;
  final TextDirection direction;
  final TextScaler scaler;

  static const _padding = EdgeInsets.symmetric(horizontal: 8, vertical: 6);
  static const _swatch = 8.0;
  static const _rowGap = 3.0;

  /// Between the line and the box.
  static const _away = 10.0;
  static const _maxName = 220.0;
  static const _minName = 40.0;

  TextPainter _text(String text, TextStyle style, {double? maxWidth}) =>
      TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth ?? double.infinity);

  @override
  void paint(Canvas canvas, Size size) {
    final h = hit();
    if (h == null) return;
    canvas.drawLine(
      Offset(h.lineX, h.plot.top),
      Offset(h.lineX, h.plot.bottom),
      Paint()
        ..color = line
        ..strokeWidth = 1,
    );
    for (final (at, color) in h.dots) {
      canvas
        ..drawCircle(at, 4.5, Paint()..color = surface)
        ..drawCircle(at, 3, Paint()..color = color);
    }

    final named = h.named;
    final head = _text(h.readout.header, header);
    final values = [for (final r in h.readout.readings) _text(r.text, value)];
    final valueWidth = values.fold(0.0, (w, p) => math.max(w, p.width));
    // Beside the line, on its roomier side: long names shorten to fit there
    // rather than have the box cover the line.
    final room = math.max(h.lineX, size.width - h.lineX) - _away;
    const beforeName = _swatch + 6;
    const afterName = 12.0;
    final maxName =
        (room - _padding.horizontal - beforeName - afterName - valueWidth)
            .clamp(_minName, _maxName);
    final names = [
      for (final r in h.readout.readings)
        if (named) _text(r.name, name, maxWidth: maxName) else null,
    ];
    final nameWidth = names.fold(
      0.0,
      (w, p) => p == null ? w : math.max(w, p.width),
    );
    final lead = named ? beforeName + nameWidth + afterName : 0.0;
    final width = math.max(head.width, lead + valueWidth) + _padding.horizontal;
    var height = _padding.vertical + head.height;
    for (final v in values) {
      height += _rowGap + v.height;
    }

    // Right of the line when it fits there, else left; level with the
    // pointer.
    var left = h.lineX + _away;
    if (left + width > size.width) left = h.lineX - _away - width;
    left = math.max(0, math.min(left, size.width - width));
    final top = math.max(
      h.plot.top,
      math.min(h.pointer.dy - height / 2, h.plot.bottom - height),
    );
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, width, height),
      const Radius.circular(6),
    );
    canvas
      ..drawRRect(box, Paint()..color = surface)
      ..drawRRect(
        box.deflate(0.5),
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );

    final x = left + _padding.left;
    var y = top + _padding.top;
    head.paint(canvas, Offset(x, y));
    y += head.height;
    for (final (i, r) in h.readout.readings.indexed) {
      y += _rowGap;
      final v = values[i];
      if (names[i] case final n?) {
        canvas.drawCircle(
          Offset(x + _swatch / 2, y + v.height / 2),
          _swatch / 2,
          Paint()..color = r.color,
        );
        n.paint(canvas, Offset(x + beforeName, y + (v.height - n.height) / 2));
      }
      v.paint(canvas, Offset(left + width - _padding.right - v.width, y));
      y += v.height;
    }
    for (final p in [head, ...values, ...names.nonNulls]) {
      p.dispose();
    }
  }

  // The values live in the chart, not here: every paint reads them anew.
  @override
  bool shouldRepaint(_ReadoutPainter old) => true;
}

/// A chart value as text: two decimals at most, no trailing zeros (`148.87`,
/// `397.5`, `14`).
String chartNumber(double v) {
  var s = v.toStringAsFixed(2);
  if (s.contains('.')) s = s.replaceFirst(RegExp(r'\.?0+$'), '');
  return s == '-0' ? '0' : s;
}

/// An axis maximum for [value] that moves in coarse steps (1, 2, 2.5, 5 ×
/// 10ⁿ, with a little headroom) — a live chart's range then changes now and
/// then instead of on every update.
double stableAxisMax(double value) {
  if (value <= 0 || value.isNaN) return 1;
  final target = value * 1.05;
  final magnitude = math
      .pow(10, (math.log(target) / math.ln10).floor())
      .toDouble();
  for (final m in const [1.0, 2.0, 2.5, 5.0, 10.0]) {
    if (m * magnitude >= target) return m * magnitude;
  }
  return 10 * magnitude;
}
