import 'dart:math' as math;

import 'package:flutter/widgets.dart' show StringCharacters;

import 'style.dart';

/// A table's column.
class TermColumn {
  const TermColumn(
    this.title, {
    this.right = false,
    this.shrinks = false,
    this.paint,
  });

  final String title;

  /// Numbers sit at the right.
  final bool right;

  /// Whether its cells may be cut short (`…`) for the table to fit.
  final bool shrinks;

  /// Colors a cell, once it's padded.
  final String Function(String)? paint;
}

const _gap = '  ';
const _minShrunk = 8;

/// How many columns [text] takes: its colors take none.
int termWidth(String text) => text.replaceAll(_sgr, '').characters.length;

final _sgr = RegExp('\x1b\\[[0-9;]*m');

/// The lines of a table: a header (dim, or as [header] paints it), then
/// [rows], whose cells may be colored already. With a [width], columns that
/// can shrink do until it fits, the widest first.
List<String> termTable(
  List<TermColumn> columns,
  List<List<String>> rows, {
  int? width,
  TermStyle style = TermStyle.plain,
  String Function(String)? header,
}) {
  final widths = [
    for (var i = 0; i < columns.length; i++)
      [
        columns[i].title,
        for (final r in rows) r[i],
      ].map(termWidth).reduce(math.max),
  ];
  if (width != null) {
    int total() =>
        widths.reduce((a, b) => a + b) + _gap.length * (widths.length - 1);
    while (total() > width) {
      var widest = -1;
      for (var i = 0; i < columns.length; i++) {
        if (columns[i].shrinks &&
            widths[i] > _minShrunk &&
            (widest < 0 || widths[i] > widths[widest])) {
          widest = i;
        }
      }
      if (widest < 0) break;
      widths[widest]--;
    }
  }

  String cell(int i, String text) {
    final w = widths[i];
    // Cut short, it loses its colors: they may be what was cut.
    final s = termWidth(text) > w
        ? '${text.replaceAll(_sgr, '').characters.take(w - 1)}…'
        : text;
    final pad = ' ' * (w - termWidth(s));
    return columns[i].right ? '$pad$s' : '$s$pad';
  }

  return [
    (header ?? style.dim)(
      [for (var i = 0; i < columns.length; i++) cell(i, columns[i].title)]
          .join(_gap)
          .trimRight(),
    ),
    for (final r in rows)
      [
        for (var i = 0; i < columns.length; i++)
          switch (columns[i].paint) {
            final paint? when style.color => paint(cell(i, r[i])),
            _ => cell(i, r[i]),
          },
      ].join(_gap).trimRight(),
  ];
}
