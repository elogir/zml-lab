// Putting a picture on the system clipboard (Flutter's own Clipboard only
// carries text). Native only, and only where the platform has a way.
export 'image_clipboard_stub.dart'
    if (dart.library.io) 'image_clipboard_io.dart';
