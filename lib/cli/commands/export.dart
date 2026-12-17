import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/perf/domain/run_recorder.dart';
import '../../features/saved_benchmarks/application/saved_benchmarks_providers.dart';
import '../../features/saved_benchmarks/domain/saved_files.dart';
import '../cli_error.dart';
import '../output.dart';
import '../runs.dart';

/// `zml-lab export`: runs as the files the app's Export writes.
class ExportCommand extends Command<int> {
  ExportCommand(this._container) {
    argParser.addOption(
      'output',
      abbr: 'o',
      valueHelp: 'file or folder',
      help:
          'Where to write: a file, a .zip of them all, or a folder to have '
          'them in one by one.',
    );
  }

  final ProviderContainer _container;

  @override
  String get name => 'export';

  @override
  String get description =>
      'Write runs as files, to keep or to take to another ZML-Lab.\n\n'
      'A perf run goes as its recording (.jsonl.gz), which show, compare and '
      'analyze read too; what has none, a chat benchmark say, as .json. '
      'Several go in one .zip. Without --output they go here, under their '
      'names.\n\n'
      'Each <run> is a number from zml-lab ls (u1 for one not saved), a name '
      'or a part of one.';

  @override
  String get summary => 'Write runs as files.';

  @override
  String get invocation => 'zml-lab export <run>… [options]';

  @override
  Future<int> run() async {
    final args = argResults!;
    if (args.rest.isEmpty) usageException('Which runs?');
    final saved = await savedRuns(_container);
    final files = <SavedFile>[];
    for (final what in args.rest) {
      if (what.endsWith(runFileExtension)) {
        throw CliError('$what is a file already');
      }
      final unsaved = unsavedRun(what);
      files.addAll(
        unsaved == null
            ? await savedRunFiles([findSaved(what, saved)])
            : [
                (
                  name: savedFileName(
                    (await readRunFile(unsaved)).name,
                    runFileExtension,
                  ),
                  bytes: await File(unsaved).readAsBytes(),
                ),
              ],
      );
    }
    final out = args.option('output');
    final written = exportTo(
      out,
      files,
      isFolder: out != null && Directory(out).existsSync(),
      today: DateTime.now(),
    );
    for (final f in written) {
      // One asked for by name is meant to be replaced; these weren't.
      if (f.path != out && File(f.path).existsSync()) {
        throw CliError('${f.path} exists already: --output says where else');
      }
    }
    for (final f in written) {
      await writeFile(f.path, (file) => file.writeAsBytes(f.bytes()));
      stdout.writeln('Wrote ${f.path}');
    }
    return 0;
  }
}

/// The files to write for [files], to [out] as given (see [ExportCommand]),
/// which [isFolder] or not.
List<({String path, List<int> Function() bytes})> exportTo(
  String? out,
  List<SavedFile> files, {
  required bool isFolder,
  required DateTime today,
}) {
  if (isFolder || (out?.endsWith('/') ?? false)) {
    final folder = out!.endsWith('/') ? out : '$out/';
    return [
      for (final f in distinctNames(files))
        (path: '$folder${f.name}', bytes: () => f.bytes),
    ];
  }
  if (out?.toLowerCase().endsWith('.zip') ?? files.length > 1) {
    final day = [
      today.year,
      '${today.month}'.padLeft(2, '0'),
      '${today.day}'.padLeft(2, '0'),
    ].join('-');
    return [
      (
        path: out ?? 'saved-benchmarks-$day.zip',
        bytes: () => zipSavedFiles(files),
      ),
    ];
  }
  if (files.length > 1) {
    throw CliError('$out: several runs go in a .zip, or a folder');
  }
  final f = files.single;
  final extension = f.name.endsWith(runFileExtension)
      ? runFileExtension
      : '.json';
  return [
    (
      path: out == null
          ? f.name
          : out.endsWith(extension)
          ? out
          // What it is, whatever was asked for: nothing reads it otherwise.
          : '${out.replaceFirst(RegExp(r'(\.jsonl|\.json)?(\.gz)?$'), '')}'
                '$extension',
      bytes: () => f.bytes,
    ),
  ];
}
