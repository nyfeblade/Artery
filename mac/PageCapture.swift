import AppKit
import WebKit

/// Lives with one WebKit view. The per-document decision can never be
/// recovered from history, session restore, or another view at the same URL.
@MainActor
final class PageCapture {
  weak var owner: MediaAccess?
  private weak var page: WebPage?
  private var tab: UInt64 = 0
  private var observations: [NSKeyValueObservation] = []
  private(set) var origin: MediaOrigin?
  var granted: Devices = []
  var blocked = false
  #if TESTING
    var stopFixture: (() -> Void)?
  #endif

  func attach(_ page: WebPage, tab: UInt64, to owner: MediaAccess) {
    self.page = page
    self.tab = tab
    self.owner = owner
    observations = [\WKWebView.cameraCaptureState, \WKWebView.microphoneCaptureState].map { path in
      page.web.observe(path, options: [.new]) { [weak self] web, _ in
        MainActor.assumeIsolated {
          self?.observe(camera: web.cameraCaptureState, microphone: web.microphoneCaptureState)
        }
      }
    }
  }

  func commit(_ url: URL?) {
    origin = MediaOrigin(url)
  }

  func observe(camera: WKMediaCaptureState, microphone: WKMediaCaptureState) {
    guard let owner, let page else { return }
    var devices: Devices = []
    var muted: Devices = []
    if camera != .none { devices.insert(.camera) }
    if microphone != .none { devices.insert(.microphone) }
    if camera == .muted { muted.insert(.camera) }
    if microphone == .muted { muted.insert(.microphone) }
    guard !devices.isEmpty else {
      owner.update(tab, nil)
      return
    }
    // Keep a live indicator until WebKit actually reports capture has ended.
    let label = origin?.label ?? owner.uses[tab]?.origin ?? "Stopping capture"
    owner.update(
      tab, .init(id: tab, origin: label, devices: devices.rawValue, muted: muted.rawValue))
    guard let origin, origin == MediaOrigin(page.url), devices.isSubset(of: granted) else {
      stop()
      return
    }
  }

  func stop() {
    guard let page else { return }
    blocked = true
    granted = []
    owner?.cancel(page: page)
    #if TESTING
      if let stopFixture {
        stopFixture()
        return
      }
    #endif
    page.web.setCameraCaptureState(.none, completionHandler: nil)
    page.web.setMicrophoneCaptureState(.none, completionHandler: nil)
  }

  func reset() {
    if let page { owner?.cancel(page: page) }
    if !granted.isEmpty || owner?.uses[tab] != nil { stop() }
    origin = nil
    blocked = false
  }

  func detach() {
    reset()
    observations.removeAll()
    owner?.update(tab, nil)
    owner = nil
    page = nil
  }
}

extension WebPage {
  func webView(
    _ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
    initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
    decisionHandler: @escaping @MainActor @Sendable (WKPermissionDecision) -> Void
  ) {
    guard webView === web, frame.webView === web, let owner = capture.owner,
      let devices = Devices(type)
    else {
      decisionHandler(.deny)
      return
    }
    #if TESTING
      // A test may simulate Allow in the real UI. Never forward a grant
      // from a test binary to the Mac's camera or microphone.
      let reply: (WKPermissionDecision) -> Void = { _ in decisionHandler(.deny) }
    #else
      let reply: (WKPermissionDecision) -> Void = decisionHandler
    #endif
    owner.ask(
      page: self, origin: MediaOrigin(origin), frameOrigin: MediaOrigin(frame.securityOrigin),
      mainFrame: frame.isMainFrame, devices: devices, reply: reply)
  }
}
