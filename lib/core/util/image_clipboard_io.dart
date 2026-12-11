import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Whether [copyPngToClipboard] works here: on macOS.
bool get canCopyImages => Platform.isMacOS;

/// Reads a picture from stdin and puts it on a pasteboard — the general one,
/// or the one named by the first argument — as PNG and, for the apps that
/// only paste that, TIFF.
const _script = '''
ObjC.import("AppKit");
function run(argv) {
  const data = \$.NSFileHandle.fileHandleWithStandardInput.readDataToEndOfFile;
  const image = \$.NSImage.alloc.initWithData(data);
  if (image.isNil()) throw new Error("not an image");
  const pb = argv.length > 0 && argv[0] !== ""
      ? \$.NSPasteboard.pasteboardWithName(argv[0])
      : \$.NSPasteboard.generalPasteboard;
  pb.clearContents;
  if (!pb.setDataForType(data, "public.png")) throw new Error("not written");
  pb.setDataForType(image.TIFFRepresentation, "public.tiff");
}
''';

/// Puts [png] on the system clipboard as a picture, ready to paste into a
/// chat or a document.
///
/// Through macOS's own scripting (`osascript`), which reaches the pasteboard
/// without a plugin or native code in the app. [pasteboard] names another
/// pasteboard than the clipboard: tests use one, so they leave the user's
/// clipboard alone.
Future<void> copyPngToClipboard(Uint8List png, {String? pasteboard}) async {
  if (!canCopyImages) {
    throw UnsupportedError('copying images is only supported on macOS');
  }
  final process = await Process.start('/usr/bin/osascript', [
    '-l',
    'JavaScript',
    '-e',
    _script,
    pasteboard ?? '',
  ]);
  final errors = process.stderr.transform(utf8.decoder).join();
  final drained = process.stdout.drain<void>();
  try {
    process.stdin.add(png);
    await process.stdin.close();
  } catch (_) {
    // It quit before reading it all: its exit code and stderr say why.
  }
  final code = await process.exitCode;
  await drained;
  if (code != 0) {
    throw ProcessException('osascript', const [], (await errors).trim(), code);
  }
}
