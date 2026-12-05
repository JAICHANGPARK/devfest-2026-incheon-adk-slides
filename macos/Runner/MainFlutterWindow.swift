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

class MainFlutterWindow: NSWindow {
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

    super.awakeFromNib()
  }
}
