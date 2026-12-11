import 'dart:typed_data';

// Web stub: pictures are copied by the desktop app only.

bool get canCopyImages => false;

Future<void> copyPngToClipboard(Uint8List png, {String? pasteboard}) async =>
    throw UnsupportedError('copying images needs the desktop app');
