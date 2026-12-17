import 'dart:math' as math;

import 'package:flutter/gestures.dart'
    show DragStartBehavior, PointerDeviceKind;
import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'chart_trackball.dart';

/// What a zoomed chart's axis shows, and the step between its ticks.
typedef ChartRange = ({double min, double max, double step});

/// Zooms a chart's x axis to what the mouse drags across; a double click
/// shows all of it again. Dragging in a zoomed chart zooms further.
///
/// For a chart that holds still: a live one's axis moves under the drag.
///
/// (The charts library's own zoom wants the mouse held down for a moment
/// before it's dragged, and ticks from wherever the zoom starts: 6.513s,
/// 7.513s…)
class ChartZoom extends StatefulWidget {
  const ChartZoom({super.key, required this.builder});

  /// The chart in its [ChartTrackball], its x axis over `zoom`, or all of it
  /// when that's null.
  final Widget Function(BuildContext context, ChartRange? zoom) builder;

  @override
  State<ChartZoom> createState() => _ChartZoomState();
}

class _ChartZoomState extends State<ChartZoom> {
  ChartRange? _zoom;

  /// The drag so far, in this widget's coordinates; null when there's none.
  ({double from, double to, Rect plot})? _drag;

  /// A drag shorter than this was a click that slipped.
  static const _least = 4.0;

  void _start(DragStartDetails details) {
    final plot = chartPlotArea(context.findRenderObject()! as RenderBox);
    if (plot == null || !plot.contains(details.localPosition)) return;
    final x = details.localPosition.dx;
    setState(() => _drag = (from: x, to: x, plot: plot));
  }

  void _update(DragUpdateDetails details) {
    final drag = _drag;
    if (drag == null) return;
    final x = details.localPosition.dx.clamp(drag.plot.left, drag.plot.right);
    setState(() => _drag = (from: drag.from, to: x, plot: drag.plot));
  }

  void _end() {
    final drag = _drag;
    if (drag == null) return;
    final selected = _rect(drag);
    final box = context.findRenderObject()! as RenderBox;
    final from = chartXAt(box, selected.left);
    final to = chartXAt(box, selected.right);
    setState(() {
      _drag = null;
      if (selected.width >= _least && from != null && to != null) {
        _zoom = chartRange(from, to);
      }
    });
  }

  static Rect _rect(({double from, double to, Rect plot}) drag) =>
      Rect.fromLTRB(
        math.min(drag.from, drag.to),
        drag.plot.top,
        math.max(drag.from, drag.to),
        drag.plot.bottom,
      );

  @override
  Widget build(BuildContext context) {
    final drag = _drag;
    return MouseRegion(
      cursor: SystemMouseCursors.precise,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // A finger, or two on a trackpad, scrolls the charts.
        supportedDevices: const {PointerDeviceKind.mouse},
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: _start,
        onHorizontalDragUpdate: _update,
        onHorizontalDragEnd: (_) => _end(),
        onHorizontalDragCancel: () => setState(() => _drag = null),
        onDoubleTap: () => setState(() => _zoom = null),
        child: CustomPaint(
          foregroundPainter: drag == null
              ? null
              : _SelectionPainter(_rect(drag), context.colors.accent),
          child: widget.builder(context, _zoom),
        ),
      ),
    );
  }
}

/// The range to show for what's between [from] and [to]. It starts on the round
/// tick at [from] or before it, as an axis counts its ticks from its start.
ChartRange chartRange(double from, double to) {
  final step = _roundStep((to - from) / 8);
  // A drag that starts a hair before a tick starts on it.
  final first = ((from + (to - from) * 0.02) / step).floor();
  return (min: first * step, max: to, step: step);
}

/// The y axis for what [zoom] shows of [lines] (each one's points, by x):
/// fitted to their values there, or a dip in a steady run would stay as flat
/// as it was. [between] is how they read between their points.
ChartRange fittedRange(
  ChartRange zoom,
  List<List<(double, double)>> lines, {
  ChartBetween between = ChartBetween.line,
}) {
  var low = double.infinity, high = double.negativeInfinity;
  void see(double? y) {
    if (y == null || y.isNaN) return;
    low = math.min(low, y);
    high = math.max(high, y);
  }

  for (final line in lines) {
    final xs = [for (final (x, _) in line) x];
    // Where it comes in and goes out, between two points most likely.
    for (final edge in [zoom.min, zoom.max]) {
      see(chartValueAt(xs, (i) => line[i].$2, line.length, edge, between));
    }
    for (final (x, y) in line) {
      if (x >= zoom.min && x <= zoom.max) see(y);
    }
  }
  if (low > high) return (min: 0, max: 1, step: 0.5);
  // Steady to within this is steady: not blown up into noise.
  final least = high == 0 ? 1.0 : high.abs() * 0.04;
  if (high - low < least) {
    final middle = (low + high) / 2;
    final floor = low < 0 ? double.negativeInfinity : 0.0;
    low = math.max(floor, middle - least / 2);
    high = low + least;
  }
  final step = _roundStep((high - low) / 5);
  return (
    min: (low / step).floor() * step,
    max: (high / step).ceil() * step,
    step: step,
  );
}

/// The first of 1, 2, 5 × 10ⁿ that's at least [target].
double _roundStep(double target) {
  final magnitude = math
      .pow(10, (math.log(target) / math.ln10).floor())
      .toDouble();
  return [
    1.0,
    2.0,
    5.0,
    10.0,
  ].map((m) => m * magnitude).firstWhere((s) => s >= target);
}

class _SelectionPainter extends CustomPainter {
  const _SelectionPainter(this.selected, this.color);

  final Rect selected;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = Paint()
      ..color = color
      ..strokeWidth = 1;
    canvas
      ..drawRect(selected, Paint()..color = color.withValues(alpha: 0.16))
      ..drawLine(selected.topLeft, selected.bottomLeft, edge)
      ..drawLine(selected.topRight, selected.bottomRight, edge);
  }

  @override
  bool shouldRepaint(_SelectionPainter old) =>
      old.selected != selected || old.color != color;
}
