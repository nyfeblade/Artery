import AppKit
import WebKit

/// No Session, library, tab model, extensions or address editor. Only the
/// explicitly selected website data store can be shared with a browser.
@MainActor
final class SignInWindow: NSWindowController, WKNavigationDelegate, WKUIDelegate {
  private struct Action: Decodable { let name: String }
  let slot: UInt64
  let request: AppSignIn
  let root: NSView
  let editorView: NSView
  let web: WKWebView
  private(set) var origin = ""
  private(set) var dirty = true
  private var closed = false
  private var waitingForCommit = true
  private var current: WKNavigation?
  private var observed: [NSKeyValueObservation] = []
  private var lastDark: Bool?
  private var lastContrast: Bool?

  init?(slot: UInt64, request: AppSignIn, store: WKWebsiteDataStore) {
    guard slot != 0, let address = UnsafeRawPointer(bitPattern: UInt(artery_nswindow(slot))) else {
      if slot != 0 { artery_end(slot) }
      return nil
    }
    let window = Unmanaged<NSWindow>.fromOpaque(address).takeUnretainedValue()
    self.slot = slot
    self.request = request
    root = window.contentView!
    editorView = root.subviews.last!
    let configuration = WKWebViewConfiguration()
    configuration.websiteDataStore = store
    configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
    configuration.preferences.isElementFullscreenEnabled = false
    web = WKWebView(frame: .zero, configuration: configuration)
    super.init(window: window)
    #if TESTING
      window.ignoresMouseEvents = true
    #endif
    window.windowController = self
    window.title = request.ephemeral ? "Private sign-in" : "Sign in"
    window.isRestorable = false
    window.setContentSize(NSSize(width: 760, height: 680))
    window.center()
    web.navigationDelegate = self
    web.uiDelegate = self
    web.autoresizingMask = [.width, .height]
    web.isHidden = true
    root.addSubview(web)
    layout()
    observed = [
      web.observe(\.canGoBack) { [weak self] _, _ in MainActor.assumeIsolated { self?.invalidate() }
      },
      web.observe(\.isLoading) { [weak self] _, _ in MainActor.assumeIsolated { self?.invalidate() }
      },
    ]
    window.makeKeyAndOrderFront(nil)
    current = web.load(URLRequest(url: request.url))
    if current == nil { request.finish(.failed) }
  }
  required init?(coder: NSCoder) { fatalError() }

  private func layout() {
    let top = CGFloat(artery_sign_in_top())
    let frame = NSRect(
      x: 0, y: root.isFlipped ? top : 0, width: root.bounds.width,
      height: max(0, root.bounds.height - top))
    if web.frame != frame { web.frame = frame }
  }

  private func invalidate() {
    guard !closed, !dirty else { return }
    dirty = true
    ArteryApplication.wakeQueue()
  }

  func pump(wait: UInt64) {
    guard !closed else { return }
    let host = NSApp as! ArteryApplication
    guard host.pollSignIn(slot, wait: dirty ? 0 : wait) else {
      request.finish(.closed)
      return
    }
    guard request.outcome == nil else { return }
    layout()
    let style = AppearancePreferences.shared
    if dirty || lastDark != style.dark || lastContrast != style.contrast {
      dirty = false
      lastDark = style.dark
      lastContrast = style.contrast
      var flags = artery_SignInState(
        ephemeral: request.ephemeral, busy: web.isLoading,
        back: web.canGoBack, dark: style.dark, contrast: style.contrast)
      Array(origin.utf8).withUnsafeBufferPointer {
        artery_sign_in(slot, &flags, $0.baseAddress, $0.count)
      }
    }
    artery_render(slot)
    guard blood_last_trap_code() == 0 else {
      request.finish(.failed)
      return
    }
    // Show a new document only after the new site identity has been drawn.
    if web.isHidden && !waitingForCommit {
      web.isHidden = false
      window?.makeFirstResponder(web)
    }
    let json = Bridge.string { artery_actions(slot, $0, $1) }
    if !json.isEmpty, let actions = try? JSONDecoder().decode([Action].self, from: Data(json.utf8))
    {
      for action in actions {
        if action.name == "cancelSignIn" { closeTab() } else if action.name == "back" { back() }
      }
    }
  }

  @objc func closeTab() { request.finish(.closed) }
  override func cancelOperation(_ sender: Any?) { closeTab() }
  @objc func back() {
    if request.outcome == nil && web.canGoBack { web.goBack() }
  }

  func shutdown() {
    guard !closed else { return }
    closed = true
    observed.removeAll()
    web.navigationDelegate = nil
    web.uiDelegate = nil
    web.stopLoading()
    window?.makeFirstResponder(nil)
    web.removeFromSuperview()
    window?.windowController = nil
    artery_end(slot)
  }

  func webView(
    _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    guard webView === web, !closed, let url = action.request.url else {
      decisionHandler(.cancel)
      return
    }
    let result = request.decision(
      for: url, main: action.targetFrame?.isMainFrame == true,
      fromMain: action.sourceFrame.isMainFrame, newWindow: action.targetFrame == nil,
      download: action.shouldPerformDownload)
    decisionHandler(result == 1 ? .allow : .cancel)
    if result == 2 { invalidate() }
  }

  func webView(
    _ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
    decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
  ) {
    let header = (response.response as? HTTPURLResponse)?.value(
      forHTTPHeaderField: "Content-Disposition")
    let attachment =
      header?.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("attachment") == true
    let allow =
      webView === web && !closed && request.outcome == nil && !attachment
      && response.canShowMIMEType
      && (!response.isForMainFrame || AppSignIn.origin(response.response.url) != nil)
    if !allow && response.isForMainFrame {
      request.finish(.failed)
      invalidate()
    }
    decisionHandler(allow ? .allow : .cancel)
  }

  func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
    current = navigation
    waitingForCommit = true
    web.isHidden = true
    origin = ""
    invalidate()
  }

  func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
    guard current === navigation, !closed, request.outcome == nil else { return }
    guard let label = AppSignIn.origin(webView.url) else {
      request.finish(.failed)
      invalidate()
      return
    }
    origin = label
    waitingForCommit = false
    invalidate()
  }

  func webView(
    _ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
    withError error: Error
  ) {
    if current === navigation {
      request.finish(.failed)
      invalidate()
    }
  }
  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    if current === navigation {
      request.finish(.failed)
      invalidate()
    }
  }
  func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
    request.finish(.failed)
    invalidate()
  }
  func webViewDidClose(_ webView: WKWebView) { closeTab() }
  func webView(
    _ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
    initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
    decisionHandler: @escaping @MainActor @Sendable (WKPermissionDecision) -> Void
  ) {
    decisionHandler(.deny)
  }
  func webView(
    _ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
    initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void
  ) {
    completionHandler(nil)
  }
}
