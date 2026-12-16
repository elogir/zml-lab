/// Web stub: there's no command to link.
class CommandLink {
  const CommandLink(this.path, this.executable);

  static CommandLink? forThisApp() => null;

  final String path;
  final String executable;

  bool get installed => false;
  Future<void> install() async {}
  Future<void> remove() async {}
  Future<bool> onPath() async => false;
}
