import AppKit

@main
@MainActor
final class Application: NSObject, NSApplicationDelegate {
  static let shared = Application()
  var browser: Browser?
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
      let app = NSApplication.shared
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
        if ProcessInfo.processInfo.environment["ARTERY_RECOVERY"] == "1" {
          try! RecoveryTests.run(url)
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
        if ProcessInfo.processInfo.environment["ARTERY_COMMANDS"] == "1" {
          try! CommandTests.run(url)
          return
        }
        if ProcessInfo.processInfo.environment["ARTERY_WAKE"] == "1" {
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
      openBrowser()
    #endif
    NSApp.delegate = self
    menus()
    NSApp.activate()
    // ui.Window polls AppKit and routes input to Blood widgets or the hosted
    // page. Never run a second NSApplication.run loop on top of it.
    while !quitting
      && (browser != nil || !privateWindows.isEmpty || pendingPrivate || !links.isEmpty)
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
        let immediate = windows.contains { $0.dirty || $0.focusPending || $0.pendingPalette != nil }
        for w in windows {
          let wait: UInt64 = w === windows.first && !immediate ? 500 : 0
          if !w.pump(wait: wait) {
            w.shutdown()
            if w === browser { browser = nil }
            privateWindows.removeAll { $0 === w }
          }
        }
      }
    }
    browser?.shutdown()
    for w in privateWindows { w.shutdown() }
  }
  func openBrowser() {
    if browser == nil {
      let file = URL.applicationSupportDirectory.appending(path: "Artery/window-v1.json")
      browser = Browser(ephemeral: false, file: file)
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
    quitting = true
    return .terminateCancel
  }
  func applicationWillTerminate(_ notification: Notification) {
    browser?.session.flush()
    browser?.library.flush()
  }
}
