import 'dart:typed_data';

import 'package:super_clipboard/super_clipboard.dart';

/// Puts [png] on the system clipboard as a picture, ready to paste into a
/// chat or a document (Flutter's own `Clipboard` only carries text).
Future<void> copyPngToClipboard(Uint8List png) async {
  final clipboard = SystemClipboard.instance;
  if (clipboard == null) throw UnsupportedError('no clipboard here');
  await clipboard.write([DataWriterItem()..add(Formats.png(png))]);
}
