import 'dart:io';

/// The terminal's 16 colors, so what's printed follows its own theme. Plain
/// text when [color] is off.
class TermStyle {
  const TermStyle({required this.color});

  /// For what [out] shows: colors on a terminal, unless `NO_COLOR` is set.
  factory TermStyle.of(Stdout out) {
    final env = Platform.environment;
    return TermStyle(
      color:
          out.hasTerminal &&
          (env['NO_COLOR'] ?? '').isEmpty &&
          env['TERM'] != 'dumb',
    );
  }

  static const plain = TermStyle(color: false);

  final bool color;

  String _sgr(String code, String s) =>
      color && s.isNotEmpty ? '\x1b[${code}m$s\x1b[0m' : s;

  String bold(String s) => _sgr('1', s);
  String dim(String s) => _sgr('2', s);
  String red(String s) => _sgr('31', s);
  String green(String s) => _sgr('32', s);
  String yellow(String s) => _sgr('33', s);
  String blue(String s) => _sgr('34', s);
  String headline(String s) => _sgr('1;32', s);

  /// The color of the [i]th of several runs. Green and red come last, as in
  /// the app: they also say better and worse. Past six, the bright ones.
  String run(int i, String s, {bool bold = false}) {
    const codes = [34, 33, 35, 36, 32, 31];
    final code = codes[i % 6] + (i ~/ 6 % 2) * 60;
    return _sgr('${bold ? '1;' : ''}$code', s);
  }
}

/// How wide [out] is; null when it isn't a terminal (nothing to fit then).
int? columnsOf(Stdout out) => out.hasTerminal ? out.terminalColumns : null;
