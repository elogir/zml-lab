import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  /// Key events already dispatched once, to break a redispatch cycle between
  /// the Flutter engine and an embedded WKWebView:
  ///
  /// With the webview as first responder, WebKit delivers a keydown to the
  /// page asynchronously; when the page doesn't claim it, WebKit *re-sends
  /// the same NSEvent instance* through `[NSApp sendEvent:]`
  /// (WebViewImpl::doneWithKeyEvent) so the rest of the app gets a second
  /// chance at it. That re-sent event bubbles up to FlutterView, whose
  /// keyboard manager — also finding it unhandled — redispatches it down the
  /// responder chain, WebKit re-sends again, and the cycle spins forever
  /// (each side's own redispatch guard only covers its synchronous leg). One
  /// physical keypress became ~180k keydowns; a page that zooms while a key
  /// is held (xprof's trace viewer) zooms until the tab dies.
  ///
  /// Identity must be the event *instance* (===): WebKit re-sends the same
  /// object (WebViewImpl::doneWithKeyEvent passes the event straight to
  /// `[NSApp sendEvent:]`), while every genuine event — including
  /// auto-repeats — arrives as a fresh instance, so nothing real is ever
  /// dropped. Events are retained while in the buffer so a deallocated
  /// event's address can't be recycled into a false match.
  private var seenKeyEvents: [NSEvent] = []

  /// Files dragged onto the window, to and from Flutter's FileDropTarget
  /// (lib/core/widgets/file_drop_target.dart).
  ///
  /// The window itself takes them rather than a view laid over Flutter's:
  /// that view would also take the clicks meant for the web tabs, whose
  /// WKWebViews are inside the Flutter view.
  private var fileDrop: FlutterMethodChannel?

  /// Whether Flutter takes the files now over the window (its answer to
  /// `enter`).
  private var takesFiles = false

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let fileDrop = FlutterMethodChannel(
      name: "zml_lab/file_drop",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    // Registered only while a screen takes files: everywhere else the window
    // ignores them, as it would without any of this.
    fileDrop.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "start":
        self?.registerForDraggedTypes([.fileURL])
        result(nil)
      case "stop":
        self?.unregisterDraggedTypes()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.fileDrop = fileDrop

    super.awakeFromNib()
  }

  override func sendEvent(_ event: NSEvent) {
    if event.type == .keyDown || event.type == .keyUp {
      if seenKeyEvents.contains(where: { $0 === event }) {
        return // a re-sent echo, not a new press — drop it
      }
      seenKeyEvents.append(event)
      if seenKeyEvents.count > 16 {
        seenKeyEvents.removeFirst(seenKeyEvents.count - 16)
      }
    }
    super.sendEvent(event)
  }
}

extension MainFlutterWindow: NSDraggingDestination {
  func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    // Refused until Flutter answers, a few milliseconds later: the next
    // draggingUpdated (they keep coming while the pointer rests) says so.
    takesFiles = false
    fileDrop?.invokeMethod("enter", arguments: nil) { [weak self] answer in
      self?.takesFiles = answer as? Bool ?? false
    }
    return []
  }

  func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
    takesFiles ? .copy : []
  }

  func draggingExited(_ sender: NSDraggingInfo?) {
    takesFiles = false
    fileDrop?.invokeMethod("exit", arguments: nil)
  }

  /// However the drag ended: files let go before Flutter's answer was passed
  /// on are refused, and what it showed for them has to go.
  func draggingEnded(_ sender: NSDraggingInfo) {
    draggingExited(sender)
  }

  func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    takesFiles = false
    let urls = sender.draggingPasteboard.readObjects(
      forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
    fileDrop?.invokeMethod("drop", arguments: urls.map(\.path))
    return !urls.isEmpty
  }
}
