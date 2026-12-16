import Cocoa
import FlutterMacOS

/// Starts the app, or when run as `zml-lab` that command (lib/cli): the same
/// code on a Flutter engine without a window, so the command has the app's
/// benchmarker, database and charts.
///
/// `zml-lab` is a symlink to the app's executable (Settings makes it). It has
/// to be: run from inside the bundle, the process would be ZML-Lab to macOS,
/// which then wouldn't open the app while a command runs.
@main
enum Launch {
  private static var engine: FlutterEngine?
  private static var activity: NSObjectProtocol?

  static func main() {
    let name = URL(fileURLWithPath: CommandLine.arguments[0]).lastPathComponent
    if name == "zml-lab" {
      runCommand(Array(CommandLine.arguments.dropFirst()))
    } else {
      _ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
    }
  }

  private static func runCommand(_ arguments: [String]) {
    // Neither a Dock icon nor a menu bar.
    NSApplication.shared.setActivationPolicy(.prohibited)
    // A benchmark's timing must not suffer from App Nap, nor the Mac sleep
    // on it.
    activity = ProcessInfo.processInfo.beginActivity(
      options: [.userInitiated, .latencyCritical], reason: "zml-lab command")

    // The engine logs the renderer it picked to stderr. It starts with stderr
    // closed off; Dart puts it back (the copy's number is its first
    // argument).
    let stderrCopy = dup(STDERR_FILENO)
    let null = open("/dev/null", O_WRONLY)
    dup2(null, STDERR_FILENO)
    close(null)

    // The main bundle is wherever the symlink is, so Flutter is told where
    // the app's code and assets are: Contents/Frameworks, beside the
    // executable's Contents/MacOS.
    let contents = Bundle.main.executableURL?.resolvingSymlinksInPath()
      .deletingLastPathComponent().deletingLastPathComponent()
    let project = FlutterDartProject(
      precompiledDartBundle: contents.flatMap {
        Bundle(url: $0.appendingPathComponent("Frameworks/App.framework"))
      })
    project.dartEntrypointArguments = ["\(stderrCopy)"] + arguments
    let engine = FlutterEngine(
      name: "zml-lab", project: project, allowHeadlessExecution: true)
    self.engine = engine
    guard engine.run(withEntrypoint: "cliMain") else {
      dup2(stderrCopy, STDERR_FILENO)
      fputs("zml-lab: the Flutter engine didn't start\n", stderr)
      exit(70)
    }
    // Until Dart exits.
    RunLoop.main.run()
  }
}

class AppDelegate: FlutterAppDelegate {
  override func applicationWillFinishLaunching(_ notification: Notification) {
    // macOS's press-and-hold accent picker suppresses auto-repeat for letter
    // keys, which is wrong for a tool built around terminals (hold a key in a
    // shell, or w/s-zoom in xprof, and expect it to repeat). Opt this app out,
    // like other terminal apps do, so held keys repeat everywhere.
    UserDefaults.standard.register(defaults: ["ApplePressAndHoldEnabled": false])
    super.applicationWillFinishLaunching(notification)
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
