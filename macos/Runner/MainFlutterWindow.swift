import Cocoa
import FlutterMacOS
import WebKit

private final class FocusableAdkWebView: WKWebView {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
    true
  }

  override func mouseDown(with event: NSEvent) {
    window?.makeFirstResponder(self)
    super.mouseDown(with: event)
  }

  override func rightMouseDown(with event: NSEvent) {
    window?.makeFirstResponder(self)
    super.rightMouseDown(with: event)
  }
}

private final class AdkWebContainerView: NSView, WKNavigationDelegate, WKUIDelegate {
  let webView: WKWebView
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
        self.window?.makeFirstResponder(self.webView)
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
    webView.frame = bounds
  }

  override func layout() {
    super.layout()
    webView.frame = bounds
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
