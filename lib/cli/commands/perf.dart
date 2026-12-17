import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/perf/application/perf_controller.dart';
import '../../features/perf/domain/bench_runner.dart';
import '../../features/perf/domain/download.dart';
import '../../features/perf/domain/run_recorder.dart';
import '../../features/perf/domain/sharegpt.dart';
import '../../features/saved_benchmarks/domain/saved_entry.dart';
import '../../features/settings/application/settings_controller.dart';
import '../../models/perf_report.dart';
import '../../repositories/machine_repository.dart';
import '../cli_error.dart';
import '../output.dart';
import '../target.dart';
import '../term/chart.dart';
import '../term/style.dart';
import '../unsaved.dart';

/// `zml-lab perf`: a run of the Perf tab's benchmark.
class PerfCommand extends Command<int> {
  PerfCommand(this._container) {
    const p = PerfParams();
    argParser
      ..addSeparator('The load:')
      ..addOption(
        'concurrency',
        abbr: 'c',
        defaultsTo: '${p.concurrency}',
        help: 'Requests in flight at once.',
      )
      ..addOption(
        'duration',
        abbr: 'd',
        defaultsTo: '${p.durationSeconds}',
        help: 'Seconds to run for.',
      )
      ..addOption(
        'model',
        abbr: 'm',
        help: "The model to ask for (the server's, when it serves just one).",
      )
      ..addOption(
        'prompts',
        allowed: ['long', 'short'],
        defaultsTo: p.sequenceType,
        help: 'ShareGPT prompts whole, or cut to 512 characters.',
      )
      ..addOption(
        'turns',
        allowed: ['all', 'first'],
        defaultsTo: p.mode,
        help: "Every turn of a conversation, or only its first prompt.",
      )
      ..addOption('max-tokens', help: "Cap each reply's length.")
      ..addFlag(
        'ignore-eos',
        negatable: false,
        help: 'Every reply runs to --max-tokens.',
      )
      ..addOption(
        'reasoning',
        valueHelp: 'effort',
        help: "Sent as reasoning_effort: low, high… or llmd's 0-100 budget.",
      )
      ..addFlag(
        'warmup',
        defaultsTo: p.warmup,
        help: 'Warm the server up first.',
      )
      ..addOption(
        'dataset',
        valueHelp: 'file',
        help:
            "The ShareGPT file (the app's, unless given; downloaded if it "
            "isn't there).",
      )
      ..addOption(
        'zml-smi',
        valueHelp: 'port or url',
        help:
            "Where zml-smi serves chip metrics (the app's setting, unless "
            'given).',
      )
      ..addSeparator('Keeping the run:')
      ..addFlag(
        'save',
        abbr: 's',
        negatable: false,
        help: "Add it to the app's saved benchmarks.",
      )
      ..addOption('name', abbr: 'n', help: 'What to call it.')
      ..addOption(
        'output',
        abbr: 'o',
        valueHelp: 'file',
        help: 'Write its run file ($runFileExtension).',
      )
      ..addSeparator('The report:');
    addOutputOptions(argParser);
  }

  final ProviderContainer _container;

  /// The controller a command's run goes through: the Perf tab's, for a job
  /// of its own.
  static final _run = perfControllerProvider('cli');

  @override
  String get name => 'perf';

  @override
  String get description =>
      'Benchmark a server: ShareGPT prompts at a fixed concurrency.\n\n'
      '<target> is a saved machine or a host, and its port: gpu-box:8000. '
      'Ctrl-C stops the run and reports what it measured.';

  @override
  String get summary => 'Benchmark a server.';

  @override
  String get invocation => 'zml-lab perf <target> [options]';

  @override
  Future<int> run() async {
    final args = argResults!;
    if (args.rest.length != 1) {
      usageException(
        args.rest.isEmpty
            ? 'Against which server?'
            : 'One target at a time, not "${args.rest.join(' ')}"',
      );
    }
    final target = CliTarget.parse(
      args.rest.single,
      await _container.read(machineRepositoryProvider).allMachines(),
    );
    final out = switch (args.option('output')) {
      null => null,
      final f when f.endsWith(runFileExtension) => f,
      final f =>
        '${f.replaceFirst(RegExp(r'(\.jsonl)?(\.gz)?$'), '')}'
            '$runFileExtension',
    };
    // Said now rather than after the run.
    for (final file in [out, args.option('png')].nonNulls) {
      if (!File(file).parent.existsSync()) {
        throw CliError("can't write $file: its folder doesn't exist");
      }
    }

    var params = paramsOf(args, usageException);
    final settings = _container.read(settingsControllerProvider.notifier);
    if (args.option('dataset') case final file?) {
      settings.setPerfDatasetPath(file);
    }
    if (args.option('zml-smi') case final url?) {
      settings.setPerfChipMetricsUrl(url);
    }
    final controller = _container.read(_run.notifier);
    await _preflight(controller, given: args.option('dataset') != null);
    if (params.model.isEmpty) {
      params = params.copyWith(model: await _servedModel(target));
    }
    controller.setParams(params);

    final live = _Live(params);
    stderr.writeln(
      [
        '${target.label}:${target.port}',
        if (params.model.isNotEmpty) modelLabel(params.model),
        'c=${params.concurrency}',
        '${params.durationSeconds} s',
        '${params.sequenceType} prompts',
      ].join(' · '),
    );
    final updates = _container.listen(_run, (_, next) => live.update(next));
    var interrupted = false;
    final signals = ProcessSignal.sigint.watch().listen((_) {
      // The second one means it.
      if (interrupted) {
        live.clear();
        exit(130);
      }
      interrupted = true;
      controller.cancel();
    });
    try {
      await controller.start(
        host: target.host,
        port: target.port,
        jobName: '${target.label}:${target.port}',
        machineName: target.label,
        machine: target.machine?.name,
        hardware: [
          target.machine?.gpus,
          target.machine?.memory,
        ].nonNulls.where((s) => s.trim().isNotEmpty).join(', '),
      );
      await controller.recorded;
    } finally {
      live.clear();
      updates.close();
      await signals.cancel();
    }

    final done = _container.read(_run);
    final report = done.report;
    if (report == null) {
      if (interrupted) return 130;
      throw CliError(done.message ?? 'the run failed');
    }
    await _keep(args, controller, done, out);
    await printRun(
      PerfEntry(report.copyWith(name: _name(args, report))),
      args,
      _container,
    );
    if (interrupted) return 130;
    return report.errorCount >= report.totalRequests ? 1 : 0;
  }

  /// Throws what would keep a run from starting. The prompts are fetched if
  /// they're missing, unless they're a file [given].
  Future<void> _preflight(
    PerfController controller, {
    required bool given,
  }) async {
    if (controller.libraryProblem() case final problem?) {
      throw CliError(problem);
    }
    final problem = await controller.preflight();
    if (problem == null) return;
    if (given) throw CliError(problem);
    await _fetchPrompts(
      _container.read(settingsControllerProvider).perfDatasetPath,
    );
  }

  /// Downloads the prompts to [path], where the app looks for them too. A
  /// download cut short goes on from there the next time.
  Future<void> _fetchPrompts(String path) async {
    String mb(int bytes) => '${(bytes / 1e6).round()}';
    final total = mb(ShareGpt.bytes);
    stderr.writeln(
      'Downloading the prompts to $path, this once: $total MB from '
      '${ShareGpt.url.host}',
    );
    final download = startDownload(
      url: ShareGpt.url,
      dest: expandUserPath(path),
      sha256: ShareGpt.sha256,
    );
    if (stderr.hasTerminal) {
      download.progress.listen(
        (p) => stderr.write('\r${mb(p.received)} of $total MB'),
      );
    }
    try {
      await download.done;
    } catch (e) {
      throw CliError('$e; --dataset takes a file you have');
    } finally {
      if (stderr.hasTerminal) stderr.write('\r\x1b[K');
    }
  }

  /// The one model [target] serves; empty when it lists none (llmd takes any
  /// name).
  Future<String> _servedModel(CliTarget target) async {
    final ids = await fetchModelIds(host: target.host, port: target.port);
    if (ids.length > 1) {
      throw CliError(
        [
          'the server serves ${ids.length} models; pick one with --model:',
          for (final id in ids) '  $id',
        ].join('\n'),
      );
    }
    return ids.firstOrNull ?? '';
  }

  String _name(ArgResults args, PerfReport r) =>
      args.option('name') ??
      [
        if (r.params.model.isNotEmpty) modelLabel(r.params.model),
        r.machineName,
        'c=${r.params.concurrency}',
      ].join(' · ');

  /// Saves the run and writes its file, as asked. A run that isn't saved is
  /// set aside, for `zml-lab save` to change that.
  Future<void> _keep(
    ArgResults args,
    PerfController controller,
    PerfRun done,
    String? out,
  ) async {
    final report = done.report!;
    final name = _name(args, report);
    final recording = done.runFile;
    // First what can't go wrong on a file the options name.
    if (args.flag('save')) {
      await controller.saveReport(name);
      stderr.writeln('Saved as "$name"');
    } else if (recording != null) {
      await keepUnsaved(recording, report.id, name: name);
      if (stderr.hasTerminal) {
        stderr.writeln(
          TermStyle.of(stderr)
              .dim('Not saved to the app: zml-lab save does it now.'),
        );
      }
    }
    try {
      if (out == null) return;
      if (recording == null) {
        throw CliError(done.message ?? "the run wasn't recorded");
      }
      await writeFile(
        out,
        (_) async => exportRun(
          runFile: recording,
          meta: await namedMeta(recording, name),
          out: out,
        ),
      );
      stderr.writeln('Wrote $out');
    } finally {
      if (!args.flag('save')) await deleteRun(report.id);
    }
  }
}

/// The run the options ask for. What's left out is [PerfParams]' default, not
/// whatever the Perf tab was last set to: a command means the same every
/// time.
PerfParams paramsOf(ArgResults args, Never Function(String) usageException) {
  int? number(String option, {int least = 1}) => switch (args.option(option)) {
    null => null,
    final text => switch (int.tryParse(text)) {
      final n? when n >= least => n,
      _ => usageException('--$option takes a number, not "$text"'),
    },
  };
  final maxTokens = number('max-tokens');
  if (args.flag('ignore-eos') && maxTokens == null) {
    usageException('--ignore-eos needs --max-tokens: replies run to it');
  }
  return PerfParams(
    concurrency: number('concurrency')!,
    durationSeconds: number('duration')!,
    model: args.option('model')?.trim() ?? '',
    sequenceType: args.option('prompts')!,
    mode: args.option('turns')!,
    maxCompletionTokens: maxTokens,
    ignoreEos: args.flag('ignore-eos'),
    reasoningEffort: args.option('reasoning')?.trim() ?? '',
    warmup: args.flag('warmup'),
  );
}

/// The run as it goes, on stderr (stdout is the report's): redrawn in place
/// on a terminal, else a line as each phase starts.
class _Live {
  _Live(this._params);

  final PerfParams _params;
  final _style = TermStyle.of(stderr);
  final _terminal = stderr.hasTerminal;

  PerfRun? _run;
  Timer? _timer;
  int _lines = 0;
  String? _said;

  void update(PerfRun run) {
    _run = run;
    if (_terminal) {
      _timer ??= Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _draw(),
      );
      return;
    }
    final said = switch (run.phase) {
      PerfPhase.running => 'running',
      PerfPhase.preparing || PerfPhase.stopping => run.message,
      _ => null,
    };
    if (said != null && said != _said) stderr.writeln(_said = said);
  }

  /// Takes it off the screen, for the report.
  void clear() {
    _timer?.cancel();
    if (_lines > 0) stderr.write('\x1b[${_lines}A\x1b[J\x1b[?25h');
    _lines = 0;
  }

  void _draw() {
    final run = _run;
    if (run == null || !run.phase.isActive) return;
    final lines = liveText(
      run,
      _params,
      width: stderr.terminalColumns,
      style: _style,
    );
    stderr.write(
      [
        if (_lines > 0) '\x1b[${_lines}A',
        // No cursor, and lines too long are cut rather than wrapped: the
        // count of lines to go back up must hold.
        '\x1b[J\x1b[?25l\x1b[?7l',
        for (final l in lines) '$l\n',
        '\x1b[?7h',
      ].join(),
    );
    _lines = lines.length;
  }
}

/// What a terminal shows of [run] while it runs.
List<String> liveText(
  PerfRun run,
  PerfParams params, {
  required int width,
  TermStyle style = TermStyle.plain,
}) {
  if (run.phase == PerfPhase.preparing) {
    return ['${style.yellow('●')} ${run.message ?? 'starting…'}'];
  }
  // The last whole sample: the one still filling up reads low.
  final last = run.series.lastOrNull;
  final now = last?.tps ?? run.liveTps;
  return [
    [
      run.phase == PerfPhase.stopping
          ? '${style.yellow('●')} stopping'
          : '${style.green('●')} '
                '${run.elapsed.inSeconds} / ${params.durationSeconds} s',
      '${style.headline(now.toStringAsFixed(0))} tok/s',
      '${last?.active ?? run.active} in flight',
      '${run.requests} requests',
      if (run.errors > 0) style.red('${run.errors} failed'),
      for (final chip in run.liveChips.take(1))
        [
          if (chip.utilPercent != null) '${chip.utilPercent}%',
          if (chip.powerW != null) '${chip.powerW!.round()} W',
        ].join(' '),
    ].where((s) => s.isNotEmpty).join(style.dim('  ·  ')),
    if (run.series.length >= 2)
      ...termChart(
        [for (final t in run.series) (t.elapsedMs / 1000, t.tps)],
        width: math.min(width, 110),
        maxX: params.durationSeconds.toDouble(),
        xLabel: secondsLabel,
        style: style,
        paint: style.green,
      ),
  ];
}
