import AppKit
import WebKit

@MainActor
protocol Page: AnyObject {
  var view: NSView { get }
  var url: URL? { get }
  var title: String { get }
  var canGoBack: Bool { get }
  var canGoForward: Bool { get }
  var busy: Bool { get }
  var progress: Double { get }
  var toolbarTint: UInt64 { get }
  var failure: String? { get }
  var update: (() -> Void)? { get set }
  var zoom: CGFloat { get set }
  func find(_ text: String, backwards: Bool, completion: @escaping (Bool) -> Void)
  func load(_ url: URL)
  func back()
  func forward()
  func reload()
  func stop()
}

@MainActor
final class WebPage: NSObject, Page, WKNavigationDelegate, WKUIDelegate {
  let capture = PageCapture()
  weak var transfers: Transfers?
  #if TESTING
    var fixturePicker: ((String, Bool, Bool, @escaping ([URL]?) -> Void) -> Void)?
  #endif
  var zoom: CGFloat {
    get { web.pageZoom }
    set { web.pageZoom = newValue }
  }
  func find(_ text: String, backwards: Bool, completion: @escaping (Bool) -> Void) {
    let options = WKFindConfiguration()
    options.backwards = backwards
    options.wraps = true
    web.find(text, configuration: options) { completion($0.matchFound) }
  }
  private(set) var revision: UInt64 = 0
  private(set) var committed = false
  var toolbarTint: UInt64 {
    guard committed, failure == nil else { return 0 }
    return PageTint.encode(theme: web.themeColor, background: web.underPageBackgroundColor)
  }
  private(set) var addon: TabExtension?
  let web: WKWebView
  var view: NSView { web }
  var url: URL? { web.url }
  var title: String { web.title ?? "" }
  var canGoBack: Bool { web.canGoBack }
  var canGoForward: Bool { web.canGoForward }
  var busy: Bool { web.isLoading }
  var progress: Double { web.estimatedProgress }
  var failure: String?
  var update: (() -> Void)?
  var didVisit: ((URL, String) -> Void)?
  var newWindow: ((WKWebViewConfiguration) -> WKWebView?)?
  var closeWindow: (() -> Void)?
  func webView(
    _ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
    for action: WKNavigationAction, windowFeatures: WKWindowFeatures
  ) -> WKWebView? {
    guard action.targetFrame == nil, addon == nil else { return nil }
    return newWindow?(configuration)
  }
  func webViewDidClose(_ webView: WKWebView) { closeWindow?() }
  private var observed: [NSKeyValueObservation] = []
  private var requested: URL?
  private var queued = false

  init(
    store: WKWebsiteDataStore, config supplied: WKWebViewConfiguration? = nil,
    addon: TabExtension? = nil
  ) {
    let config = supplied ?? WKWebViewConfiguration()
    if #available(macOS 15.4, *), config.webExtensionController != nil {
      // A popup is always a separate ordinary tab.
      config.webExtensionController = nil
      config.userContentController = WKUserContentController()
    }
    self.addon = addon
    addon?.configure(config)
    config.websiteDataStore = store
    #if TESTING
      if ProcessInfo.processInfo.environment["ARTERY_SCHEDULING"] == "throttle" {
        config.preferences.inactiveSchedulingPolicy = .throttle
      }
    #endif
    config.preferences.javaScriptCanOpenWindowsAutomatically = false
    web = WKWebView(frame: .zero, configuration: config)
    super.init()
    web.allowsBackForwardNavigationGestures = true
    web.navigationDelegate = self
    web.uiDelegate = self
    addon?.bind(web)
    watch(\.url)
    watch(\.title)
    watch(\.estimatedProgress)
    watch(\.canGoBack)
    watch(\.canGoForward)
    watch(\.isLoading)
    watch(\.themeColor)
    watch(\.underPageBackgroundColor)
  }
  private func watch<T>(_ key: KeyPath<WKWebView, T>) {
    observed.append(
      web.observe(key, options: [.new]) { [weak self] _, _ in
        MainActor.assumeIsolated { self?.changed() }
      })
  }
  private func changed() {
    guard !queued else { return }
    queued = true
    DispatchQueue.main.async { [weak self] in
      self?.queued = false
      self?.update?()
    }
  }

  func stopExtension() {
    guard let host = addon else { return }
    addon = nil
    host.stop()
    changed()
  }
  func checkExtensionScope(_ url: URL?) {
    if let addon, !addon.permits(url) { stopExtension() }
  }
  func load(_ url: URL) {
    guard let url = Bridge.safe(url) else { return }
    #if TESTING
      if let fixture = ProcessInfo.processInfo.environment["ARTERY_TEST"],
        ProcessInfo.processInfo.environment["ARTERY_URLS"] == "1"
      {
        verify(url.absoluteString.hasPrefix(fixture))
      }
    #endif
    capture.reset()
    revision &+= 1
    committed = false
    checkExtensionScope(url)
    requested = url
    failure = nil
    web.load(URLRequest(url: url))
  }
  func back() { web.goBack() }
  func forward() { web.goForward() }
  func reload() {
    if failure != nil, let requested { load(requested) } else { web.reload() }
  }
  func stop() { web.stopLoading() }

  func webView(
    _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    let url = action.request.url
    let scheme = Array((url?.scheme?.lowercased() ?? "").utf8)
    let download = action.shouldPerformDownload
    var context = artery_PageContext(
      valid_web: Bridge.safe(url) != nil,
      embedded: action.targetFrame?.isMainFrame == false,
      blank: url?.absoluteString == "about:blank",
      download: download)
    let allow = scheme.withUnsafeBufferPointer {
      artery_page_allowed($0.baseAddress, $0.count, &context)
    }
    guard allow else {
      decisionHandler(.cancel)
      return
    }
    if action.targetFrame?.isMainFrame == true && !download { checkExtensionScope(url) }
    if download {
      decisionHandler(webView.window == nil ? .cancel : .download)
    } else {
      decisionHandler(.allow)
    }
  }
  func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
    capture.reset()
    revision &+= 1
    committed = false
    addon?.dismiss()
    failure = nil
    changed()
  }
  func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
    committed = true
    capture.commit(webView.url)
    changed()
  }
  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    requested = web.url
    if let url = web.url { didVisit?(url, title) }
    changed()
  }
  private func failed(_ error: Error) {
    let info = error as NSError
    guard !(info.domain == NSURLErrorDomain && info.code == NSURLErrorCancelled),
      !(["WebKitErrorDomain", WKError.errorDomain].contains(info.domain) && info.code == 102)
    else { return }
    requested = (info.userInfo[NSURLErrorFailingURLErrorKey] as? URL) ?? requested
    capture.reset()
    failure = info.localizedDescription
    changed()
  }
  func webView(
    _ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
    withError error: Error
  ) {
    failed(error)
  }
  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    failed(error)
  }
  func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
    capture.reset()
    revision &+= 1
    stopExtension()
    failure = "The page stopped responding. Reload to try again."
    changed()
  }
}
