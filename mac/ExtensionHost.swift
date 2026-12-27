import AppKit
import WebKit

/// One controller on one explicitly authorized web view. Never put one on
/// the regular browser configuration or share its user content controller.
@MainActor protocol TabExtension: AnyObject {
  var name: String { get }
  var access: ExtensionAccess { get }
  func configure(_ config: WKWebViewConfiguration)
  func bind(_ view: WKWebView)
  func permits(_ url: URL?) -> Bool
  func show()
  func dismiss()
  func stop()
}

@available(macOS 15.4, *)
@MainActor
final class SiteExtension: NSObject, TabExtension, WKWebExtensionTab, WKWebExtensionWindow,
  WKWebExtensionControllerDelegate
{
  enum Failure: Error, LocalizedError {
    case unsuitable, invalidManifest, unrelated, inactive, unsupported
    var errorDescription: String? {
      switch self {
      case .unsuitable: return "Choose a ZIP up to 100 MB and a loaded HTTPS page."
      case .invalidManifest: return "WebKit found errors in this extension’s manifest."
      case .unrelated: return "This extension doesn’t request access to the selected site."
      case .inactive: return "The page changed. Choose the extension again."
      case .unsupported: return "This version of WebKit cannot grant the selected site."
      }
    }
  }

  let name: String
  let original: URL
  let controller: WKWebExtensionController
  let context: WKWebExtensionContext
  private let pattern: WKWebExtension.MatchPattern
  private weak var view: WKWebView?
  private weak var owner: Browser?
  private var active = false
  private(set) var popup: NSPopover?
  private var popupDeadline: TimeInterval = 0
  private var popupTimedOut = false
  private var requestNumber: UInt64 = 0
  private var retired = false
  private var temporaryFolder: URL?
  let omitted: [String]
  let unrecognized: [String]

  static func eligible(_ url: URL?) -> Bool {
    guard let url = Bridge.safe(url), let host = url.host(), !host.isEmpty,
      host.utf8.allSatisfy({ byte in
        (97...122).contains(byte) || (65...90).contains(byte) || (48...57).contains(byte)
          || byte == 45 || byte == 46
      }), !host.hasPrefix("."), !host.hasSuffix("."), !host.contains("..")
    else { return false }
    #if TESTING
      if url.scheme == "http" && host == "127.0.0.1" { return true }
    #endif
    return url.scheme == "https"
  }

  static func prepare(archive: URL, for url: URL, owner: Browser) async throws -> SiteExtension {
    guard !owner.isPrivate, eligible(url), archive.isFileURL,
      archive.pathExtension.lowercased() == "zip"
    else { throw Failure.unsuitable }
    // Snapshot the exact package which produced the consent sheet. Use an
    // absolute URL with no base, including when the caller supplied a relative URL.
    let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(
      at: dir, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
    do {
      let file = URL(fileURLWithPath: dir.appending(path: "extension.zip").path)
      try await snapshot(archive, to: file)
      let ext = try await WKWebExtension(resourceBaseURL: file)
      guard ext.errors.isEmpty, ext.manifestVersion == 2 || ext.manifestVersion == 3 else {
        throw Failure.invalidManifest
      }
      guard ext.allRequestedMatchPatterns.contains(where: { $0.matches(url) }) else {
        throw Failure.unrelated
      }
      let host = try SiteExtension(ext, for: url, owner: owner)
      host.temporaryFolder = dir
      return host
    } catch {
      try? FileManager.default.removeItem(at: dir)
      throw error
    }
  }

  // Keep an external or cloud-backed file read off the UI thread. Bound the
  // compressed input and check the copy before giving it to WebKit.
  nonisolated private static func snapshot(_ archive: URL, to file: URL) async throws {
    let fd = open(archive.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
    guard fd >= 0 else { throw Failure.unsuitable }
    let input = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    defer { try? input.close() }
    var attrs = stat()
    guard fstat(fd, &attrs) == 0, attrs.st_mode & S_IFMT == S_IFREG,
      attrs.st_size > 0, attrs.st_size <= 100_000_000,
      FileManager.default.createFile(
        atPath: file.path, contents: nil, attributes: [.posixPermissions: 0o600])
    else { throw Failure.unsuitable }
    let output = try FileHandle(forWritingTo: file)
    defer { try? output.close() }
    var remaining = Int(attrs.st_size)
    while let data = try input.read(upToCount: 1_048_576), !data.isEmpty {
      guard data.count <= remaining else { throw Failure.unsuitable }
      try output.write(contentsOf: data)
      remaining -= data.count
    }
    guard remaining == 0 else { throw Failure.unsuitable }
  }

  private init(_ ext: WKWebExtension, for url: URL, owner: Browser) throws {
    original = url
    self.owner = owner
    // Extension-provided text is untrusted. Do not let it add fake lines or
    // bidirectional overrides to the native site approval.
    let label = (ext.displayName ?? "").unicodeScalars.filter {
      !CharacterSet.controlCharacters.contains($0) && !CharacterSet.newlines.contains($0)
    }
    name = String(label.prefix(55)).nonempty ?? "Unnamed extension"
    let config = WKWebExtensionController.Configuration.nonPersistent()
    config.defaultWebsiteDataStore = .nonPersistent()
    #if TESTING
      ProviderProbe.isolate(config)
    #endif
    controller = WKWebExtensionController(configuration: config)
    context = WKWebExtensionContext(for: ext)
    pattern = try WKWebExtension.MatchPattern(scheme: url.scheme!, host: url.host()!, path: "/*")
    let permissions = (ext.manifest["permissions"] as? [String]) ?? []
    omitted = permissions.filter { !$0.contains("://") && $0 != "storage" && $0 != "<all_urls>" }
      .sorted()
    let recognized = Set(ext.requestedPermissions.map(\.rawValue))
    unrecognized = permissions.filter {
      !$0.contains("://") && $0 != "<all_urls>" && !recognized.contains($0)
    }.sorted()
    super.init()
    controller.delegate = self
    NotificationCenter.default.addObserver(
      self, selector: #selector(errorsUpdated),
      name: WKWebExtensionContext.errorsDidUpdateNotification,
      object: context)
  }

  var access: ExtensionAccess {
    let errors = context.errors
    let backgroundFailed = errors.contains {
      ($0 as? WKWebExtensionContext.Error)?.code == .backgroundContentFailedToLoad
    }
    let status =
      popupTimedOut
      ? "timeout"
      : backgroundFailed
        ? "background"
        : !errors.isEmpty ? "reported" : "clear"
    return ExtensionAccess(
      label: name,
      origin: origin.count > 60
        ? String(origin.prefix(12)) + "…" + String(origin.suffix(44)) : origin,
      storage: context.hasPermission(.storage),
      withheld: omitted.count, unrecognized: unrecognized.count, status: status)
  }

  var origin: String {
    let host = original.host() ?? ""
    return "\(original.scheme ?? "")://\(host)" + (original.port.map { ":\($0)" } ?? "")
  }

  @objc private func errorsUpdated(_ notification: Notification) {
    if active, view != nil, owner?.page?.view === view { owner?.dirty = true }
  }

  // The package can be inspected without any grants. Only the reviewed
  // launch path calls start, after checking the window and document again.
  func start() throws {
    guard !active, !retired, owner?.isPrivate == false else { throw Failure.inactive }
    context.setPermissionStatus(.grantedExplicitly, for: pattern)
    if context.webExtension.requestedPermissions.contains(.storage) {
      context.setPermissionStatus(.grantedExplicitly, for: WKWebExtension.Permission.storage)
    }
    #if TESTING
      ProviderProbe.grantTestPermissions(context)
    #endif
    do {
      guard context.hasAccess(to: original), !context.hasAccessToAllURLs,
        !context.hasAccessToPrivateData
      else { throw Failure.unsupported }
      try controller.load(context)
      active = true
    } catch {
      stop()
      throw error
    }
  }

  func permits(_ url: URL?) -> Bool {
    guard active, let url = Bridge.safe(url), url.scheme == original.scheme,
      url.host()?.lowercased() == original.host()?.lowercased(),
      url.port ?? 443 == original.port ?? 443
    else { return false }
    return pattern.matches(url)
  }

  func configure(_ config: WKWebViewConfiguration) {
    config.webExtensionController = controller
  }
  func bind(_ view: WKWebView) {
    self.view = view
    controller.didOpenWindow(self)
    controller.didOpenTab(self)
    controller.didActivateTab(self)
    controller.didFocusWindow(self)
  }
  func dismiss() {
    requestNumber &+= 1
    popupDeadline = 0
    popup?.close()
    popup = nil
  }
  func stop() {
    guard !retired else { return }
    retired = true
    NotificationCenter.default.removeObserver(self)
    dismiss()
    if active {
      active = false
      if view != nil {
        controller.didCloseTab(self, windowIsClosing: true)
        controller.didCloseWindow(self)
      }
      try? controller.unload(context)
      view = nil
    }
    context.grantedPermissions = [:]
    context.grantedPermissionMatchPatterns = [:]
    if let folder = temporaryFolder {
      try? FileManager.default.removeItem(at: folder)
      temporaryFolder = nil
    }
  }

  func show() {
    guard active, let view, owner?.page?.view === view, permits(view.url), !view.isLoading else {
      return
    }
    if popup?.isShown == true {
      dismiss()
      return
    }
    guard let action = context.action(for: self), action.isEnabled else {
      owner?.notify("This extension has no toolbar action.")
      return
    }
    guard popupDeadline == 0 else { return }
    if popupTimedOut {
      popupTimedOut = false
      owner?.dirty = true
    }
    if action.presentsPopup {
      requestNumber &+= 1
      let request = requestNumber
      popupDeadline = ProcessInfo.processInfo.systemUptime + 3
      DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
        guard let self, request == self.requestNumber, self.popupDeadline != 0 else { return }
        self.reportTimeout()
      }
    }
    context.performAction(for: self)
  }

  private func reportTimeout() {
    dismiss()
    guard active, let view, owner?.page?.view === view, permits(view.url) else { return }
    popupTimedOut = true
    owner?.notify("Extension didn’t open. Review Extension Access in ⌘K.")
  }
  func webExtensionController(
    _ controller: WKWebExtensionController, openWindowsFor context: WKWebExtensionContext
  ) -> [any WKWebExtensionWindow] {
    active && view != nil ? [self] : []
  }
  func webExtensionController(
    _ controller: WKWebExtensionController, focusedWindowFor context: WKWebExtensionContext
  ) -> (any WKWebExtensionWindow)? {
    guard active, let view, owner?.page?.view === view else { return nil }
    return self
  }
  func tabs(for context: WKWebExtensionContext) -> [any WKWebExtensionTab] {
    active && view != nil ? [self] : []
  }
  func activeTab(for context: WKWebExtensionContext) -> (any WKWebExtensionTab)? {
    active && view != nil ? self : nil
  }
  func window(for context: WKWebExtensionContext) -> (any WKWebExtensionWindow)? { self }
  func webView(for context: WKWebExtensionContext) -> WKWebView? { view }
  func indexInWindow(for context: WKWebExtensionContext) -> Int { 0 }
  func url(for context: WKWebExtensionContext) -> URL? { permits(view?.url) ? view?.url : nil }
  func isSelected(for context: WKWebExtensionContext) -> Bool {
    active && owner?.page?.view === view
  }

  func webExtensionController(
    _ controller: WKWebExtensionController, presentActionPopup action: WKWebExtension.Action,
    for context: WKWebExtensionContext
  ) async throws {
    guard popupDeadline > ProcessInfo.processInfo.systemUptime, self.context === context, active,
      let view, owner?.page?.view === view,
      !view.isLoading, permits(view.url), let anchor = owner?.root,
      let popover = action.popupPopover
    else { throw Failure.inactive }
    popupDeadline = 0
    popup = popover
    popover.behavior = .transient
    let layout = AppearancePreferences.shared.layout
    let rightMargin: CGFloat =
      layout == .sidebar
      ? (owner?.media.uses.isEmpty == false ? 69 : 38) : (layout == .top ? 164 : 197)
    let x = anchor.bounds.width - rightMargin
    let y: CGFloat = layout == .sidebar ? 8 : 14
    popover.show(
      relativeTo: NSRect(
        x: x, y: anchor.isFlipped ? y : anchor.bounds.height - y - 28, width: 30, height: 28),
      of: anchor, preferredEdge: .minY)
    if !popover.isShown { reportTimeout() }
  }
}
