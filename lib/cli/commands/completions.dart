import 'dart:io';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../repositories/machine_repository.dart';
import '../complete.dart';
import '../runs.dart';

/// `zml-lab completions <shell>`: the script that gives a shell Tab
/// completion.
class CompletionsCommand extends Command<int> {
  @override
  String get name => 'completions';

  @override
  String get description =>
      "Print the script that has a shell complete zml-lab's commands, "
      'options, runs and machines on Tab.\n\n'
      'fish: Settings adds it along with the command. By hand,\n'
      '  zml-lab completions fish > ~/.config/fish/completions/zml-lab.fish\n'
      'zsh: in ~/.zshrc, after compinit,\n'
      '  source <(zml-lab completions zsh)\n'
      'bash: in ~/.bashrc,\n'
      '  eval "\$(zml-lab completions bash)"';

  @override
  String get summary => 'Print the script for Tab completion.';

  @override
  String get invocation =>
      'zml-lab completions <${completionScripts.keys.join('|')}>';

  @override
  int run() {
    final shell = argResults!.rest.singleOrNull;
    final script = completionScripts[shell];
    if (script == null) usageException('For which shell?');
    stdout.write(script);
    return 0;
  }
}

/// `zml-lab __complete <words…>`: what those scripts call on Tab. A line per
/// completion, what it is after a tab.
class CompleteCommand extends Command<int> {
  CompleteCommand(this._container);

  final ProviderContainer _container;

  /// The words are another command's, its options included.
  @override
  final argParser = ArgParser.allowAnything();

  @override
  bool get hidden => true;

  @override
  String get name => '__complete';

  @override
  String get description => 'What can come next on a command line.';

  @override
  Future<int> run() async {
    final found = await complete(
      runner!,
      argResults!.rest,
      CompletionSources(
        saved: () => savedRuns(_container),
        unsaved: unsavedRuns,
        machines: () =>
            _container.read(machineRepositoryProvider).allMachines(),
      ),
    );
    for (final c in found) {
      // One line, whatever's in it.
      final about = c.about.replaceAll(RegExp(r'\s+'), ' ').trim();
      stdout.writeln(about.isEmpty ? c.value : '${c.value}\t$about');
    }
    return 0;
  }
}
