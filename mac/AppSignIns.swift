import AppKit
// The SDK request is an Objective-C object. All reads and replies are
// serialized on the main queue, including cancellation from the caller.
@preconcurrency import AuthenticationServices
import WebKit

/// Only AuthenticationServices can supply a production request. Keep the
/// URL and the system's matcher together until a single terminal decision.
@MainActor
final class AppSignIn {
  enum Outcome {
    case callback(URL)
    case closed, failed, withdrawn
  }
  let id: UUID
  let url: URL
  let ephemeral: Bool
  let callback: ASWebAuthenticationSession.Callback?
  private let reply: (Outcome) -> Void
  private(set) var outcome: Outcome?
  private var delivered = false
  private(set) var started = false

  init(
    id: UUID, url: URL, ephemeral: Bool, callback: ASWebAuthenticationSession.Callback?,
    reply: @escaping (Outcome) -> Void
  ) {
    self.id = id
    self.url = url
    self.ephemeral = ephemeral
    self.callback = callback
    self.reply = reply
  }

  // The address must fit intact at the smallest window size. Never put a
  // page-controlled title or an elided host next to a sign-in form.
  static func origin(_ url: URL?) -> String? {
    guard let url, let origin = WebOrigin(url)?.label, url.absoluteString.utf8.count <= 65536 else {
      return nil
    }
    #if TESTING
      let local = url.scheme == "http" && url.host() == "127.0.0.1"
    #else
      let local = false
    #endif
    guard url.scheme?.lowercased() == "https" || local,
      (origin as NSString).size(withAttributes: [
        .font: NSFont.systemFont(ofSize: 13, weight: .semibold)
      ]).width <= 460
    else { return nil }
    return origin
  }

  var valid: Bool {
    Self.origin(url) != nil && callback?.matchesURL(url) != true
  }

  private static func eligibleCallback(_ url: URL) -> Bool {
    guard let scheme = url.scheme?.lowercased(), !scheme.isEmpty,
      url.user == nil, url.password == nil, !url.absoluteString.contains("\\"),
      url.absoluteString.utf8.count <= 65536
    else { return false }
    if scheme == "https" { return Bridge.safe(url) != nil }
    return !["http", "file", "data", "about", "javascript", "blob", "ftp", "ws", "wss"].contains(
      scheme)
  }

  func decision(for target: URL, main: Bool, fromMain: Bool, newWindow: Bool, download: Bool)
    -> UInt64
  {
    let matches = callback?.matchesURL(target) == true
    var nav = artery_SignInNavigation(
      current: outcome == nil, main: main, from_main: fromMain, new_window: newWindow,
      download: download, matches: matches,
      safe_callback: matches && Self.eligibleCallback(target),
      web: Self.origin(target) != nil, initial_sent: started,
      blank: target.absoluteString == "about:blank" || target.absoluteString == "about:srcdoc")
    let result = artery_sign_in_policy(&nav)
    if result == 1 && main && !started {
      guard target == url else {
        finish(.failed)
        return 0
      }
      started = true
    }
    if result == 2 { finish(.callback(target)) }
    return result
  }

  func finish(_ result: Outcome) {
    guard outcome == nil else { return }
    outcome = result
  }

  func deliver() {
    guard !delivered, let outcome else { return }
    delivered = true
    if case .withdrawn = outcome { return }
    reply(outcome)
  }
}

/// AppKit and WebKit may call back while Blood owns its window. Queue
/// lifecycle changes here and create or destroy desktops between polls.
@MainActor
final class AppSignIns: NSObject, ASWebAuthenticationSessionWebBrowserSessionHandling {
  private(set) var request: AppSignIn?
  private(set) var active: SignInWindow?
  private var launchSlot: UInt64?
  private var deadline: TimeInterval = 0
  private var ended = false
  var hasWork: Bool { request != nil || launchSlot != nil }
  var immediate: Bool {
    request != nil && (active == nil || request?.outcome != nil || active?.dirty == true)
  }

  #if TESTING
    let sharedStore = WKWebsiteDataStore.nonPersistent()
  #else
    private lazy var sharedStore = WKWebsiteDataStore.default()
  #endif

  func waitForLaunch(_ slot: UInt64) {
    launchSlot = slot
    deadline = ProcessInfo.processInfo.systemUptime + 15
    if let ptr = UnsafeRawPointer(bitPattern: UInt(artery_nswindow(slot))) {
      Unmanaged<NSWindow>.fromOpaque(ptr).takeUnretainedValue().orderOut(nil)
    }
  }

  nonisolated func begin(_ incoming: ASWebAuthenticationSessionRequest!) {
    guard let incoming else { return }
    DispatchQueue.main.async {
      let item = AppSignIn(
        id: incoming.uuid, url: incoming.url,
        ephemeral: incoming.shouldUseEphemeralSession, callback: incoming.callback
      ) { outcome in
        switch outcome {
        case .callback(let url): incoming.complete(withCallbackURL: url)
        case .closed: incoming.cancelWithError(ASWebAuthenticationSessionError(.canceledLogin))
        case .failed: incoming.cancelWithError(URLError(.cannotLoadFromNetwork))
        case .withdrawn: break
        }
      }
      // Additional headers are an optional capability. Don't forward
      // caller-supplied headers to an identity provider or its redirects.
      if incoming.additionalHeaderFields?.isEmpty == false { item.finish(.failed) }
      self.enqueue(item)
    }
  }
  nonisolated func cancel(_ incoming: ASWebAuthenticationSessionRequest!) {
    guard let incoming else { return }
    DispatchQueue.main.async { self.withdraw(incoming.uuid) }
  }

  func enqueue(_ item: AppSignIn) {
    guard !ended, request == nil else {
      item.finish(.closed)
      item.deliver()
      return
    }
    request = item
    if !item.valid { item.finish(.failed) }
    ArteryApplication.wakeQueue()
  }

  func withdraw(_ id: UUID) {
    guard request?.id == id else { return }
    request?.finish(.withdrawn)
    ArteryApplication.wakeQueue()
  }

  func pump(wait: UInt64) {
    guard let item = request else {
      guard let slot = launchSlot else { return }
      if ProcessInfo.processInfo.systemUptime >= deadline
        || !(NSApp as! ArteryApplication).pollSignIn(slot, wait: wait)
      {
        artery_end(slot)
        launchSlot = nil
      }
      return
    }
    if item.outcome == nil && active == nil {
      let store = item.ephemeral ? WKWebsiteDataStore.nonPersistent() : sharedStore
      let slot = launchSlot ?? artery_desktop(item.ephemeral)
      launchSlot = nil
      active = SignInWindow(slot: slot, request: item, store: store)
      if active == nil { item.finish(.failed) }
    }
    if item.outcome == nil { active?.pump(wait: wait) }
    if item.outcome != nil { retire(item) }
  }

  private func retire(_ item: AppSignIn) {
    active?.shutdown()
    active = nil
    if let slot = launchSlot {
      artery_end(slot)
      launchSlot = nil
    }
    request = nil
    item.deliver()
  }

  func shutdown() {
    ended = true
    if let item = request {
      item.finish(.closed)
      retire(item)
    }
    if let slot = launchSlot {
      artery_end(slot)
      launchSlot = nil
    }
  }
}
