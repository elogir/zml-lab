// The `zml-lab` command's link (lib/cli), which Settings adds and removes.
// Native-only; a stub keeps the app building on web.
export 'command_link_stub.dart' if (dart.library.io) 'command_link_native.dart';
