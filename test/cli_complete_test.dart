// What Tab offers on a zml-lab command line.
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/cli/commands/analyze.dart';
import 'package:zml_lab/cli/commands/compare.dart';
import 'package:zml_lab/cli/commands/completions.dart';
import 'package:zml_lab/cli/commands/edit.dart';
import 'package:zml_lab/cli/commands/export.dart';
import 'package:zml_lab/cli/commands/ls.dart';
import 'package:zml_lab/cli/commands/perf.dart';
import 'package:zml_lab/cli/commands/rm.dart';
import 'package:zml_lab/cli/commands/save.dart';
import 'package:zml_lab/cli/commands/show.dart';
import 'package:zml_lab/cli/complete.dart';
import 'package:zml_lab/features/saved_benchmarks/domain/saved_entry.dart';
import 'package:zml_lab/models/machine.dart';

import 'fixtures/saved_runs.dart';

void main() {
  late Directory tmp;
  late Directory before;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('cli-complete');
    for (final f in ['a.jsonl.gz', 'b.zip', 'notes.txt', '.hidden.jsonl.gz']) {
      File('${tmp.path}/$f').createSync();
    }
    File('${tmp.path}/more/c.jsonl.gz').createSync(recursive: true);
    before = Directory.current;
    Directory.current = tmp;
  });
  tearDown(() {
    Directory.current = before;
    tmp.deleteSync(recursive: true);
  });

  final saved = <SavedEntry>[
    PerfEntry(
      perfReport('1', name: 'llmd fp8', model: 'Qwen/Qwen3-8B', tps: 2091),
    ),
    PerfEntry(perfReport('2', name: 'tpu')),
    PerfEntry(perfReport('3', name: 'tpu', hardware: 'M4 Max')),
  ];

  /// The values offered after [line], whose end is the cursor.
  Future<List<String>> tab(String line, {bool sharing = false}) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final runner = CommandRunner<int>('zml-lab', '')
      ..addCommand(PerfCommand(container))
      ..addCommand(LsCommand(container))
      ..addCommand(ShowCommand(container))
      ..addCommand(CompareCommand(container))
      ..addCommand(SaveCommand(container))
      ..addCommand(EditCommand(container))
      ..addCommand(RmCommand(container))
      ..addCommand(ExportCommand(container))
      ..addCommand(AnalyzeCommand(container))
      ..addCommand(CompletionsCommand())
      ..addCommand(CompleteCommand(container));
    final found = await complete(
      runner,
      line.split(' '),
      CompletionSources(
        saved: () async => saved,
        unsaved: () async => [PerfEntry(perfReport('4', name: 'forgotten'))],
        machines: () async => const [
          Machine(
            id: 'g',
            name: 'gb300',
            address: '10.0.0.5',
            gpus: '4× GB300',
          ),
        ],
      ),
    );
    return [for (final c in found) c.value];
  }

  test('commands, but not the hidden one', () async {
    expect(
      await tab(''),
      unorderedEquals([
        'perf', 'ls', 'show', 'compare', 'save', 'edit', 'rm', 'completions', //
        'export', 'analyze', 'help',
      ]),
    );
    expect(await tab('help sh'), contains('show'));
    expect(await tab('help show '), isEmpty);
    expect(await tab('nope '), isEmpty);
  });

  test('options, and what they allow', () async {
    final perf = await tab('perf --');
    expect(perf, containsAll(['--concurrency', '--warmup', '--no-warmup']));
    expect(perf, isNot(contains('--no-save')));
    expect(await tab('ls --sort '), contains('throughput'));
    expect(await tab('ls -s '), contains('throughput'));
    expect(await tab('ls --sort=th'), contains('--sort=throughput'));
    for (final option in ['ls', 'edit 1']) {
      expect(await tab('$option --hardware '), [
        '4× GB300',
        '1x GB300',
        'M4 Max',
      ]);
    }
    expect(await tab('perf --concurrency '), isEmpty);
    expect(await tab('show --png '), [
      'a.jsonl.gz', 'b.zip', 'more/', //
      'notes.txt',
    ]);
  });

  test('runs: by name, or number when that\'s not enough', () async {
    const runs = ['llmd fp8', '2', '3', 'u1'];
    expect(await tab('rm '), runs);
    expect(await tab('export '), runs);
    expect(await tab('export 2 -o '), contains('more/'));
    expect(await tab('show '), [...runs, 'a.jsonl.gz', 'more/']);
    // One to show, more to compare; none twice.
    expect(await tab('show 2 '), isEmpty);
    expect(await tab('compare 2 '), isNot(contains('2')));
    // An option's value isn't a run given.
    expect(await tab('show --theme dark '), containsAll(runs));
    expect(await tab('save '), ['u1', 'a.jsonl.gz', 'b.zip', 'more/']);
  });

  test('paths go on from the folder typed', () async {
    expect(await tab('compare more/'), contains('more/c.jsonl.gz'));
    expect(
      await tab('compare ${tmp.path}/a'),
      contains('${tmp.path}/a.jsonl.gz'),
    );
    expect(await tab('compare .h'), contains('.hidden.jsonl.gz'));
    expect(await tab('compare nowhere/'), isNot(contains(contains('/'))));
  });

  test('saved machines, with the usual port', () async {
    expect(await tab('perf '), ['gb300:8000']);
    expect(await tab('perf gb300:8000 '), isEmpty);
    expect(await tab('completions '), ['fish', 'zsh', 'bash']);
  });

  test('every script says whose it is, first or after its directive', () {
    for (final MapEntry(:key, value: script) in completionScripts.entries) {
      expect(script, contains(completionMark), reason: key);
      expect(script, contains('__complete'), reason: key);
    }
    expect(completionScripts['fish'], startsWith(completionMark));
  });
}
