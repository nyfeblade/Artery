import AppKit
import WebKit

/// Canonical origin only. No titles, paths, user info, queries or fragments
/// from the page are allowed in the permission prompt.
struct MediaOrigin: Equatable {
  let label: String

  init?(scheme: String, host: String, port: Int) {
    let scheme = scheme.lowercased()
    let host = host.lowercased()
    let local = ["127.0.0.1", "localhost", "::1", "[::1]"].contains(host)
    guard scheme == "https" || (scheme == "http" && local),
      (0...65535).contains(port), !host.isEmpty, host.utf8.count <= 253,
      host.utf8.allSatisfy({
        (97...122).contains($0) || (48...57).contains($0) || [45, 46, 58, 91, 93].contains($0)
      })
    else { return nil }
    let name = host.contains(":") && !host.hasPrefix("[") ? "[\(host)]" : host
    let standard = scheme == "https" ? 443 : 80
    label = "\(scheme)://\(name)" + (port == 0 || port == standard ? "" : ":\(port)")
  }

  init?(_ url: URL?) {
    guard let url = Bridge.safe(url), let host = url.host(), let scheme = url.scheme,
      url.port != 0
    else { return nil }
    self.init(scheme: scheme, host: host, port: url.port ?? 0)
  }

  init?(_ source: WKSecurityOrigin) {
    self.init(scheme: source.protocol, host: source.host, port: source.port)
  }
}

struct Devices: OptionSet {
  let rawValue: UInt64
  static let camera = Devices(rawValue: 1)
  static let microphone = Devices(rawValue: 2)
  static let both: Devices = [.camera, .microphone]
  init(rawValue: UInt64) { self.rawValue = rawValue }
  init?(_ type: WKMediaCaptureType) {
    switch type {
    case .camera: self = .camera
    case .microphone: self = .microphone
    case .cameraAndMicrophone: self = .both
    @unknown default: return nil
    }
  }
}

@MainActor
final class MediaAccess {
  struct Use: Encodable, Equatable {
    let id: UInt64
    let origin: String
    let devices: UInt64
    let muted: UInt64
  }
  private struct Display: Encodable {
    var ticket: UInt64 = 0
    var origin = ""
    var devices: UInt64 = 0
    var ready = false
    var rows: [Use]
  }
  private final class Request {
    weak var page: WebPage?
    let tab, document, selection, ticket: UInt64
    let origin: MediaOrigin
    let devices: Devices
    var ready = false
    var presented = false
    let reply: (WKPermissionDecision) -> Void
    @MainActor init(
      page: WebPage, browser: Browser, ticket: UInt64, origin: MediaOrigin,
      devices: Devices, reply: @escaping (WKPermissionDecision) -> Void
    ) {
      self.page = page
      tab = browser.session.active
      document = page.revision
      selection = browser.selectionRevision
      self.ticket = ticket
      self.origin = origin
      self.devices = devices
      self.reply = reply
    }
  }

  weak var browser: Browser?
  private var pending: Request?
  private var serial: UInt64 = 0
  private var changed = false
  private(set) var uses: [UInt64: Use] = [:]
  var ticket: UInt64? { pending?.ticket }
  var ready: Bool { pending?.ready == true }

  private func eligible(_ request: Request) -> Bool {
    guard let b = browser, let page = request.page, let window = b.window,
      b.page === page, b.session.active == request.tab, b.selectionRevision == request.selection,
      page.revision == request.document, page.failure == nil,
      page.web.window === window, page.view.superview === b.surface,
      !b.surface.isHidden, !window.isMiniaturized, window.attachedSheet == nil,
      NSApp.modalWindow == nil, !b.focusPending,
      page.capture.origin == request.origin, MediaOrigin(page.url) == request.origin,
      !page.capture.blocked, page.addon == nil
    else { return false }
    #if TESTING
      return testForeground && NSApp.keyWindow === window
    #else
      return NSApp.isActive && NSApp.keyWindow === window && window.isVisible
    #endif
  }
  #if TESTING
    var testForeground = true
  #endif

  func ask(
    page: WebPage, origin: MediaOrigin?, frameOrigin: MediaOrigin?, mainFrame: Bool,
    devices: Devices, reply: @escaping (WKPermissionDecision) -> Void
  ) {
    guard let b = browser, let origin, origin == frameOrigin, mainFrame,
      pending == nil, !devices.isEmpty, devices.isSubset(of: .both),
      !b.paletteVisible, b.pendingPalette == nil, b.findBar.isHidden,
      // A decision is unsafe if a long origin could be clipped in the card.
      (origin.label as NSString).size(withAttributes: [
        .font: NSFont.systemFont(ofSize: 14, weight: .semibold)
      ]).width <= 358,
      let responder = b.window?.firstResponder as? NSView,
      responder === page.view || responder.isDescendant(of: page.view)
    else {
      reply(.deny)
      return
    }
    serial &+= 1
    let request = Request(
      page: page, browser: b, ticket: serial, origin: origin,
      devices: devices, reply: reply)
    guard eligible(request) else {
      reply(.deny)
      return
    }
    pending = request
    invalidate()
    b.requestPalette(Self.permissionScope)
    DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self, weak request] in
      guard let self, let request, self.pending === request else { return }
      self.cancel()
    }
  }

  static let permissionScope: UInt64 = 11
  static let reviewScope: UInt64 = 10

  private func invalidate() {
    changed = true
    browser?.dirty = true
  }

  func cancel(page: WebPage? = nil) {
    guard let request = pending, page == nil || request.page === page else { return }
    pending = nil
    invalidate()
    request.reply(.deny)
  }

  func decide(_ ticket: UInt64, allow: Bool) {
    guard let request = pending, ticket == request.ticket else { return }
    guard request.presented, eligible(request), let page = request.page, let b = browser,
      b.paletteVisible, b.window?.firstResponder === b.editorView,
      b.findBar.isHidden
    else {
      cancel()
      return
    }
    guard !allow || request.ready else { return }
    pending = nil
    invalidate()
    if allow {
      page.capture.granted.formUnion(request.devices)
    } else {
      page.capture.blocked = true
    }
    request.reply(allow ? .grant : .deny)
  }

  func validate() {
    if let pending, !eligible(pending) { cancel() }
  }

  // Project after the platform queue returns the borrowed Blood desktop.
  func project(_ slot: UInt64) {
    guard changed else { return }
    changed = false
    var state = Display(rows: uses.values.sorted { $0.id < $1.id })
    if let request = pending {
      state.ticket = request.ticket
      state.origin = request.origin.label
      state.devices = request.devices.rawValue
      state.ready = request.ready
    }
    guard let data = try? JSONEncoder().encode(state),
      data.withUnsafeBytes({
        artery_media(slot, $0.bindMemory(to: UInt8.self).baseAddress, $0.count)
      })
    else {
      cancel()
      stopAll()
      return
    }
  }

  func didRender() {
    guard let request = pending, !request.presented, browser?.paletteVisible == true else { return }
    request.presented = true
    // An in-flight click or Return must not grant a newly appeared prompt.
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self, weak request] in
      guard let self, let request, self.pending === request else { return }
      request.ready = true
      self.invalidate()
    }
  }

  func update(_ id: UInt64, _ use: Use?) {
    if uses[id] != use {
      uses[id] = use
      invalidate()
    }
  }

  func stop(_ id: UInt64) {
    guard uses[id] != nil, let page = browser?.pages[id] as? WebPage else { return }
    page.capture.stop()
  }

  func stopAll() {
    for id in Array(uses.keys) { stop(id) }
  }

  func shutdown() {
    browser = nil
    cancel()
    uses.removeAll()
  }
}
