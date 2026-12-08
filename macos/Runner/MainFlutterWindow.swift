import Cocoa
import FlutterMacOS
import WebKit

private final class FocusableAdkWebView: WKWebView {
  var isActivelyFocused: Bool {
    guard let responder = window?.firstResponder else { return false }
    if responder === self { return true }
    if let view = responder as? NSView, view.isDescendant(of: self) {
      return true
    }
    return false
  }

  override var acceptsFirstResponder: Bool {
    true
  }

  override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
    true
  }

  override func mouseDown(with event: NSEvent) {
    if !isActivelyFocused {
      window?.makeFirstResponder(self)
    }
    super.mouseDown(with: event)
  }

  override func rightMouseDown(with event: NSEvent) {
    if !isActivelyFocused {
      window?.makeFirstResponder(self)
    }
    super.rightMouseDown(with: event)
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
    if isActivelyFocused && flags.contains(.command) {
      switch event.charactersIgnoringModifiers?.lowercased() {
      case "c":
        if NSApp.sendAction(#selector(NSText.copy(_:)), to: nil, from: self) {
          return true
        }
      case "v":
        if NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: self) {
          return true
        }
      case "x":
        if NSApp.sendAction(#selector(NSText.cut(_:)), to: nil, from: self) {
          return true
        }
      case "a":
        if NSApp.sendAction(#selector(NSText.selectAll(_:)), to: nil, from: self) {
          return true
        }
      case "z":
        let selector = flags.contains(.shift)
          ? Selector(("redo:"))
          : Selector(("undo:"))
        if NSApp.sendAction(selector, to: nil, from: self) {
          return true
        }
      default:
        break
      }
    }
    return super.performKeyEquivalent(with: event)
  }
}

private final class AdkWebContainerView: NSView, WKNavigationDelegate, WKUIDelegate {
  let webView: FocusableAdkWebView
  let channel: FlutterMethodChannel
  private var lastUrl: URL?

  init(viewId: Int64, messenger: FlutterBinaryMessenger, initialUrl: String?) {
    let config = WKWebViewConfiguration()
    config.defaultWebpagePreferences.allowsContentJavaScript = true
    config.preferences.setValue(true, forKey: "developerExtrasEnabled")

    self.webView = FocusableAdkWebView(frame: .zero, configuration: config)
    self.channel = FlutterMethodChannel(
      name: "adk_web_view_\(viewId)",
      binaryMessenger: messenger
    )
    super.init(frame: .zero)

    wantsLayer = true
    autoresizingMask = [.width, .height]
    webView.wantsLayer = true
    webView.navigationDelegate = self
    webView.uiDelegate = self
    webView.autoresizingMask = [.width, .height]
    addSubview(webView)

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "loadUrl":
        if let rawUrl = call.arguments as? String,
           let url = URL(string: rawUrl) {
          self.lastUrl = url
          self.webView.load(URLRequest(url: url))
        }
        result(nil)
      case "reload":
        if self.webView.url != nil {
          self.webView.reload()
        } else if let url = self.lastUrl {
          self.webView.load(URLRequest(url: url))
        }
        result(nil)
      case "focus":
        if !self.webView.isActivelyFocused {
          self.window?.makeFirstResponder(self.webView)
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    if let rawUrl = initialUrl, let url = URL(string: rawUrl) {
      self.lastUrl = url
      webView.load(URLRequest(url: url))
    }
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func setFrameSize(_ newSize: NSSize) {
    super.setFrameSize(newSize)
    if webView.frame != bounds {
      webView.frame = bounds
    }
  }

  override func layout() {
    super.layout()
    if webView.frame != bounds {
      webView.frame = bounds
    }
  }

  override func viewWillMove(toWindow newWindow: NSWindow?) {
    if newWindow == nil, let win = window, webView.isActivelyFocused {
      win.makeFirstResponder(win.contentView)
    }
    super.viewWillMove(toWindow: newWindow)
  }

  func webView(
    _ webView: WKWebView,
    createWebViewWith configuration: WKWebViewConfiguration,
    for navigationAction: WKNavigationAction,
    windowFeatures: WKWindowFeatures
  ) -> WKWebView? {
    if navigationAction.targetFrame == nil {
      webView.load(navigationAction.request)
    }
    return nil
  }

  func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
    channel.invokeMethod("onLoadStart", arguments: webView.url?.absoluteString)
  }

  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    channel.invokeMethod("onLoadFinish", arguments: webView.url?.absoluteString)
  }

  func webView(
    _ webView: WKWebView,
    didFailProvisionalNavigation navigation: WKNavigation!,
    withError error: Error
  ) {
    let nsError = error as NSError
    if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
      return
    }
    channel.invokeMethod("onLoadError", arguments: error.localizedDescription)
  }

  func webView(
    _ webView: WKWebView,
    didFail navigation: WKNavigation!,
    withError error: Error
  ) {
    let nsError = error as NSError
    if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
      return
    }
    channel.invokeMethod("onLoadError", arguments: error.localizedDescription)
  }
}

private final class AdkWebPlatformViewFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> (NSObjectProtocol & FlutterMessageCodec)? {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withViewIdentifier viewId: Int64, arguments args: Any?) -> NSView {
    let dict = args as? [String: Any]
    let rawUrl = dict?["url"] as? String
    return AdkWebContainerView(viewId: viewId, messenger: messenger, initialUrl: rawUrl)
  }
}

private final class PresenterWindowController: NSObject, NSWindowDelegate {
  private weak var mainWindow: NSWindow?
  private let mainChannel: FlutterMethodChannel
  private var presenterWindow: NSWindow?
  private var presenterEngine: FlutterEngine?
  private var presenterChannel: FlutterMethodChannel?
  private var latestState: [String: Any]?
  private var latestPreview: FlutterStandardTypedData?
  private var peerReady = false
  private var mainWindowCloseObserver: NSObjectProtocol?

  init(mainWindow: NSWindow, messenger: FlutterBinaryMessenger) {
    self.mainWindow = mainWindow
    self.mainChannel = FlutterMethodChannel(
      name: "adk_slides/presenter_window",
      binaryMessenger: messenger
    )
    super.init()

    mainChannel.setMethodCallHandler { [weak self] call, result in
      self?.handleMainCall(call, result: result)
    }

    mainWindowCloseObserver = NotificationCenter.default.addObserver(
      forName: NSWindow.willCloseNotification,
      object: mainWindow,
      queue: .main
    ) { [weak self] _ in
      self?.closePresenterWindow()
    }
  }

  deinit {
    if let observer = mainWindowCloseObserver {
      NotificationCenter.default.removeObserver(observer)
    }
    mainChannel.setMethodCallHandler(nil)
    closePresenterWindow()
  }

  private func handleMainCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "open":
      if let state = call.arguments as? [String: Any] {
        latestState = state
      }
      result(openPresenterWindow())
    case "close":
      closePresenterWindow()
      result(true)
    case "isOpen":
      result(presenterWindow != nil)
    case "updateState":
      if let state = call.arguments as? [String: Any] {
        latestState = state
        if peerReady {
          presenterChannel?.invokeMethod("onStateUpdate", arguments: state)
        }
      }
      result(nil)
    case "updatePreview":
      if let preview = call.arguments as? FlutterStandardTypedData {
        latestPreview = preview
        if peerReady {
          presenterChannel?.invokeMethod("onPreviewUpdate", arguments: preview)
        }
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func openPresenterWindow() -> Bool {
    if let existing = presenterWindow {
      existing.makeKeyAndOrderFront(nil)
      if peerReady, let state = latestState {
        presenterChannel?.invokeMethod("onStateUpdate", arguments: state)
      }
      return true
    }

    let project = FlutterDartProject()
    let engine = FlutterEngine(
      name: "adk_presenter_window",
      project: project,
      allowHeadlessExecution: true
    )
    let viewController = FlutterViewController(engine: engine, nibName: nil, bundle: nil)

    let peerChannel = FlutterMethodChannel(
      name: "adk_slides/presenter_window_peer",
      binaryMessenger: engine.binaryMessenger
    )
    peerChannel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "ready":
        self.peerReady = true
        var payload: [String: Any] = [:]
        if let state = self.latestState {
          payload["state"] = state
        }
        if let preview = self.latestPreview {
          payload["preview"] = preview
        }
        result(payload)
      case "action":
        self.mainChannel.invokeMethod("onPresenterAction", arguments: call.arguments)
        result(true)
      case "closeSelf":
        DispatchQueue.main.async { [weak self] in
          self?.presenterWindow?.close()
        }
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    guard engine.run(withEntrypoint: "presenterMain") else {
      peerChannel.setMethodCallHandler(nil)
      engine.shutDownEngine()
      return false
    }

    let targetFrame = computeInitialFrame()
    let window = NSWindow(
      contentRect: targetFrame,
      styleMask: [.titled, .closable, .miniaturizable, .resizable],
      backing: .buffered,
      defer: false
    )
    window.title = "발표자 뷰 · ADK Dart (DevFest 2026 인천)"
    window.backgroundColor = NSColor(
      calibratedRed: 0.043,
      green: 0.071,
      blue: 0.125,
      alpha: 1.0
    )
    window.minSize = NSSize(width: 900, height: 620)
    window.isReleasedWhenClosed = false
    window.contentViewController = viewController
    window.delegate = self

    self.presenterEngine = engine
    self.presenterChannel = peerChannel
    self.presenterWindow = window

    window.makeKeyAndOrderFront(nil)
    return true
  }

  private func computeInitialFrame() -> NSRect {
    let screens = NSScreen.screens
    if screens.count > 1,
       let secondary = screens.first(where: { $0 != mainWindow?.screen }) ?? NSScreen.main {
      let visible = secondary.visibleFrame
      let width = min(1280.0, visible.width - 40.0)
      let height = min(820.0, visible.height - 40.0)
      let originX = visible.origin.x + (visible.width - width) * 0.5
      let originY = visible.origin.y + (visible.height - height) * 0.5
      return NSRect(x: originX, y: originY, width: width, height: height)
    }

    let visible = mainWindow?.screen?.visibleFrame
      ?? NSScreen.main?.visibleFrame
      ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
    let width = min(1200.0, visible.width - 40.0)
    let height = min(780.0, visible.height - 40.0)
    let mainFrame = mainWindow?.frame ?? visible
    let offsetX = min(
      visible.maxX - width - 16.0,
      max(visible.minX + 20.0, mainFrame.minX + 60.0)
    )
    let offsetY = min(
      visible.maxY - height - 20.0,
      max(visible.minY + 20.0, mainFrame.minY + 30.0)
    )
    return NSRect(x: offsetX, y: offsetY, width: width, height: height)
  }

  private func closePresenterWindow() {
    if let window = presenterWindow {
      window.close()
    } else {
      teardownPresenterResources(notifyMain: false)
    }
  }

  private func teardownPresenterResources(notifyMain: Bool) {
    peerReady = false
    presenterChannel?.setMethodCallHandler(nil)
    presenterChannel = nil
    presenterWindow?.contentViewController = nil
    presenterWindow?.delegate = nil
    presenterWindow = nil
    presenterEngine?.shutDownEngine()
    presenterEngine = nil
    if notifyMain {
      mainChannel.invokeMethod("onClosed", arguments: nil)
    }
  }

  func windowWillClose(_ notification: Notification) {
    guard (notification.object as? NSWindow) === presenterWindow else {
      return
    }
    teardownPresenterResources(notifyMain: true)
  }
}

class MainFlutterWindow: NSWindow {
  private var presenterWindowController: PresenterWindowController?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    var windowFrame = self.frame
    windowFrame.size = NSSize(width: 1440, height: 810)
    self.contentViewController = flutterViewController
    self.title = "Dart와 Flutter로 끝내는 AI 에이전트 개발: ADK Dart 소개와 실전 활용기"
    self.setFrame(windowFrame, display: true)
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)
    let registrar = flutterViewController.registrar(forPlugin: "AdkWebPlatformViewPlugin")
    registrar.register(
      AdkWebPlatformViewFactory(messenger: registrar.messenger),
      withId: "adk_web_view"
    )
    self.presenterWindowController = PresenterWindowController(
      mainWindow: self,
      messenger: flutterViewController.engine.binaryMessenger
    )

    super.awakeFromNib()
  }
}
