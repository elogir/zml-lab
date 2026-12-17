import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'app_icons.dart';

/// Takes files dragged onto the window, anywhere on it, while
/// [child] is on screen. Over the window they cover [child] with what
/// dropping them does.
///
/// On macOS and Linux (`MainFlutterWindow.swift` and `file_drop.cc` are the
/// other end); elsewhere it's just [child]. With a dialog open the files are
/// refused, as a click on [child] would be.
class FileDropTarget extends StatefulWidget {
  const FileDropTarget({
    super.key,
    required this.label,
    required this.detail,
    required this.onDrop,
    required this.child,
    this.enabled = true,
  });

  /// What dropping does, and which files it's for.
  final String label;
  final String detail;

  /// Gets the dropped files' paths.
  final ValueChanged<List<String>> onDrop;

  final bool enabled;
  final Widget child;

  /// Whether files can be dropped here at all.
  static bool get works => switch (defaultTargetPlatform) {
    TargetPlatform.macOS || TargetPlatform.linux => true,
    _ => false,
  };

  @override
  State<FileDropTarget> createState() => _FileDropTargetState();
}

class _FileDropTargetState extends State<FileDropTarget> {
  // Optional: the platforms without the native side have nothing to answer.
  static const _channel = OptionalMethodChannel('zml_lab/file_drop');

  /// The target the window's files go to: the last one mounted. Going away
  /// from a screen and straight back mounts the new one before the old one
  /// is disposed, which then mustn't stop it.
  static _FileDropTargetState? _current;

  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _current = this;
    _channel.setMethodCallHandler(_onCall);
    _channel.invokeMethod<void>('start');
  }

  @override
  void dispose() {
    if (_current == this) {
      _current = null;
      _channel.invokeMethod<void>('stop');
      _channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  Future<Object?> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'enter':
        // Dialogs are routes on the root navigator, over the shell's.
        final takes =
            widget.enabled &&
            !Navigator.of(context, rootNavigator: true).canPop();
        setState(() => _hovered = takes);
        return takes;
      case 'exit':
        setState(() => _hovered = false);
      case 'drop':
        setState(() => _hovered = false);
        final paths = (call.arguments as List).cast<String>();
        if (paths.isNotEmpty) widget.onDrop(paths);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_hovered)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: CustomPaint(
              painter: _DropZonePainter(
                fill: c.window.withValues(alpha: 0.9),
                dashes: c.textFaint,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(AppIcons.upload, size: 26, color: c.textSecondary),
                  const SizedBox(height: AppSpacing.md),
                  Text(widget.label, style: context.text.bodyStrong),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    widget.detail,
                    style: context.text.smallMuted,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The drop zone: [fill] inside a border of large, thick [dashes].
class _DropZonePainter extends CustomPainter {
  const _DropZonePainter({required this.fill, required this.dashes});

  final Color fill;
  final Color dashes;

  static const _thickness = 4.0;
  static const _dash = 28.0;
  static const _gap = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    final zone = AppRadius.lgAll
        .toRRect(Offset.zero & size)
        .deflate(_thickness / 2);
    canvas.drawRRect(zone, Paint()..color = fill);
    final stroke = Paint()
      ..color = dashes
      ..style = PaintingStyle.stroke
      ..strokeWidth = _thickness;
    for (final edge in (Path()..addRRect(zone)).computeMetrics()) {
      // A whole number of dashes goes around, stretched a little to fit, so
      // the last one doesn't run into the first.
      final count = (edge.length / (_dash + _gap)).round();
      if (count == 0) continue;
      final step = edge.length / count;
      for (var i = 0; i < count; i++) {
        final start = i * step;
        canvas.drawPath(
          edge.extractPath(start, start + step * _dash / (_dash + _gap)),
          stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DropZonePainter old) =>
      old.fill != fill || old.dashes != dashes;
}
