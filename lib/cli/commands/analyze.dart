import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/perf/domain/run_analysis.dart';
import '../../features/perf/domain/run_recorder.dart';
import '../../features/saved_benchmarks/domain/saved_entry.dart';
import '../../models/run_meta.dart';
import '../analysis_text.dart';
import '../cli_error.dart';
import '../runs.dart';
import '../term/style.dart';

/// `zml-lab analyze`: what slowed a run down, when, and what it cost.
class AnalyzeCommand extends Command<int> {
  AnalyzeCommand(this._container) {
    argParser
      ..addOption(
        'at',
        valueHelp: 'seconds',
        help: 'A closer look at that moment of the run.',
      )
      ..addOption(
        'request',
        valueHelp: 'id',
        help: 'What happened to that request.',
      )
      ..addOption(
        'slowest',
        valueHelp: 'count',
        help: 'The requests slowest to a first token, and to decode.',
      )
      ..addFlag(
        'json',
        negatable: false,
        help: 'Everything measured, for scripts.',
      );
  }

  final ProviderContainer _container;

  @override
  String get name => 'analyze';

  @override
  String get description =>
      'Say what slowed a run down, when, and what it cost; with two runs, '
      'what changed from the first to the second.\n\n'
      'It reads when every token arrived: the dips in throughput and what '
      'went on meanwhile, what prefills cost the requests decoding, how the '
      'decode step changes, and tokens held up by the network rather than '
      'the server. It says what was measured; why, and what to change, is '
      'for whoever knows the server.\n\n'
      '<run> is a number from zml-lab ls (u1 for one not saved), a name or a '
      'part of one, or the path of a .jsonl.gz file.';

  @override
  String get summary => 'Say what slowed a run down, and what it cost.';

  @override
  String get invocation => 'zml-lab analyze <run> [<run>] [options]';

  @override
  Future<int> run() async {
    final args = argResults!;
    if (args.rest.isEmpty || args.rest.length > 2) {
      usageException(
        args.rest.isEmpty ? 'Which run?' : 'One run, or two to compare.',
      );
    }
    final closer = [
      for (final o in const ['at', 'request', 'slowest'])
        if (args.option(o) != null) o,
    ];
    if (closer.length > 1 || closer.isNotEmpty && args.rest.length > 1) {
      usageException('--${closer.first} looks at one run, and on its own');
    }
    double number(String option) => switch (double.tryParse(
      args.option(option)!.replaceFirst(RegExp(r's$'), ''),
    )) {
      final n? when n >= 0 => n,
      _ => usageException('--$option takes a number'),
    };

    final saved = await savedRuns(_container);
    final runs = [for (final what in args.rest) await _analyze(what, saved)];
    final style = TermStyle.of(stdout);
    final (name, a) = runs.first;

    if (args.flag('json')) {
      stdout.writeln(
        const JsonEncoder.withIndent('  ').convert(
          runs.length == 1
              ? {'name': name, ...a.toJson()}
              : [
                  for (final (name, a) in runs) {'name': name, ...a.toJson()},
                ],
        ),
      );
      return 0;
    }
    final List<String> lines;
    if (runs.length == 2) {
      final names = [for (final (n, _) in runs) n];
      final same = names[0] == names[1];
      lines = comparedText(
        a,
        runs.last.$2,
        nameA: same ? args.rest[0].split('/').last : names[0],
        nameB: same ? args.rest[1].split('/').last : names[1],
        width: columnsOf(stdout),
        style: style,
      );
    } else if (args.option('request') case final id?) {
      lines = requestText(a, id, style: style);
    } else if (a.tokens > 0 && args.option('at') != null) {
      lines = momentText(a, number('at'), style: style);
    } else if (a.tokens > 0 && args.option('slowest') != null) {
      lines = slowestText(a, number('slowest').round(), style: style);
    } else {
      lines = analysisText(
        a,
        name: name,
        run: args.rest.single,
        width: columnsOf(stdout),
        style: style,
      );
    }
    lines.forEach(stdout.writeln);
    return 0;
  }

  Future<(String, RunAnalysis)> _analyze(
    String what,
    List<SavedEntry> saved,
  ) async {
    var file = what.endsWith(runFileExtension) ? what : unsavedRun(what);
    String? name;
    if (file == null) {
      final entry = findSaved(what, saved);
      name = entry.name;
      // Chat benchmarks keep no token times, nor do old perf reports.
      if (entry is! PerfEntry || !runFileExists(entry.id)) {
        throw CliError(
          '"$name" has no recording to analyze: only perf runs do',
        );
      }
      file = runFilePath(entry.id);
    } else if (!File(file).existsSync()) {
      throw CliError('$file: no such file');
    }
    try {
      final trace = await readRunTrace(file);
      final label = runMetaField(trace.meta, 'label');
      return (
        name ?? (label.isEmpty ? file.split('/').last : label),
        RunAnalysis(trace),
      );
    } on FormatException catch (e) {
      throw CliError('$what: ${e.message}');
    }
  }
}
