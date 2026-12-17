import 'dart:io';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';

import '../core/util/format.dart';
import '../features/perf/domain/bench_runner.dart' show expandUserPath;
import '../features/perf/domain/run_recorder.dart';
import '../features/saved_benchmarks/domain/saved_entry.dart';
import '../models/machine.dart';
import 'target.dart';

/// One thing Tab can put on the command line, and what the shell says beside
/// it.
typedef Completion = ({String value, String about});

/// What completions look up: only what a command line needs is asked for.
class CompletionSources {
  const CompletionSources({
    required this.saved,
    required this.unsaved,
    required this.machines,
  });

  /// The saved runs, newest first, and those that aren't.
  final Future<List<SavedEntry>> Function() saved;
  final Future<List<SavedEntry>> Function() unsaved;
  final Future<List<Machine>> Function() machines;
}

/// What can come next on a command line: [words] are those after `zml-lab`
/// up to the cursor, the last one as far as it's typed (empty for a new
/// one).
///
/// Everything that fits there, whatever's typed of it: the shells match it,
/// each its own way. But not for paths, where only the folder being typed
/// is listed.
Future<List<Completion>> complete(
  CommandRunner<Object?> runner,
  List<String> words,
  CompletionSources sources,
) async {
  final typed = words.isEmpty ? '' : words.last;
  final before = words.isEmpty
      ? const <String>[]
      : words.sublist(0, words.length - 1);
  final commands = [
    // Listed under its aliases too.
    for (final MapEntry(:key, value: c) in runner.commands.entries)
      if (key == c.name && !c.hidden) (value: c.name, about: c.summary),
  ];
  if (before.isEmpty) {
    return typed.startsWith('-')
        ? const []
        : [...commands, (value: 'help', about: "Show a command's options.")];
  }
  if (before.first == 'help') return before.length == 1 ? commands : const [];
  final command = runner.commands[before.first];
  if (command == null) return const [];
  final options = command.argParser;

  // An option's value: `--sort ‸`, `-s ‸`, `--sort=‸`.
  if (typed.startsWith('--') && typed.contains('=')) {
    final at = typed.indexOf('=');
    final option = options.options[typed.substring(2, at)];
    if (option == null || option.isFlag) return const [];
    return [
      for (final v in await _values(option, typed.substring(at + 1), sources))
        (value: '${typed.substring(0, at + 1)}${v.value}', about: v.about),
    ];
  }
  if (_valueOf(options, before.last) case final option?) {
    return _values(option, typed, sources);
  }

  if (typed.startsWith('-')) {
    return [
      for (final o in options.options.values)
        if (!o.hide) ...[
          (value: '--${o.name}', about: o.help ?? ''),
          // Off, for what's on unless told.
          if (o.isFlag && (o.negatable ?? false) && o.defaultsTo == true)
            (value: '--no-${o.name}', about: ''),
        ],
    ];
  }

  // What's been given already, without the options and their values.
  final given = <String>{
    for (final (i, w) in before.indexed)
      if (i > 0 &&
          !w.startsWith('-') &&
          _valueOf(options, before[i - 1]) == null)
        w,
  };
  Future<List<Completion>> runs() async => [
    ...runCompletions(await sources.saved()),
    ...await _unsaved(sources),
  ];
  final found = switch (command.name) {
    'show' =>
      given.isEmpty
          ? [...await runs(), ..._paths(typed, _isRunFile)]
          : const <Completion>[],
    'compare' ||
    'edit' ||
    'analyze' => [...await runs(), ..._paths(typed, _isRunFile)],
    'rm' || 'export' => await runs(),
    'save' => [
      ...await _unsaved(sources),
      ..._paths(
        typed,
        (f) => _isRunFile(f) || f.endsWith('.json') || f.endsWith('.zip'),
      ),
    ],
    'perf' when given.isEmpty => [
      for (final m in await sources.machines())
        (
          value: '${m.name}:${CliTarget.defaultPort}',
          about: [m.address, ?m.gpus].join(' · '),
        ),
    ],
    'completions' when given.isEmpty => [
      for (final shell in completionScripts.keys) (value: shell, about: ''),
    ],
    _ => const <Completion>[],
  };
  return [
    for (final c in found)
      if (!given.contains(c.value)) c,
  ];
}

/// The option [word] gives a value to with the next one; null when it's
/// something else, or a flag.
Option? _valueOf(ArgParser parser, String word) {
  final Option? option;
  if (word.startsWith('--')) {
    option = parser.options[word.substring(2)];
  } else if (word.length == 2 && word.startsWith('-')) {
    option = parser.findByAbbreviation(word.substring(1));
  } else {
    return null;
  }
  return option == null || option.isFlag ? null : option;
}

Future<List<Completion>> _values(
  Option option,
  String typed,
  CompletionSources sources,
) async {
  if (option.allowed case final allowed?) {
    return [for (final v in allowed) (value: v, about: '')];
  }
  Future<List<Completion>> among(String Function(SavedEntry) of) async => [
    for (final (value, count) in facet(await sources.saved(), of))
      (value: value, about: count == 1 ? '1 run' : '$count runs'),
  ];
  return switch (option.name) {
    'png' || 'output' || 'dataset' => _paths(typed, (_) => true),
    'machine' => among((e) => e.machine),
    'model' => among((e) => e.model),
    // The machines' first: they say it the way the next run will.
    'hardware' => {
      for (final m in await sources.machines())
        if (m.hardware.isNotEmpty) m.hardware: m.name,
      for (final c in await among((e) => e.hardware ?? '')) c.value: c.about,
    }.entries.map((e) => (value: e.key, about: e.value)).toList(),
    _ => const [],
  };
}

/// [runs] (newest first) by name; those sharing one by their number, the
/// only way to say which. So is a name that isn't one line: a completion is.
List<Completion> runCompletions(List<SavedEntry> runs) {
  final names = <String, int>{};
  for (final r in runs) {
    names[r.name] = (names[r.name] ?? 0) + 1;
  }
  return [
    for (final (i, r) in runs.indexed)
      names[r.name] == 1 && !r.name.contains(RegExp(r'[\t\r\n]'))
          ? (value: r.name, about: _about(r))
          : (value: '${i + 1}', about: '${r.name} · ${_about(r)}'),
  ];
}

Future<List<Completion>> _unsaved(CompletionSources sources) async => [
  for (final (i, r) in (await sources.unsaved()).indexed)
    (value: 'u${i + 1}', about: '${r.name} · ${_about(r)} · not saved'),
];

String _about(SavedEntry r) =>
    '${r.throughput.toStringAsFixed(0)} tok/s · ${formatWhen(r.createdAt)}';

bool _isRunFile(String path) => path.endsWith(runFileExtension);

/// The folders, and the files that [fit], in the folder [typed] is a path
/// into; folders end with `/`, to go on from.
List<Completion> _paths(String typed, bool Function(String) fit) {
  final slash = typed.lastIndexOf('/');
  final folder = typed.substring(0, slash + 1);
  final name = typed.substring(slash + 1);
  final List<FileSystemEntity> inside;
  try {
    inside = Directory(folder.isEmpty ? '.' : expandUserPath(folder))
        .listSync();
  } on FileSystemException {
    return const [];
  }
  final found = <Completion>[];
  for (final f in inside) {
    final base = f.path.split('/').last;
    if (!base.toLowerCase().startsWith(name.toLowerCase())) continue;
    // Hidden ones only when asked for.
    if (base.startsWith('.') && !name.startsWith('.')) continue;
    if (FileSystemEntity.isDirectorySync(f.path)) {
      found.add((value: '$folder$base/', about: ''));
    } else if (fit(base)) {
      found.add((value: '$folder$base', about: ''));
    }
  }
  return found..sort((a, b) => a.value.compareTo(b.value));
}

/// The first line of the scripts below, and how a file is known to be one.
const completionMark =
    "# Tab completion for zml-lab, from ZML-Lab: it's the command that knows "
    'what fits.';

/// What has each shell ask `zml-lab __complete` on Tab. They call the
/// command as it was typed, so any copy of it completes itself.
const completionScripts = {
  'fish':
      '''
$completionMark
function __zml_lab_complete
    set -l words (commandline -opc)
    set -l typed (commandline -ct)
    command \$words[1] __complete \$words[2..] "\$typed" 2>/dev/null
end
complete -c zml-lab -f -k -a '(__zml_lab_complete)'
''',
  'zsh':
      r'''
#compdef zml-lab
'''
      '$completionMark\n'
      r'''
_zml-lab() {
  local line value
  local -a names shown folders
  for line in "${(@f)$(${(Q)words[1]} __complete "${(@Q)words[2,CURRENT]}" 2>/dev/null)}"; do
    value=${line%%$'\t'*}
    [[ -z $value ]] && continue
    if [[ $value == */ ]]; then
      folders+=("$value")
    else
      names+=("$value")
      shown+=("${line/$'\t'/  -- }")
    fi
  done
  (( $#names )) && compadd -V runs -l -d shown -a names
  (( $#folders )) && compadd -S '' -a folders
}
if [[ ${funcstack[1]} == _zml-lab ]]; then _zml-lab "$@"; else compdef _zml-lab zml-lab; fi
''',
  'bash':
      '$completionMark\n'
      r'''
_zml_lab() {
  local line value typed=${COMP_WORDS[COMP_CWORD]}
  COMPREPLY=()
  while IFS= read -r line; do
    value=${line%%$'\t'*}
    [[ -n $value && $value == "$typed"* ]] && COMPREPLY+=("$(printf %q "$value")")
  done < <("${COMP_WORDS[0]}" __complete "${COMP_WORDS[@]:1:COMP_CWORD}" 2>/dev/null)
  # A folder is to go on from: no space after it.
  if [[ ${#COMPREPLY[@]} -eq 1 && ${COMPREPLY[0]} == */ ]]; then
    compopt -o nospace 2>/dev/null
  fi
}
complete -F _zml_lab zml-lab
''',
};
