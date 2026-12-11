import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

/// Shows [message] in a small box by [child] once the pointer has rested on
/// it: under it, or over it when there's no room below.
class AppTooltip extends StatefulWidget {
  const AppTooltip({
    super.key,
    required this.message,
    required this.child,
    this.wait = const Duration(milliseconds: 350),
  });

  final String message;
  final Widget child;

  /// How long the pointer rests before the box shows.
  final Duration wait;

  @override
  State<AppTooltip> createState() => _AppTooltipState();
}

class _AppTooltipState extends State<AppTooltip> {
  final _portal = OverlayPortalController();
  Timer? _timer;

  /// Where [AppTooltip.child] is in the overlay, taken as the box shows.
  Rect _target = Rect.zero;

  void _show() {
    final box = context.findRenderObject();
    final overlay = Overlay.maybeOf(context)?.context.findRenderObject();
    if (!mounted || box is! RenderBox || overlay is! RenderBox) return;
    if (!box.attached || !box.hasSize) return;
    setState(() {
      _target = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
    });
    _portal.show();
  }

  void _hide() {
    _timer?.cancel();
    _timer = null;
    if (_portal.isShowing) _portal.hide();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.text.small.copyWith(color: c.textPrimary);
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => Positioned.fill(
        // Only to read: it never takes the pointer from what's under it.
        child: IgnorePointer(
          child: CustomSingleChildLayout(
            delegate: _Beside(_target),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: AppRadius.smAll,
                border: Border.all(color: c.borderStrong),
              ),
              child: Text(widget.message, style: style),
            ),
          ),
        ),
      ),
      child: MouseRegion(
        opaque: false,
        onEnter: (_) {
          _timer?.cancel();
          _timer = Timer(widget.wait, _show);
        },
        onExit: (_) => _hide(),
        child: Listener(
          // A click is for what's under the pointer, not for reading on.
          onPointerDown: (_) => _hide(),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Puts the box under [target], its left edge on the target's — moved in
/// from the overlay's edges, and over the target when it doesn't fit below.
class _Beside extends SingleChildLayoutDelegate {
  _Beside(this.target);

  final Rect target;

  static const _gap = 6.0;
  static const _edge = 8.0;
  static const _maxWidth = 440.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.max(
          0,
          math.min(_maxWidth, constraints.maxWidth - 2 * _edge),
        ),
        maxHeight: math.max(0, constraints.maxHeight - 2 * _edge),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = math.max(
      _edge,
      math.min(target.left, size.width - childSize.width - _edge),
    );
    final below = target.bottom + _gap;
    final y = below + childSize.height <= size.height - _edge
        ? below
        : math.max(_edge, target.top - _gap - childSize.height);
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_Beside old) => old.target != target;
}

/// One line of [text], cut short with an ellipsis where it doesn't fit —
/// and then shown whole in a tooltip when the pointer rests on it.
class OneLineText extends StatelessWidget {
  const OneLineText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(this.style);
    final line = Text(
      text,
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout(maxWidth: constraints.maxWidth);
        final cut = painter.didExceedMaxLines;
        painter.dispose();
        return cut ? AppTooltip(message: text, child: line) : line;
      },
    );
  }
}
