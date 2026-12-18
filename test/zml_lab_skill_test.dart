// The zml-lab skill (.agents/skills/zml-lab) tells agents how to use the
// command without its help: what it writes has to work.
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/cli/cli_io.dart';

void main() {
  final skill = File('.agents/skills/zml-lab/SKILL.md').readAsStringSync();
  final (:lines, :options) = commandsIn(skill);

  late ProviderContainer container;
  late CommandRunner<int> runner;
  setUp(() {
    container = ProviderContainer();
    runner = cliRunner(container);
  });
  tearDown(() => container.dispose());

  test('its command lines are ones zml-lab takes', () {
    expect(lines.length, greaterThan(20));
    for (final line in lines) {
      expect(() => check(runner, line), returnsNormally, reason: line);
    }
  });

  test('the options it names on their own are some command\'s', () {
    expect(options, containsAll(['--at', '-c']));
    final known = {
      for (final c in runner.commands.values)
        for (final o in c.argParser.options.values) ...[
          '--${o.name}',
          if (o.negatable ?? false) '--no-${o.name}',
          if (o.abbr case final abbr?) '-$abbr',
        ],
    };
    expect(options.difference(known), isEmpty);
  });

  test('it has every command', () {
    final named = {for (final line in lines) words(line)[1]};
    expect(
      {
        for (final c in runner.commands.values)
          if (!c.hidden) c.name,
      }.difference(named),
      // Tab completion is for people.
      {'completions'},
    );
  });

  test('what it would miss is caught', () {
    for (final bad in [
      'zml-lab lst',
      'zml-lab ls --machine gpu-box',
      'zml-lab ls --sort speed',
      'zml-lab perf gpu-box:8000 --turns last',
    ]) {
      expect(() => check(runner, bad), throwsA(anything), reason: bad);
    }
    final found = commandsIn(
      '```sh\nzml-lab ls -u   # `zml-lab nope`\n```\nor `zml-lab rm "a b" '
      '--yes`, with `--at 9` or `--png run.png`',
    );
    expect(found.lines, ['zml-lab ls -u', 'zml-lab rm "a b" --yes']);
    expect(found.options, {'--at', '--png'});
  });
}

/// The zml-lab command lines in [markdown]'s code, and the options its text
/// names on their own (`--at 95.7`).
({List<String> lines, Set<String> options}) commandsIn(String markdown) {
  final fence = RegExp(r'^```\w*\n(.*?)^```', multiLine: true, dotAll: true);
  final blocks = [for (final m in fence.allMatches(markdown)) m[1]!];
  final spans = [
    for (final m in RegExp(
      '`([^`\n]+)`',
    ).allMatches(markdown.replaceAll(fence, '')))
      m[1]!,
  ];
  bool command(String code) => code.startsWith('zml-lab ');
  return (
    lines: [
      for (final block in blocks)
        for (final line in block.split('\n'))
          if (command(line)) line.replaceFirst(RegExp(r'\s+# .*$'), ''),
      ...spans.where(command),
    ],
    options: {
      for (final span in spans)
        if (span.startsWith('-'))
          for (final word in words(span))
            if (RegExp('^--?[a-z]').hasMatch(word)) word,
    },
  );
}

/// Throws unless [line] is a command with the options it has, and the values
/// they allow.
void check(CommandRunner<int> runner, String line) {
  final args = words(line).skip(1).toList();
  if (args.first == 'help') return;
  final command = runner.commands[args.first];
  if (command == null) throw UsageException('no ${args.first}', line);
  command.argParser.parse(args.skip(1));
}

/// [line]'s words as a shell has them: quotes keep theirs together.
List<String> words(String line) => [
  for (final m in RegExp(
    r'''(?:"(?:\$\([^)]*\)|[^"])*"|[^\s"])+''',
  ).allMatches(line))
    m[0]!.replaceAll('"', ''),
];
