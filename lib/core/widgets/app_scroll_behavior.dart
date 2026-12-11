import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// How everything in the app scrolls: a list pulled past its end stretches
/// away from it and springs back ([ElasticOverscroll]).
///
/// Flutter's own bounce on macOS moves the scroll position itself past the
/// end. Fingers coming back on the trackpad then hold that position where
/// it is, mid spring, and it starts again from a standstill when they lift:
/// swiping at a list that's already at its end rolls back in jerks. Here
/// the position stops at the end, and the stretch is a picture of its own
/// that a touch can't freeze.
class AppScrollBehavior extends ScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => ElasticOverscroll(axisDirection: details.direction, child: child);
}

/// Shifts a scrollable's content when it's pulled past an end — less and
/// less the further it's pulled — and springs it back when let go. A fling
/// that reaches an end bumps it the same way.
///
/// It follows the scrollable's overscroll notifications, so it needs
/// physics that stop at the ends ([ClampingScrollPhysics]). (A text field
/// never gets one: Flutter gives its line no overscroll effect.)
class ElasticOverscroll extends StatefulWidget {
  const ElasticOverscroll({
    super.key,
    required this.axisDirection,
    required this.child,
  });

  /// The way the scrollable scrolls (its content moves the other way).
  final AxisDirection axisDirection;
  final Widget child;

  @override
  State<ElasticOverscroll> createState() => _ElasticOverscrollState();
}

class _ElasticOverscrollState extends State<ElasticOverscroll>
    with SingleTickerProviderStateMixin {
  /// How far the content is shifted, in the scroll offset's direction:
  /// negative past the start, positive past the end.
  late final AnimationController _shift = AnimationController.unbounded(
    vsync: this,
  );

  /// How far the pointer has pulled past the end; the shift is what's
  /// left of it after [_resist].
  double _pull = 0;

  /// A drag is pulling right now (the spring back waits for its end).
  bool _pulling = false;

  /// Back in about a third of a second, without overshooting.
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 170,
    ratio: 1,
  );

  /// How much of a pull shows (the rest is resistance): about half at
  /// first, less and less after, never more than the viewport.
  static const _give = 0.55;

  /// How much of a fling's speed carries into the bump at an end, and the
  /// most it can be (px/s).
  static const _impact = 0.2;
  static const _maxImpact = 1200.0;

  static double _resist(double pull, double viewport) {
    if (viewport <= 0) return 0;
    final x = pull.abs();
    return pull.sign * (1 - 1 / (x * _give / viewport + 1)) * viewport;
  }

  /// The pull that shows as [shift]: [_resist] backwards.
  static double _pullFor(double shift, double viewport) {
    if (viewport <= 0) return 0;
    final d = math.min(shift.abs(), viewport * 0.99);
    return shift.sign * (1 / (1 - d / viewport) - 1) * viewport / _give;
  }

  void _springBack({double velocity = 0}) {
    _pulling = false;
    _pull = 0;
    if (_shift.value == 0 && velocity == 0) return;
    // Its future completes only if it runs to its end: not when a new pull
    // or another spring takes over.
    _shift
        .animateWith(SpringSimulation(_spring, _shift.value, 0, velocity))
        .then((_) {
          // The spring stops a hair short (its tolerance): exactly at rest.
          if (mounted && !_pulling) _shift.value = 0;
        });
  }

  bool _onScroll(ScrollNotification n) {
    // This scrollable's own, not one nested in it.
    if (n.depth != 0 ||
        n.metrics.axis != axisDirectionToAxis(widget.axisDirection)) {
      return false;
    }
    final viewport = n.metrics.viewportDimension;
    if (n is OverscrollNotification) {
      if (n.dragDetails != null) {
        // Pulled by hand. Taken up from wherever a spring back had got to,
        // so catching it mid-way doesn't jump.
        if (!_pulling) {
          _pulling = true;
          _pull = _pullFor(_shift.value, viewport);
        }
        _pull += n.overscroll;
        _shift.value = _resist(_pull, viewport);
      } else if (!_pulling && n.velocity != 0) {
        // A fling reached the end.
        _springBack(
          velocity: (n.velocity * _impact).clamp(-_maxImpact, _maxImpact),
        );
      }
    } else if (n is ScrollUpdateNotification) {
      // It scrolls again: the pull was turned round.
      if (_pulling) _springBack();
    } else if (n is ScrollEndNotification) {
      // Let go. (An end without a pull is a touch that came and went
      // during the spring back, which carries on.)
      if (_pulling) _springBack();
    }
    return false;
  }

  @override
  void dispose() {
    _shift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: AnimatedBuilder(
        animation: _shift,
        builder: (context, child) {
          final d = _shift.value;
          return ClipRect(
            // Only while shifted: the content mustn't spill past the
            // other end of its own box.
            clipBehavior: d == 0 ? Clip.none : Clip.hardEdge,
            child: Transform.translate(
              offset: switch (widget.axisDirection) {
                AxisDirection.down => Offset(0, -d),
                AxisDirection.up => Offset(0, d),
                AxisDirection.right => Offset(-d, 0),
                AxisDirection.left => Offset(d, 0),
              },
              child: child,
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}
