import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../output.dart';
import '../runs.dart';

/// `zml-lab show`: one run's report.
class ShowCommand extends Command<int> {
  ShowCommand(this._container) {
    addOutputOptions(argParser);
  }

  final ProviderContainer _container;

  @override
  String get name => 'show';

  @override
  String get description =>
      "Show a run's report: a saved run's, or a run file's.\n\n"
      '<run> is a number from zml-lab ls (1 is the newest, u1 the last one '
      'not saved), a name or a part of one, or the path of a .jsonl.gz file.';

  @override
  String get summary => "Show a run's report.";

  @override
  String get invocation => 'zml-lab show <run> [options]';

  @override
  Future<int> run() async {
    final args = argResults!;
    if (args.rest.isEmpty) usageException('Which run?');
    final entry = await findRun(
      args.rest.join(' '),
      await savedRuns(_container),
    );
    await printRun(entry, args, _container);
    return 0;
  }
}
