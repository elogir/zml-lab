// Pictures in the terminal, through kitty's graphics protocol
// (https://sw.kovidgoyal.net/kitty/graphics-protocol/): Ghostty, kitty,
// WezTerm and ZML-Lab's own terminal draw them.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// What prints [png] like [rows] lines of text, [columns] wide, and leaves
/// the cursor on the line under it. [rows] must be fewer than the terminal
/// has: where the cursor goes after a picture that doesn't fit is undefined
/// (the prompt ends up on top of it), so taller ones go in strips
/// (`cutInStrips`).
String kittyImage(Uint8List png, {required int columns, required int rows}) {
  const piece = 4096;
  final data = base64Encode(png);
  // Makes room first, scrolling if need be, and goes back up to draw.
  final out = StringBuffer('${'\n' * rows}\x1b[${rows}A');
  // The data goes in pieces of at most 4096 bytes, as the protocol asks.
  for (var i = 0; i < data.length; i += piece) {
    final end = math.min(i + piece, data.length);
    final more = end < data.length ? 1 : 0;
    // f=100: a PNG; a=T: draw it now; C=1: leave the cursor alone; q=2: no
    // answers.
    final keys = i == 0
        ? 'f=100,a=T,C=1,q=2,c=$columns,r=$rows,m=$more'
        : 'm=$more';
    out.write('\x1b_G$keys;${data.substring(i, end)}\x1b\\');
  }
  out.write('\x1b[${rows}B\r');
  return out.toString();
}

/// A character's size in pixels.
typedef TermCell = ({int width, int height});

/// The size of a terminal's characters if it draws pictures, else null: asks
/// it to check one, for that size, then what kind of terminal it is. Every
/// terminal answers the last, so a missing first answer means no.
///
/// Listens to stdin, which can only be done once: ask once per command.
Future<TermCell?> imageCell({
  Duration timeout = const Duration(milliseconds: 500),
}) async {
  if (!stdin.hasTerminal || !stdout.hasTerminal) return null;
  // tmux answers for itself, and drops the pictures.
  if ((Platform.environment['TMUX'] ?? '').isNotEmpty) return null;
  final bool echo, line;
  try {
    echo = stdin.echoMode;
    line = stdin.lineMode;
    stdin
      ..echoMode = false
      ..lineMode = false;
  } on StdinException {
    return null;
  }
  final answered = Completer<void>();
  final got = StringBuffer();
  final sub = stdin.listen((bytes) {
    got.write(latin1.decode(bytes));
    if (_device.hasMatch('$got') && !answered.isCompleted) answered.complete();
  });
  try {
    stdout.write('\x1b_Gi=31,s=1,v=1,a=q,t=d,f=24;AAAA\x1b\\\x1b[16t\x1b[c');
    await stdout.flush();
    await answered.future.timeout(timeout, onTimeout: () {});
    return readImageCell('$got');
  } finally {
    // Before the listening ends, which closes stdin.
    stdin
      ..lineMode = line
      ..echoMode = echo;
    await sub.cancel();
  }
}

/// What a terminal's answers to [imageCell] say; null when it doesn't draw
/// pictures.
TermCell? readImageCell(String got) {
  if (!got.contains('\x1b_Gi=31;OK')) return null;
  // `ESC [ 6 ; height ; width t`. Not all say: a usual size then, which at
  // worst stretches the picture a little.
  final size = RegExp('\x1b\\[6;(\\d+);(\\d+)t').firstMatch(got);
  final height = int.parse(size?[1] ?? '0'), width = int.parse(size?[2] ?? '0');
  return width > 0 && height > 0
      ? (width: width, height: height)
      : (width: 17, height: 36);
}

/// A terminal saying what it is: `ESC [ ? 62 ; 22 c`.
final _device = RegExp('\x1b\\[\\?[0-9;]*c');
