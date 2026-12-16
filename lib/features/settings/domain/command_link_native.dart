import 'dart:io';

import '../../../cli/complete.dart';

/// The symlink that makes `zml-lab` a command: run through it, the app's
/// [executable] is the command (Launch in macos/Runner/AppDelegate.swift).
/// It points into the app, so it follows its updates.
class CommandLink {
  const CommandLink(this.path, this.executable, {this.fishConfig});

  /// `~/.local/bin/zml-lab`, to this app; null where the app has no command.
  static CommandLink? forThisApp() {
    final home = Platform.environment['HOME'];
    if (!Platform.isMacOS || home == null || home.isEmpty) return null;
    return CommandLink(
      '$home/.local/bin/zml-lab',
      Platform.resolvedExecutable,
      fishConfig: '$home/.config/fish',
    );
  }

  final String path;
  final String executable;

  /// fish's configuration folder, where its completions go along.
  final String? fishConfig;

  /// Whether the command is this app.
  bool get installed => _target == executable;

  /// Where the link points; null when there's none.
  String? get _target {
    try {
      return Link(path).targetSync();
    } on FileSystemException {
      return null;
    }
  }

  /// Adds the link, over the one another copy of the app left there. Never
  /// over anything else.
  Future<void> install() async {
    // Opened from its disk image, or from where macOS runs a quarantined
    // download: neither is there for long.
    if (executable.startsWith('/Volumes/') ||
        executable.contains('/AppTranslocation/')) {
      throw const CommandLinkException(
        'Move ZML-Lab to your Applications folder first.',
      );
    }
    final kind = await FileSystemEntity.type(path, followLinks: false);
    if (kind != FileSystemEntityType.notFound && !_isOurs) {
      throw CommandLinkException('There is another file at $path already.');
    }
    try {
      await Directory(File(path).parent.path).create(recursive: true);
      if (kind != FileSystemEntityType.notFound) await Link(path).delete();
      await Link(path).create(executable);
    } on FileSystemException catch (e) {
      throw CommandLinkException(
        'Couldn\'t write $path: ${e.osError?.message ?? e.message}.',
      );
    }
    await _addCompletions();
  }

  /// Takes the link away, if it's the app's.
  Future<void> remove() async {
    if (_isOurs) await Link(path).delete();
    final fish = _fishCompletions;
    if (fish != null && await _isOurScript(fish)) await fish.delete();
  }

  /// fish's Tab completion for the command: fish reads the file the first
  /// time zml-lab is completed. Null without fish. (zsh and bash have no such
  /// place: `zml-lab completions` is for them.)
  File? get _fishCompletions {
    final fish = fishConfig;
    return fish == null || !Directory(fish).existsSync()
        ? null
        : File('$fish/completions/zml-lab.fish');
  }

  Future<void> _addCompletions() async {
    final file = _fishCompletions;
    if (file == null) return;
    try {
      // Never over one the user wrote.
      if (await file.exists() && !await _isOurScript(file)) return;
      await file.parent.create(recursive: true);
      await file.writeAsString(completionScripts['fish']!);
    } on FileSystemException {
      // The command works without.
    }
  }

  static Future<bool> _isOurScript(File file) async {
    try {
      return (await file.readAsString()).startsWith(completionMark);
    } on FileSystemException {
      return false;
    }
  }

  /// Whether the link is this app's or another copy's, which may be gone.
  bool get _isOurs =>
      RegExp(r'\.app/Contents/MacOS/ZML-Lab$').hasMatch(_target ?? '');

  /// Whether a new terminal finds the command: asks the login shell, as the
  /// terminals set it up.
  Future<bool> onPath() async {
    final Process shell;
    try {
      shell = await Process.start(Platform.environment['SHELL'] ?? '/bin/zsh', [
        '-lic',
        'command -v zml-lab',
      ]);
    } on ProcessException {
      return false;
    }
    await shell.stdin.close();
    shell.stdout.drain<void>();
    shell.stderr.drain<void>();
    return await shell.exitCode.timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            shell.kill();
            return 1;
          },
        ) ==
        0;
  }
}

/// Why the link can't be added, as shown.
class CommandLinkException implements Exception {
  const CommandLinkException(this.message);

  final String message;

  @override
  String toString() => message;
}
