import AppKit
import WebKit

/// Blood owns the window, event queue, state and chrome. A WKWebView is a
/// sibling of the Metal view, so native selection, focus and IME work in pages.
@MainActor
final class Browser: NSWindowController {
  private struct Request: Decodable {
    let name: String
    let id: UInt64
    let value: String
  }

  let slot: UInt64
  let root: NSView
  let surface = PageSurface()
  let editorView: NSView
  lazy var findBar = FindBar(owner: self)
  let transfers = Transfers()
  let media = MediaAccess()
  let pinIcons = PinIcons()
  let siteData = SiteData()
  let store: WKWebsiteDataStore
  let session: Session
  var revealFolder: (URL) -> Bool = { NSWorkspace.shared.open($0) }
  let library: BrowserLibrary
  var readingBookmarks = false
  #if TESTING
    var bookmarkChooser: ((Bool) -> URL?)?
    var exportingBookmarks = false
  #endif
  var pages: [UInt64: Page] = [:]
  var page: Page? { pages[session.active] }
  private weak var displayedAddon: TabExtension?
  let isPrivate: Bool
  #if TESTING
    var onChromeTick: ((UInt64) -> Void)?
    var onPumpFinished: (() -> Void)?
    var onPhase: ((String) -> Void)?
  #endif
  weak var originalResponder: NSResponder?
  var paletteTab: UInt64 = 0
  var pendingPalette: UInt64?
  var paletteVisible = false {
    didSet {
      if !paletteVisible {
        transfers.visible = false
        siteData.dismiss()
        library.discardReview()
      }
    }
  }
  var renderedLayout: AppearancePreferences.Layout?
  var renderedDark: Bool?
  var renderedContrast: Bool?
  var dirty = true {
    didSet { if dirty && !oldValue { ArteryApplication.wakeQueue() } }
  }
  private(set) var selectionRevision: UInt64 = 0
  var focusPending = false
  var queuedKeys = 0
  private var host: ArteryApplication { NSApp as! ArteryApplication }

  func requestEditor() {
    host.requestedEditor = self
    ArteryApplication.wakeQueue()
  }

  enum NoticeKind: UInt64 { case info, done, download, warning }
  private(set) var notice = ""
  private var noticeKind = NoticeKind.info
  private var expiration: DispatchWorkItem?
  private var dismissedWarning: String?

  private var copyFeedback: DispatchWorkItem?

  func showCopyFeedback() {
    copyFeedback?.cancel()
    let clear = DispatchWorkItem { [weak self] in
      self?.copyFeedback = nil
      self?.dirty = true
    }
    copyFeedback = clear
    dirty = true
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.25, execute: clear)
  }

  private var ended = false
  var searchProvider: UInt64 {
    UInt64(max(0, UserDefaults.standard.integer(forKey: "SearchProvider")))
  }

  init(ephemeral: Bool, file: URL? = nil, initial: Data? = nil, preparedSlot: UInt64? = nil) {
    isPrivate = ephemeral
    session = Session(file: ephemeral ? nil : file, initial: initial)
    library = BrowserLibrary(session: session, beside: session.files == nil ? nil : file)
    slot = preparedSlot ?? artery_desktop(ephemeral)
    guard slot != 0, let address = UnsafeRawPointer(bitPattern: UInt(artery_nswindow(slot))) else {
      fatalError("Blood could not open a Metal window")
    }
    let w = Unmanaged<NSWindow>.fromOpaque(address).takeUnretainedValue()
    #if TESTING
      w.ignoresMouseEvents = true
    #endif
    root = w.contentView!
    editorView = root.subviews.last!
    #if TESTING
      // Use a disposable sandboxed app identity with a regular store for
      // WebExtension testing. Never grant an extension private data access.
      let fixture = Bundle.main.bundleIdentifier == "dev.artery.browser.extensiontests"
      let probe = Bundle.main.bundleIdentifier == "dev.artery.browser.providercheck"
      let sites = Bundle.main.bundleIdentifier == "dev.artery.browser.sitetests"
      if Bundle.main.bundleIdentifier == "dev.artery.browser.signintests" && !ephemeral {
        store = Application.shared.signIns.sharedStore
      } else if (probe || sites) && !ephemeral {
        store = WKWebsiteDataStore(forIdentifier: UUID())
      } else {
        store = fixture && !ephemeral ? .default() : .nonPersistent()
      }
    #else
      store = ephemeral ? .nonPersistent() : .default()
    #endif
    super.init(window: w)
    w.windowController = self
    let style = AppearancePreferences.shared
    style.register(self)
    surface.appearance = NSApp.effectiveAppearance
    surface.wantsLayer = true
    applyAppearance(style)
    surface.autoresizingMask = [.width, .height]
    surface.layer?.masksToBounds = true
    root.addSubview(surface)
    findBar.autoresizingMask =
      root.isFlipped ? [.minXMargin, .maxYMargin] : [.minXMargin, .minYMargin]
    root.addSubview(findBar)
    media.browser = self
    NotificationCenter.default.addObserver(
      self, selector: #selector(cancelMediaRequest),
      name: NSWindow.didResignKeyNotification, object: w)
    transfers.browser = self
    siteData.browser = self
    session.onFailure = { [weak self] in self?.notify($0) }
    session.onRecovery = { [weak self] in self?.notify("Tabs saved", .done) }
    library.onFailure = session.onFailure
    if library.damaged { notify("Couldn’t read the library. The original file has been kept.") }
    if let notice = session.startupNotice { notify(notice) }
    if session.resume == .none { showSelected() } else { showPage() }
    sendState()
  }

  required init?(coder: NSCoder) { fatalError() }

  func notify(_ text: String, _ kind: NoticeKind = .warning) {
    guard !ended else { return }
    if !notice.isEmpty && noticeKind == .warning && kind != .warning { return }
    expiration?.cancel()
    notice = text
    noticeKind = kind
    dirty = true
    let clear = DispatchWorkItem { [weak self] in
      self?.notice = ""
      self?.expiration = nil
      self?.dirty = true
    }
    expiration = clear
    DispatchQueue.main.asyncAfter(deadline: .now() + (kind == .warning ? 6 : 2.2), execute: clear)
  }

  func dismissNotice() {
    expiration?.cancel()
    expiration = nil
    dismissedWarning = page?.failure ?? session.warning
    notice = ""
    dirty = true
  }

  @objc private func cancelMediaRequest() { media.cancel() }

  func shutdown() {
    guard !ended else { return }
    ended = true
    copyFeedback?.cancel()
    expiration?.cancel()
    NotificationCenter.default.removeObserver(
      self, name: NSWindow.didResignKeyNotification, object: window)
    media.shutdown()
    host.forget(self)
    siteData.dismiss()
    siteData.browser = nil
    transfers.shutdown()
    AppearancePreferences.shared.unregister(self)
    library.discardReview()
    library.flush()
    session.finish()
    window?.makeFirstResponder(nil)
    for p in pages.values {
      p.update = nil
      (p as? WebPage)?.capture.detach()
      (p as? WebPage)?.stopExtension()
      p.stop()
      p.view.removeFromSuperview()
    }
    pages.removeAll()
    surface.removeFromSuperview()
    window?.windowController = nil
    artery_end(slot)
  }

  func sendState() {
    guard !ended else { return }
    dirty = false
    let p = page
    let url = p?.url
    let style = AppearancePreferences.shared
    let warning = p?.failure ?? session.warning
    if warning != dismissedWarning { dismissedWarning = nil }
    let persistent = dismissedWarning == nil ? warning : nil
    let message = persistent ?? notice
    let kind = persistent == nil ? noticeKind : .warning
    if renderedLayout != style.layout {
      displayedAddon?.dismiss()
      renderedLayout = style.layout
    }
    applyAppearance(style)
    let companion = surface.paired ? pages[companionID] : nil
    let adaptive = (style.layout == .sidebar || companion != nil) && !style.contrast
    var pane = artery_PaneState(
      tint: adaptive ? companion?.toolbarTint ?? 0 : 0,
      https: companion?.url?.scheme?.lowercased() == "https")
    var flags = artery_PageState(
      page: p != nil, busy: p?.busy == true, back: p?.canGoBack == true,
      forward: p?.canGoForward == true, editor: window?.firstResponder === editorView,
      downloading: transfers.downloading,
      addon_available: canAddExtension, addon_active: (p as? WebPage)?.addon != nil,
      copied: copyFeedback != nil, notice_kind: kind.rawValue,
      appearance: UInt64(style.mode.rawValue), layout: UInt64(style.layout.rawValue),
      dark: style.dark, contrast: style.contrast, recovery: session.resume.rawValue,
      tint: adaptive ? p?.toolbarTint ?? 0 : 0)
    let origin = session.resume == .none ? url : URL(string: session.current.url)
    func siteName(_ url: URL?) -> String {
      (url?.host() ?? "") + (url?.port.map { ":\($0)" } ?? "")
    }
    let site = siteName(origin)
    let other = siteName(companion?.url)
    let address = url?.absoluteString ?? session.current.url
    Array(address.utf8).withUnsafeBufferPointer { link in
      Array(site.utf8).withUnsafeBufferPointer { domain in
        Array(message.utf8).withUnsafeBufferPointer { status in
          Array(other.utf8).withUnsafeBufferPointer { name in
            artery_sync(
              slot, session.handle, &flags, link.baseAddress, link.count, domain.baseAddress,
              domain.count, status.baseAddress, status.count, &pane, name.baseAddress, name.count)
          }
        }
      }
    }
    pinIcons.project(self)
    if flags.addon_active { sendAccess() }
    transfers.project(slot)
    siteData.project(slot)
    window?.title = session.current.caption + (isPrivate ? " — Private" : "") + " — Artery"
  }

  func pump(wait: UInt64) -> Bool {
    guard !ended else { return false }
    #if TESTING
      onPhase?("start")
      let projected = dirty ? session.active : nil
    #endif
    if dirty { sendState() }
    if paletteVisible && paletteTab != session.active {
      originalResponder = nil
      paletteVisible = false
    }
    #if TESTING
      onPhase?("state")
    #endif
    let wasEditing = window?.firstResponder === editorView
    if !focusPending && pendingPalette == nil && !host.poll(self, wait: wait) {
      if blood_last_trap_code() != 0 {
        print("Blood UI halted", blood_last_trap_code())
        return false
      }
      guard transfers.activeCount > 0 else { return false }
      transfers.confirmStop(transfers.activeCount, quit: false) { [weak self] in
        self?.transfers.shutdown()
        self?.window?.performClose(nil)
      }
      return true
    }
    #if TESTING
      onPhase?("input")
    #endif
    media.validate()
    if focusPending || pendingPalette != nil {
      if host.requestedEditor === self { host.requestedEditor = nil }
      if dirty { sendState() }
    }
    if focusPending {
      paletteVisible = false
      originalResponder = nil
      focusPending = false
      window?.makeFirstResponder(editorView)
      artery_location(slot)
    }
    preparePalette()
    media.project(slot)
    #if TESTING
      onPhase?("focus")
    #endif
    artery_render(slot)
    guard blood_last_trap_code() == 0 else {
      print("Blood UI halted", blood_last_trap_code())
      return false
    }
    #if TESTING
      onPhase?("render")
      if let projected { onChromeTick?(projected) }
    #endif
    media.didRender()
    if wasEditing && window?.firstResponder !== editorView { dirty = true }
    let result = Bridge.string { artery_actions(slot, $0, $1) }
    if !result.isEmpty,
      let items = try? JSONDecoder().decode([Request].self, from: Data(result.utf8))
    {
      for item in items {
        performCommand(item.name, id: item.id, value: item.value)
      }
    }
    #if TESTING
      onPumpFinished?()
      onPhase?("actions")
    #endif
    return true
  }

  func showSelected() {
    media.cancel()
    session.continueBrowsing()
    copyFeedback?.cancel()
    copyFeedback = nil
    dismissedWarning = nil
    selectionRevision &+= 1
    displayedAddon?.dismiss()
    displayedAddon = (page as? WebPage)?.addon
    findBar.reset()
    let tab = session.current
    if page == nil, !tab.url.isEmpty, let url = Bridge.safe(URL(string: tab.url)) {
      let p = attach(tab.id)
      p.load(url)
    }
    showPage()
    dirty = true
  }

  func showPage() {
    let partner = companionID
    let other = partner == 0 ? nil : pages[partner]?.view
    let activeLeft = other == nil || artery_split_left(session.handle) == session.active
    let share = other == nil ? 500 : artery_split_share(session.handle)
    surface.show(page?.view, with: other, activeOnLeft: activeLeft, share: share)
    if !paletteVisible || paletteTab != session.active {
      window?.makeFirstResponder(page?.view ?? editorView)
    }
  }

  @discardableResult
  func attach(_ id: UInt64, config: WKWebViewConfiguration? = nil, addon: TabExtension? = nil)
    -> WebPage
  {
    let p = WebPage(store: store, config: config, addon: isPrivate ? nil : addon)
    p.view.appearance = NSApp.effectiveAppearance
    p.capture.attach(p, tab: id, to: media)
    p.transfers = transfers
    pages[id] = p
    if library.available {
      p.didVisit = { [weak self, weak p] url, title in
        guard let self, let p, self.pages[id] === p,
          !UserDefaults.standard.bool(forKey: "PauseHistory")
        else { return }
        self.library.remember(url, title: title, save: false)
      }
    }
    p.update = { [weak self, weak p] in
      guard let self, let p, self.pages[id] === p else { return }
      if let url = p.url, p.failure == nil, !p.busy,
        self.session.update(id, url: url, title: p.title)
      {
        self.dirty = true
      }
      if self.session.active == id || (self.surface.paired && self.companionID == id) {
        self.dirty = true
      }
    }
    p.newWindow = { [weak self] config in
      guard let self else { return nil }
      let id = self.session.open()
      let child = self.attach(id, config: config)
      self.showSelected()
      return child.web
    }
    p.closeWindow = { [weak self] in self?.close(id) }
    return p
  }
  @objc func focus() {
    media.cancel()
    focusPending = true
    requestEditor()
  }
  func navigate(_ input: String) {
    guard let url = Bridge.destination(input, provider: searchProvider) else {
      notify("Check the address. Use HTTP or HTTPS.")
      return
    }
    session.continueBrowsing()
    if page == nil { attach(session.active) }
    showPage()
    page?.load(url)
    dirty = true
  }
  @objc func back() { page?.back() }
  @objc func forward() { page?.forward() }
  @objc func reload() {
    if page?.busy == true { page?.stop() } else { page?.reload() }
  }
}
extension String { var nonempty: String? { isEmpty ? nil : self } }
