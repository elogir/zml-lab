import 'package:flutter/foundation.dart';
import 'package:pasteboard/pasteboard.dart';

/// Whether [copyPngToClipboard] works here: everywhere but Linux, where the
/// `pasteboard` package reads pictures but doesn't write them.
bool get canCopyImages =>
    kIsWeb || defaultTargetPlatform != TargetPlatform.linux;

/// Puts [png] on the system clipboard as a picture, ready to paste into a
/// chat or a document (Flutter's own `Clipboard` only carries text).
Future<void> copyPngToClipboard(Uint8List png) => Pasteboard.writeImage(png);
