import Cocoa
import FlutterMacOS
import WebKit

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
    let config = WKWebViewConfiguration()
    config.preferences.setValue(true, forKey: "developerExtrasEnabled")
    let webView = WKWebView(frame: .zero, configuration: config)
    webView.setValue(false, forKey: "drawsBackground")

    if let dict = args as? [String: Any],
       let rawUrl = dict["url"] as? String,
       let url = URL(string: rawUrl) {
      webView.load(URLRequest(url: url))
    }

    let channel = FlutterMethodChannel(
      name: "adk_web_view_\(viewId)",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak webView] call, result in
      guard let webView = webView else {
        result(nil)
        return
      }
      switch call.method {
      case "loadUrl":
        if let rawUrl = call.arguments as? String,
           let url = URL(string: rawUrl) {
          webView.load(URLRequest(url: url))
        }
        result(nil)
      case "reload":
        webView.reload()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    return webView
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
