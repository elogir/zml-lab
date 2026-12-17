import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/util/format.dart';
import '../../features/perf/domain/run_recorder.dart';
import '../../features/saved_benchmarks/domain/saved_entry.dart';
import '../runs.dart';
import '../term/style.dart';
import '../term/table.dart';

/// `zml-lab ls`: the saved runs, as the Saved benchmarks tab's table.
class LsCommand extends Command<int> {
  LsCommand(this._container) {
    argParser
      ..addOption(
        'kind',
        allowed: [for (final k in SavedKind.values) k.name],
        help: 'Only perf reports, or only chat benchmarks.',
      )
      ..addOption('hardware', help: 'Only runs on hardware with this in it.')
      ..addOption('model', help: 'Only models with this in their name.')
      ..addOption(
        'sort',
        abbr: 's',
        allowed: [for (final k in SavedSortKey.values) k.name],
        defaultsTo: SavedSortKey.date.name,
        help: 'date and throughput go highest first, the others lowest first.',
      )
      ..addFlag('reverse', abbr: 'r', negatable: false, help: 'Turn it around.')
      ..addOption('limit', abbr: 'n', help: 'At most this many.')
      ..addFlag(
        'unsaved',
        abbr: 'u',
        negatable: false,
        help:
            'The last $unsavedKept perf runs not saved instead, the '
            "app's and zml-lab perf's (zml-lab save adds them).",
      )
      ..addFlag('json', negatable: false, help: 'For scripts.');
  }

  final ProviderContainer _container;

  @override
  String get name => 'ls';

  @override
  List<String> get aliases => const ['list'];

  @override
  String get description => 'List the saved runs.';

  @override
  String get invocation => 'zml-lab ls [search words] [options]';

  @override
  Future<int> run() async {
    final args = argResults!;
    final limit = switch (args.option('limit')) {
      null => null,
      final text => switch (int.tryParse(text)) {
        final n? when n > 0 => n,
        _ => usageException('--limit takes a number, not "$text"'),
      },
    };
    final key = SavedSortKey.values.byName(args.option('sort')!);
    final unsaved = args.flag('unsaved');
    final runs = unsaved ? await unsavedRuns() : await savedRuns(_container);
    final mark = unsaved ? 'u' : '';
    final shown = listedRuns(
      runs,
      browse: SavedBrowse(
        query: args.rest.join(' '),
        kind: switch (args.option('kind')) {
          null => null,
          final k => SavedKind.values.byName(k),
        },
        sortKey: key,
        descending: key.descendingFirst != args.flag('reverse'),
      ),
      hardware: args.option('hardware'),
      model: args.option('model'),
      limit: limit,
    );

    if (args.flag('json')) {
      stdout.writeln(
        const JsonEncoder.withIndent('  ').convert([
          for (final (n, e) in shown) runJson(unsaved ? 'u$n' : n, e),
        ]),
      );
      return 0;
    }
    if (shown.isEmpty) {
      stderr.writeln(
        runs.isNotEmpty
            ? 'None of the ${runs.length} ${unsaved ? 'un' : ''}saved runs '
                  'match.'
            : unsaved
            ? 'No unsaved runs.'
            : 'No saved runs yet: zml-lab perf <host:port> --save makes one.',
      );
    } else {
      runsTable(
        shown,
        mark: mark,
        width: columnsOf(stdout),
        style: TermStyle.of(stdout),
      ).forEach(stdout.writeln);
    }
    final aside = unsaved ? 0 : unsavedRunFiles().length;
    if (aside > 0 && stderr.hasTerminal) {
      stderr.writeln(
        TermStyle.of(stderr)
            .dim('\n$aside more not saved: zml-lab ls --unsaved'),
      );
    }
    return 0;
  }
}

/// [runs] as `ls` lists them, each with its number.
List<(int number, SavedEntry)> listedRuns(
  List<SavedEntry> runs, {
  SavedBrowse browse = const SavedBrowse(),
  String? hardware,
  String? model,
  int? limit,
}) {
  bool has(String? part, String text) =>
      part == null || text.toLowerCase().contains(part.toLowerCase());
  final shown = browse.apply([
    for (final e in runs)
      if (has(hardware, e.hardware ?? '') && has(model, e.model)) e,
  ]);
  final numbers = {for (final (i, e) in runs.indexed) e: i + 1};
  return [
    for (final e in limit == null ? shown : shown.take(limit)) (numbers[e]!, e),
  ];
}

/// `ls`'s table, with [mark] before each number (`u1`, an unsaved run).
List<String> runsTable(
  List<(int, SavedEntry)> runs, {
  String mark = '',
  int? width,
  TermStyle style = TermStyle.plain,
  DateTime? now,
}) => termTable(
  [
    TermColumn('#', right: true, paint: style.bold),
    const TermColumn('name', shrinks: true),
    TermColumn('kind', paint: style.dim),
    const TermColumn('hardware', shrinks: true),
    const TermColumn('model', shrinks: true),
    const TermColumn('c', right: true),
    TermColumn('tok/s', right: true, paint: style.green),
    const TermColumn('ttft', right: true),
    const TermColumn('time', right: true),
    TermColumn('when', paint: style.dim),
  ],
  [
    for (final (n, e) in runs)
      [
        '$mark$n',
        e.name,
        e.kind.name,
        e.hardware ?? 'unknown',
        e.model.isEmpty ? '–' : modelLabel(e.model),
        '${e.concurrency}',
        e.throughput.toStringAsFixed(1),
        e.ttftMs == null ? '–' : '${e.ttftMs!.round()} ms',
        '${e.seconds.toStringAsFixed(0)} s',
        formatWhen(e.createdAt, now: now),
      ],
  ],
  width: width,
  style: style,
);

/// A run as `ls --json` gives it; [number] is what the commands take.
Map<String, Object?> runJson(Object number, SavedEntry e) => {
  'number': number,
  'id': e.id,
  'kind': e.kind.name,
  'name': e.name,
  'model': e.model,
  'hardware': e.hardware,
  'concurrency': e.concurrency,
  'tokens_per_second': e.throughput,
  'ttft_p50_ms': e.ttftMs,
  'seconds': e.seconds,
  'created_at': e.createdAt.toUtc().toIso8601String(),
};
