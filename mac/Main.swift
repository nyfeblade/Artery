import AppKit
import AuthenticationServices

// The Blood window host drains the shared AppKit queue before dispatching
// its field edits. Yield at a focus-changing menu command so the next key
// stays queued until the intended window has installed its new editor.
@objc(ArteryApplication)
class ArteryApplication: NSApplication {
  #if TESTING
    var traceDispatch: ((String) -> Void)?
  #endif
  private var polling = false
  weak var requestedEditor: Browser?
  weak var paletteItem: NSMenuItem?
  weak var locationItem: NSMenuItem?

  // AppKit can spend more than a frame inside performKeyEquivalent before
  // dispatching an editor command. Route the two default shortcuts at the
  // same input boundary that already yields for editor focus.
  func routeEditor(_ event: NSEvent, in browser: Browser) -> Bool {
    guard event.type == .keyDown,
      event.modifierFlags.intersection(.deviceIndependentFlagsMask).subtracting(.capsLock)
        == .command,
      let key = event.charactersIgnoringModifiers?.lowercased(), key == "k" || key == "l",
      let item = key == "k" ? paletteItem : locationItem,
      item.keyEquivalent == key, item.keyEquivalentModifierMask == .command,
      item.userKeyEquivalent.isEmpty, item.isEnabled, !item.isHiddenOrHasHiddenAncestor,
      let mainMenu, item.menu?.supermenu === mainMenu, item.target == nil,
      item.action == (key == "k" ? #selector(Browser.palette) : #selector(Browser.focus)),
      let window = browser.window, event.window === window, window === keyWindow,
      window.attachedSheet == nil, modalWindow == nil,
      let responder = window.firstResponder as? NSView
    else { return false }
    if responder !== browser.editorView {
      guard let page = browser.page?.view, responder === page || responder.isDescendant(of: page)
      else { return false }
    }
    #if TESTING
      traceDispatch?("direct")
    #endif
    if key == "k" { browser.palette() } else { browser.focus() }
    return true
  }

  // Blood UI 0.0.24 buffers 16 text commits per window. Stop well
  // before that limit, including when another window is doing the poll.
  private weak var fullEditor: Browser?

  func poll(_ browser: Browser, wait: UInt64) -> Bool {
    polling = true
    defer { polling = false }
    var delay = wait
    for _ in 0..<8 {
      guard artery_poll(browser.slot, delay) else { return false }
      browser.queuedKeys = 0
      if fullEditor !== browser { break }
      fullEditor = nil
      if requestedEditor != nil { break }
      delay = 0
    }
    return true
  }

  // WebKit can change state while the Blood host is waiting in nextEvent.
  // Let that poll finish promptly instead of waiting for the idle timeout.
  static func wakeQueue() {
    if let event = NSEvent.otherEvent(
      with: .applicationDefined, location: .zero,
      modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0,
      context: nil, subtype: 0, data1: 0, data2: 0)
    {
      NSApp.postEvent(event, atStart: false)
    }
  }

  func pollSignIn(_ slot: UInt64, wait: UInt64) -> Bool {
    polling = true
    defer { polling = false }
    return artery_poll(slot, wait)
  }

  func forget(_ browser: Browser) {
    if requestedEditor === browser { requestedEditor = nil }
    if fullEditor === browser { fullEditor = nil }
  }

  override func nextEvent(
    matching mask: NSEvent.EventTypeMask, until expiration: Date?,
    inMode mode: RunLoop.Mode, dequeue flag: Bool
  ) -> NSEvent? {
    let draining = polling && flag && mode == .default && mask == .any
    if draining && (requestedEditor != nil || fullEditor != nil) { return nil }
    #if TESTING
      if draining { traceDispatch?("queue") }
    #endif
    #if TESTING
      let fixture = self as! FixtureApplication
      var event = super.nextEvent(matching: mask, until: expiration, inMode: mode, dequeue: flag)
      while let candidate = event {
        if let allowed = fixture.fixtureEvent(candidate, dequeue: flag) {
          event = allowed
          break
        }
        guard flag else { return nil }
        event = super.nextEvent(matching: mask, until: expiration, inMode: mode, dequeue: true)
      }
    #else
      let event = super.nextEvent(matching: mask, until: expiration, inMode: mode, dequeue: flag)
    #endif
    #if TESTING
      if draining {
        traceDispatch?(event?.type == .keyDown ? "keydown" : event == nil ? "end" : "event")
      }
    #endif
    if draining, let event, event.type == .keyDown,
      let browser = event.window?.windowController as? Browser
    {
      if routeEditor(event, in: browser) { return nil }
      guard event.window?.firstResponder === browser.editorView else { return event }
      browser.queuedKeys += 1
      if browser.queuedKeys >= 8 { fullEditor = browser }
    }
    return event
  }
}

@main
@MainActor
final class Application: NSObject, NSApplicationDelegate {
  static let shared = Application()
  var browser: Browser?
  let signIns = AppSignIns()
  private(set) var privateWindows = [Browser]()
  private var links = [URL]()
  private var pendingPrivate = false
  private var quitting = false
  var pageShortcuts: Any?
  var titlebarClicks: Any?

  static func main() {
    blood_thread_enter()
    #if TESTING
      let app = FixtureApplication.shared
    #else
      let app = ArteryApplication.shared
    #endif
    app.setActivationPolicy(.regular)
    NSWindow.allowsAutomaticWindowTabbing = false
    NSAppleEventManager.shared().setEventHandler(
      shared, andSelector: #selector(receive(_:reply:)),
      forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
    shared.run()
    blood_thread_leave()
  }

  func run() {
    #if TESTING
      if let url = ProcessInfo.processInfo.environment["ARTERY_TEST"] {
        if ProcessInfo.processInfo.environment["ARTERY_SIGN_IN"] == "1" {
          SignInTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_RECOVERY"] == "1" {
          try! RecoveryTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_MEDIA"] == "1" {
          MediaTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_BOOKMARKS"] == "1" {
          try! BookmarkTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_SPLIT"] == "1" {
          SplitTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_TOOLBAR"] == "1" {
          AdaptiveTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_APPEARANCE"] == "1" {
          try! AppearanceTests.run(url)
          return
        }
        if let size = ProcessInfo.processInfo.environment["ARTERY_SCALE"], let count = Int(size) {
          try! Scale.run(url, count)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_SITES"] == "1" {
          try! SiteTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_TRANSFERS"] == "1" {
          try! TransferTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_URLS"] == "1" {
          PaletteURLTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_COMMANDS"] == "1" {
          try! CommandTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_PROVIDER_TEST"] == "1" {
          guard #available(macOS 15.4, *) else { exit(77) }
          Task {
            do {
              try await ProviderProbe.run()
              exit(0)
            } catch {
              print("Provider test failed", (error as NSError).domain, (error as NSError).code)
              if ProcessInfo.processInfo.environment["ARTERY_CONTROL"] == "1" { print(error) }
              exit(1)
            }
          }
        } else if ProcessInfo.processInfo.environment["ARTERY_WAKE"] == "1" {
          Task {
            do { try await Wake.run(url) } catch {
              print("Idle wake test failed", error)
              exit(1)
            }
          }
        } else if ProcessInfo.processInfo.environment["ARTERY_EXTENSIONS"] == "1" {
          guard #available(macOS 15.4, *) else {
            print("SKIP WebExtensions require macOS 15.4")
            return
          }
          Task {
            do { try await ExtensionTests.run(url) } catch {
              print("Extension test failed", error)
              exit(1)
            }
          }
        } else if let size = ProcessInfo.processInfo.environment["ARTERY_LIVE"],
          let count = Int(size)
        {
          Task {
            do { try await Live.run(base: url, count: count) } catch {
              print("Live workload failed", error)
              exit(1)
            }
          }
        } else if let size = ProcessInfo.processInfo.environment["ARTERY_BENCH"],
          let count = Int(size)
        {
          Task { await Bench.run(base: url, count: count) }
        } else {
          try! Archive.run()
          let window = Browser(ephemeral: true)
          browser = window
          test(url, browser: window)
        }
        while browser == nil { RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.005)) }
      } else {
        openBrowser()
      }
    #else
      // The first Blood window runs finishLaunching. Resolve the reason
      // for launch before opening a profile or restoring any regular tabs.
      let slot = artery_desktop(false)
      guard slot != 0 else { return }
      let manager = ASWebAuthenticationSessionWebBrowserSessionManager.shared
      startDesktop(slot, forSignIn: manager.wasLaunchedByAuthenticationServices)
      manager.sessionHandler = signIns
    #endif
    NSApp.delegate = self
    menus()
    NSApp.activate()
    // ui.Window polls AppKit and routes input to Blood widgets or the hosted
    // page. Never run a second NSApplication.run loop on top of it.
    while !quitting
      && (browser != nil || !privateWindows.isEmpty || pendingPrivate || !links.isEmpty
        || signIns.hasWork)
    {
      autoreleasepool {
        if pendingPrivate {
          pendingPrivate = false
          privateWindows.append(Browser(ephemeral: true))
        }
        if !links.isEmpty {
          openBrowser()
          openLinks()
        }
        let windows = [browser].compactMap { $0 } + privateWindows
        // Blood polls the shared AppKit queue once. Pending commands in any
        // window skip waiting. Native events, WebKit state and active frames
        // wake the queue as needed, even during the idle fallback interval.
        let immediate =
          signIns.immediate
          || windows.contains { $0.dirty || $0.focusPending || $0.pendingPalette != nil }
        for w in windows {
          let wait: UInt64 = w === windows.first && !immediate ? 500 : 0
          if !w.pump(wait: wait) {
            w.shutdown()
            if w === browser { browser = nil }
            privateWindows.removeAll { $0 === w }
          }
        }
        if signIns.hasWork && !quitting {
          signIns.pump(wait: windows.isEmpty && !immediate ? 500 : 0)
        }
      }
    }
    signIns.shutdown()
    browser?.shutdown()
    for w in privateWindows { w.shutdown() }
  }
  func startDesktop(_ slot: UInt64, forSignIn: Bool) {
    if forSignIn { signIns.waitForLaunch(slot) } else { openBrowser(preparedSlot: slot) }
  }

  func openBrowser(preparedSlot: UInt64? = nil) {
    if browser == nil {
      let file = URL.applicationSupportDirectory.appending(path: "Artery/window-v1.json")
      browser = Browser(ephemeral: false, file: file, preparedSlot: preparedSlot)
    }
    browser?.window?.makeKeyAndOrderFront(nil)
  }
  private func wakeForRequest() {
    (browser ?? privateWindows.first)?.dirty = true
  }
  @objc func newPrivate() {
    pendingPrivate = true
    wakeForRequest()
  }
  @objc func receive(_ event: NSAppleEventDescriptor, reply: NSAppleEventDescriptor) {
    if let value = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue,
      let url = Bridge.safe(URL(string: value))
    {
      links.append(url)
      wakeForRequest()
    }
  }
  func application(_ application: NSApplication, open urls: [URL]) {
    links += urls.compactMap(Bridge.safe)
    wakeForRequest()
  }
  func openLinks() {
    for link in links {
      if let browser, browser.page != nil || browser.session.resume != .none { browser.newTab() }
      browser?.navigate(link.absoluteString)
    }
    links.removeAll()
  }
  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    let windows = [browser].compactMap { $0 } + privateWindows
    let pending = Set(windows.flatMap { $0.transfers.activeIDs })
    if let owner = windows.first(where: { $0.transfers.activeCount > 0 }) {
      owner.transfers.confirmStop(pending.count, quit: true) { [weak self] in
        guard let self else { return }
        let current = [self.browser].compactMap { $0 } + self.privateWindows
        guard Set(current.flatMap { $0.transfers.activeIDs }).isSubset(of: pending) else {
          _ = self.applicationShouldTerminate(sender)
          return
        }
        self.quitting = true
        self.wakeForRequest()
      }
    } else {
      quitting = true
    }
    return .terminateCancel
  }
  func applicationWillTerminate(_ notification: Notification) {
    browser?.session.flush()
    browser?.library.flush()
  }
}
