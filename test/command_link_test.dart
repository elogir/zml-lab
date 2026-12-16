// Settings' zml-lab command: a link to the app, never over something else.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zml_lab/features/settings/domain/command_link_native.dart';

void main() {
  const app = '/Applications/ZML-Lab.app/Contents/MacOS/ZML-Lab';
  late Directory tmp;
  late String path;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('command-link');
    path = '${tmp.path}/bin/zml-lab';
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  Matcher refuses(String part) => throwsA(
    isA<CommandLinkException>().having(
      (e) => e.message,
      'message',
      contains(part),
    ),
  );

  test('is added, with its folder, and removed', () async {
    final link = CommandLink(path, app);
    expect(link.installed, isFalse);
    await link.install();
    expect(link.installed, isTrue);
    expect(Link(path).targetSync(), app);
    await link.remove();
    expect(link.installed, isFalse);
    expect(Link(path).existsSync(), isFalse);
    await link.remove();
  });

  test('replaces another copy of the app\'s', () async {
    await CommandLink(
      path,
      '/old/ZML-Lab.app/Contents/MacOS/ZML-Lab',
    ).install();
    final link = CommandLink(path, app);
    expect(link.installed, isFalse);
    await link.install();
    expect(link.installed, isTrue);
  });

  test('leaves anything else alone', () async {
    File(path)
      ..createSync(recursive: true)
      ..writeAsStringSync('mine');
    final link = CommandLink(path, app);
    await expectLater(link.install(), refuses('another file'));
    await link.remove();
    expect(File(path).readAsStringSync(), 'mine');

    File(path).deleteSync();
    Link(path).createSync('/usr/bin/true');
    await expectLater(link.install(), refuses('another file'));
    await link.remove();
    expect(Link(path).targetSync(), '/usr/bin/true');
  });

  test('fish gets its completions along, and loses them', () async {
    final fish = '${tmp.path}/fish';
    final script = File('$fish/completions/zml-lab.fish');
    final link = CommandLink(path, app, fishConfig: fish);
    // Nothing made for a shell that isn't there.
    await link.install();
    expect(Directory(fish).existsSync(), isFalse);

    Directory(fish).createSync();
    await link.install();
    expect(script.readAsStringSync(), contains('complete -c zml-lab'));
    await link.remove();
    expect(script.existsSync(), isFalse);

    // One the user wrote stays theirs.
    script.writeAsStringSync('# mine');
    await link.install();
    await link.remove();
    expect(script.readAsStringSync(), '# mine');
  });

  test('not to an app that won\'t stay where it is', () async {
    for (final exe in [
      '/Volumes/ZML-Lab/ZML-Lab.app/Contents/MacOS/ZML-Lab',
      '/private/var/folders/x/AppTranslocation/1/d/ZML-Lab.app/Contents/MacOS/'
          'ZML-Lab',
    ]) {
      await expectLater(
        CommandLink(path, exe).install(),
        refuses('Applications'),
      );
    }
  });
}
