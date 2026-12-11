import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// What's painted under [boundaries] — the keys of [RepaintBoundary]s — as
/// one PNG: stacked top to bottom, [gap] apart, on [background] with
/// [padding] around.
///
/// Each is drawn whole, the part scrolled out of view included (a
/// boundary inside a scroll view keeps its full picture), at [pixelRatio]
/// device pixels per logical one. A key that isn't on screen is skipped.
Future<Uint8List> snapshotPng(
  List<GlobalKey> boundaries, {
  required Color background,
  double padding = 16,
  double gap = 16,
  double pixelRatio = 2,
}) async {
  final images = <ui.Image>[];
  try {
    for (final key in boundaries) {
      final box = key.currentContext?.findRenderObject();
      if (box is RenderRepaintBoundary && box.hasSize) {
        images.add(await box.toImage(pixelRatio: pixelRatio));
      }
    }
    if (images.isEmpty) throw StateError('nothing on screen to capture');

    final pad = (padding * pixelRatio).round();
    final between = (gap * pixelRatio).round();
    final width = images.map((i) => i.width).reduce(math.max) + 2 * pad;
    final height =
        images.fold(0, (h, i) => h + i.height) +
        between * (images.length - 1) +
        2 * pad;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..color = background,
    );
    var y = pad.toDouble();
    for (final image in images) {
      canvas.drawImage(image, Offset(pad.toDouble(), y), Paint());
      y += image.height + between;
    }
    final picture = recorder.endRecording();
    final whole = await picture.toImage(width, height);
    picture.dispose();
    try {
      final bytes = await whole.toByteData(format: ui.ImageByteFormat.png);
      return bytes!.buffer.asUint8List();
    } finally {
      whole.dispose();
    }
  } finally {
    for (final image in images) {
      image.dispose();
    }
  }
}
