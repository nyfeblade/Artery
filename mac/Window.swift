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
  let surface = NSView()
  let editorView: NSView
  lazy var findBar = FindBar(owner: self)
  let transfers = Transfers()
  let siteData = SiteData()
  let store: WKWebsiteDataStore
  let session: Session
  var revealFolder: (URL) -> Bool = { NSWorkspace.shared.open($0) }
  let library: BrowserLibrary
  var pages: [UInt64: Page] = [:]
  var page: Page? { pages[session.active] }
  weak var displayed: NSView?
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
      }
    }
  }
  var renderedLayout: AppearancePreferences.Layout?
  var renderedDark: Bool?
  var renderedContrast: Bool?
  var dirty = true {
    didSet { if dirty && !oldValue { wake() } }
  }
  private(set) var selectionRevision: UInt64 = 0
  var focusPending = false
  var queuedKeys = 0
  private var host: ArteryApplication { NSApp as! ArteryApplication }

  func requestEditor() {
    host.requestedEditor = self
    wake()
  }

  // WebKit can change state while the Blood host is waiting in nextEvent.
  // Let that poll finish promptly instead of waiting for the idle timeout.
  private func wake() {
    if let event = NSEvent.otherEvent(
      with: .applicationDefined, location: .zero,
      modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0,
      context: nil, subtype: 0, data1: 0, data2: 0)
    {
      NSApp.postEvent(event, atStart: false)
    }
  }

  private var notice = ""
  private var ended = false
  var searchProvider: UInt64 {
    UInt64(max(0, UserDefaults.standard.integer(forKey: "SearchProvider")))
  }

  init(ephemeral: Bool, file: URL? = nil, initial: Data? = nil) {
    isPrivate = ephemeral
    session = Session(file: ephemeral ? nil : file, initial: initial)
    library = BrowserLibrary(session: session, beside: session.files == nil ? nil : file)
    slot = artery_desktop(ephemeral)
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
      if (probe || sites) && !ephemeral {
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
    applyAppearance(style, message: false)
    surface.autoresizingMask = [.width, .height]
    surface.layer?.masksToBounds = true
    root.addSubview(surface)
    findBar.autoresizingMask =
      root.isFlipped ? [.minXMargin, .maxYMargin] : [.minXMargin, .minYMargin]
    root.addSubview(findBar)
    transfers.browser = self
    siteData.browser = self
    session.onFailure = { [weak self] in self?.notify($0) }
    library.onFailure = session.onFailure
    if library.damaged { notify("Couldn’t read the library. The original file has been kept.") }
    if let notice = session.startupNotice { notify(notice) }
    if session.resume == .none { showSelected() } else { showPage() }
    sendState()
  }

  required init?(coder: NSCoder) { fatalError() }

  func notify(_ text: String) {
    notice = text
    dirty = true
    DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
      if self?.notice == text {
        self?.notice = ""
        self?.dirty = true
      }
    }
  }

  func shutdown() {
    guard !ended else { return }
    ended = true
    host.forget(self)
    siteData.dismiss()
    siteData.browser = nil
    transfers.shutdown()
    AppearancePreferences.shared.unregister(self)
    library.flush()
    session.finish()
    window?.makeFirstResponder(nil)
    for p in pages.values {
      p.update = nil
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
    let message = p?.failure ?? notice.nonempty ?? session.warning ?? ""
    if renderedLayout != style.layout {
      displayedAddon?.dismiss()
      renderedLayout = style.layout
    }
    applyAppearance(style, message: !message.isEmpty)
    var flags = artery_PageState(
      page: p != nil, busy: p?.busy == true, back: p?.canGoBack == true,
      forward: p?.canGoForward == true, editor: window?.firstResponder === editorView,
      downloading: transfers.downloading,
      addon_available: canAddExtension, addon_active: (p as? WebPage)?.addon != nil,
      appearance: UInt64(style.mode.rawValue), layout: UInt64(style.layout.rawValue),
      dark: style.dark, contrast: style.contrast, recovery: session.resume.rawValue)
    let origin = session.resume == .none ? url : URL(string: session.current.url)
    let site = (origin?.host() ?? "") + (origin?.port.map { ":\($0)" } ?? "")
    let address = url?.absoluteString ?? session.current.url
    Array(address.utf8).withUnsafeBufferPointer { link in
      Array(site.utf8).withUnsafeBufferPointer { domain in
        Array(message.utf8).withUnsafeBufferPointer { status in
          artery_sync(
            slot, session.handle, &flags, link.baseAddress, link.count, domain.baseAddress,
            domain.count, status.baseAddress, status.count)
        }
      }
    }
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
    session.continueBrowsing()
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

  private func showPage() {
    surface.isHidden = page == nil
    if let page {
      if displayed !== page.view {
        #if TESTING
          if Live.retainHidden {
            displayed?.isHidden = true
            if page.view.superview == nil { surface.embed(page.view) }
            page.view.isHidden = false
          } else {
            displayed?.removeFromSuperview()
            surface.embed(page.view)
          }
        #else
          displayed?.removeFromSuperview()
          surface.embed(page.view)
        #endif
        displayed = page.view
      }
      window?.makeFirstResponder(page.view)
    } else {
      displayed?.removeFromSuperview()
      displayed = nil
      window?.makeFirstResponder(editorView)
    }
  }

  @discardableResult
  func attach(_ id: UInt64, config: WKWebViewConfiguration? = nil, addon: TabExtension? = nil)
    -> WebPage
  {
    let p = WebPage(store: store, config: config, addon: isPrivate ? nil : addon)
    p.view.appearance = NSApp.effectiveAppearance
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
      if self.session.active == id { self.dirty = true }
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
