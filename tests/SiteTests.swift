import AppKit
import WebKit

@MainActor
enum SiteTests {
  private static weak var controller: Browser?
  private static weak var activeView: NSView?
  private static weak var privateView: NSView?
  private static weak var page: WebPage?
  private static weak var testStore: WKWebsiteDataStore?
  static func run(_ base: String) throws {
    setbuf(stdout, nil)
    verify(Bundle.main.bundleIdentifier == "dev.artery.browser.sitetests")
    verify(base.hasPrefix("http://127.0.0.1:"))
    let id = try autoreleasepool { try exercise(base) }
    let start = Bench.now()
    while (activeView != nil || controller != nil || privateView != nil || testStore != nil)
      && Bench.now() - start < 5000
    {
      autoreleasepool { RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.02)) }
    }
    verify(
      controller == nil && activeView == nil && privateView == nil && page == nil
        && testStore == nil)
    print(
      "PASS shutdown releases the window controller, regular and private WebKit views and store")
    clean(id)
  }
  static func clean(_ id: UUID) {
    var removed = false
    WKWebsiteDataStore.remove(forIdentifier: id) { error in
      if let error { print("cleanup", error) }
      verify(error == nil)
      removed = true
    }
    let start = Bench.now()
    while !removed && Bench.now() - start < 5000 {
      RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.01))
    }
    verify(removed)
    print("PASS removed disposable WebKit data store")
  }

  private static func exercise(_ base: String) throws -> UUID {
    let folder = URL.temporaryDirectory.appending(
      path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let app = Application.shared
    let file = folder.appending(path: "window-v1.json")
    let b = Browser(ephemeral: false, file: file)
    let identifier = b.store.identifier!
    let other = Browser(ephemeral: true)
    verify(b.store.isPersistent && !other.store.isPersistent)
    app.browser = b
    NSApp.delegate = app
    app.menus()
    AppearancePreferences.shared.chooseMode(2)
    defer {
      other.shutdown()
      b.shutdown()
      app.browser = nil
      try? FileManager.default.removeItem(at: folder)
      UserDefaults.standard.removePersistentDomain(forName: AppearancePreferences.testSuite)
    }
    let picker = b.siteData
    func draw(_ count: Int = 3) {
      for _ in 0..<count {
        autoreleasepool {
          verify(b.pump(wait: 0))
          verify(other.pump(wait: 0))
        }
      }
    }
    func wait(_ label: String, _ ready: () -> Bool) {
      let start = Bench.now()
      while !ready() {
        if Bench.now() - start > 8000 {
          print("FAIL", label, picker.rows, picker.message)
          exit(1)
        }
        autoreleasepool {
          verify(b.pump(wait: 5))
          verify(other.pump(wait: 0))
        }
      }
      draw()
    }
    func js(_ browser: Browser, _ script: String) -> String {
      var result: String?
      (browser.page as! WebPage).web.evaluateJavaScript(script) { value, error in
        verify(error == nil)
        result = value as? String ?? ""
      }
      wait("script") { result != nil }
      return result!
    }
    func load(_ browser: Browser, _ site: String, _ marker: String? = nil) {
      browser.navigate(site + "storage")
      wait("load") { browser.page?.title == "Storage" && browser.page?.busy == false }
      if let marker {
        _ = js(browser, "remember('\(marker)'); 'started'")
        wait("storage write") { browser.page?.title == "Cached" }
        verify(payload(browser) == marker + "|fixture=" + marker)
      }
    }
    func payload(_ browser: Browser) -> String {
      js(browser, "(localStorage.getItem('mark') || '') + '|' + document.cookie")
    }
    func key(_ text: String, _ code: UInt16, _ mods: NSEvent.ModifierFlags = []) {
      b.simulate(text, code: code, mods: mods)
      draw()
    }
    func type(_ value: String) {
      for char in value { b.simulate(String(char), code: 0) }
      draw()
    }
    func enter() { key("\r", 36) }
    func escape() { key("\u{1b}", 53) }
    func open(_ command: Bool = false) {
      verify(!b.paletteVisible)
      if command {
        key("k", 40, .command)
        type("site data")
        enter()
      } else {
        b.manageSites()
      }
      wait("site data") { picker.visible && !picker.busy }
      verify(b.paletteVisible)
    }
    let localhost = base.replacingOccurrences(of: "127.0.0.1", with: "localhost")
    verify(SiteData.group("work.a.test", in: ["a.test"]) == "a.test")
    verify(SiteData.group("nota.test", in: ["a.test"]) == "nota.test")
    verify(SiteData.group("a.test.evil.test", in: ["a.test"]) == "a.test.evil.test")
    verify(SiteData.group("127.0.0.1", in: ["0.0.1"]) == "127.0.0.1")
    verify(SiteData.group("a.b.test", in: ["test"]) == "a.b.test")
    verify(SiteData.name("safe.test@a.test") == nil && SiteData.name("ac\u{202e}me.test") == nil)
    draw()
    load(other, base, "private")
    load(b, localhost, "other")
    b.newTab()
    load(b, base, "regular")
    let bookmark = URL(string: base + "storage?keep=1#bookmark")!
    verify(b.library.remember(bookmark, title: "Keep me", save: true))
    verify(
      b.library.remember(
        URL(string: "https://archive.example.test/notes")!, title: "Test", save: false))
    b.window?.makeKeyAndOrderFront(nil)
    draw()
    open(true)
    verify(picker.rows.first?.name == "127.0.0.1" && picker.rows.first?.current == true)
    verify(picker.rows.first?.web == true && picker.rows.first?.visits == true)
    verify(picker.rows.contains { $0.name == "localhost" && $0.web && $0.visits })
    let expired = picker.rows[0].id
    type("127.0.0.1")
    enter()
    verify(b.paletteVisible && b.session.tabs.count == 2)
    escape()
    verify(b.paletteVisible)
    escape()
    verify(!b.paletteVisible && picker.rows.isEmpty)
    verify(payload(b) == "regular|fixture=regular")
    print(
      "PASS site data via ⌘K, current site first, domain filtering stays local, two-step Escape")

    // A late fetch cannot replace the next input panel.
    b.manageSites()
    draw(1)
    b.focus()
    draw()
    verify(!b.paletteVisible && !picker.visible)
    escape()
    b.closeTab()
    b.closeTab()
    draw()
    verify(b.page == nil && b.session.tabs.count == 1)
    open()
    let preview = FileManager.default.temporaryDirectory
    b.captureUI("ArterySites", folder: preview)
    print("Test site list", preview.appending(path: "ArterySites.png").path)
    var confirmation: ((Bool) -> Void)?
    var title = ""
    picker.testSheet = { alert, reply in
      title = alert.messageText
      verify(alert.buttons.first?.title == "Cancel" && alert.buttons.first?.keyEquivalent == "\r")
      verify(alert.buttons.last?.hasDestructiveAction == true)
      confirmation = reply
    }
    func reply(_ agreed: Bool) {
      let action = confirmation!
      confirmation = nil
      action(agreed)
      wait("confirmation") { !picker.busy }
    }
    // The first list row and its last action have stable positions because
    // filtering changes the panel height while leaving its top anchored.
    b.click(x: 455, y: 266)
    draw()
    b.click(x: 455, y: 408)
    draw()
    verify(confirmation != nil && title == "Forget 127.0.0.1?")
    reply(false)
    escape()
    verify(picker.visible)
    print("PASS pointer selection and action review return to the site list without deleting")
    picker.review(.forget, id: expired)
    verify(confirmation == nil)
    type("127.0.0.1")
    enter()
    b.captureUI("ArterySiteActions", folder: preview)
    key("\u{f700}", 126)
    enter()
    verify(confirmation != nil && title == "Forget 127.0.0.1?")
    reply(false)
    verify(b.library.visitHosts().closed.count == 2)
    verify(picker.rows.contains { $0.name == "127.0.0.1" && $0.web && $0.visits })
    enter()
    verify(confirmation != nil)
    verify(b.library.remember(URL(string: base + "new")!, title: "Arrived later", save: false))
    reply(true)
    verify(picker.message == "Site changed. Review it again.")
    verify(b.library.visitHosts().closed.count == 2)
    print(
      "PASS expired choice, cancelled confirmation and changed history preserve the selected group")

    func select(_ host: String, _ operation: SiteData.Operation) {
      let row = picker.rows.first { $0.name == host }!
      picker.review(operation, id: row.id)
      verify(confirmation != nil && title.contains(host))
      reply(true)
    }
    verify(picker.rows.first(where: { $0.name == "127.0.0.1" })!.cache)
    do {
      select("127.0.0.1", .cache)
      verify(picker.rows.contains { $0.name == "127.0.0.1" && $0.web && $0.visits })
      verify(picker.message == "Browser cache cleared")
      let saved = picker.rows.first { $0.name == "127.0.0.1" }!
      verify(!saved.cache && saved.detail.contains("Cookies") && saved.detail.contains("Storage"))
      print("PASS clearing only browser cache keeps cookies, local storage and visits")
    }
    // Force a write failure on the disposable library. Do not clear WebKit
    // or mutate the in-memory library and closed-tab stack on failure.
    verify(b.library.flush())
    let location = folder.appending(path: "library-v1.json")
    let copy = folder.appending(path: "library-copy.json")
    try FileManager.default.moveItem(at: location, to: copy)
    try FileManager.default.createDirectory(at: location, withIntermediateDirectories: false)
    try Data("unchanged".utf8).write(to: location.appending(path: "occupied"))
    select("127.0.0.1", .forget)
    verify(picker.message.contains("Couldn’t save history"))
    verify(b.library.visitHosts().closed.count == 2)
    verify(b.library.visitHosts().history.filter { $0 == "127.0.0.1" }.count == 2)
    verify(picker.rows.contains { $0.name == "127.0.0.1" && $0.web && $0.visits })
    try FileManager.default.removeItem(at: location)
    try FileManager.default.moveItem(at: copy, to: location)
    print("PASS failed library write preserves live visits, recently closed tabs and site storage")
    select("archive.example.test", .visits)
    verify(!b.library.visitHosts().history.contains("archive.example.test"))
    verify(b.library.visitHosts().history.contains("127.0.0.1"))
    verify(picker.rows.contains { $0.name == "localhost" && $0.visits })
    enter()
    key("\u{f700}", 126)
    enter()
    verify(confirmation != nil && title == "Forget 127.0.0.1?")
    reply(true)
    verify(picker.message == "Website data and visits cleared")
    verify(!b.library.visitHosts().history.contains("127.0.0.1"))
    verify(b.library.visitHosts().closed == ["localhost"])
    verify(b.library.contains(bookmark))
    let archive = try String(contentsOf: folder.appending(path: "library-v1.json"), encoding: .utf8)
    let json = try JSONSerialization.jsonObject(with: Data(archive.utf8)) as! [String: Any]
    let saved = json["saved"] as! [[String: String]]
    let history = json["history"] as! [[String: String]]
    verify(saved.count == 1 && saved[0]["url"] == bookmark.absoluteString)
    verify(history.count == 1 && history[0]["url"] == localhost + "storage")
    escape()
    verify(!picker.visible)
    verify(b.session.reopen())
    b.showSelected()
    wait("remaining closed tab") { b.page?.title == "Storage" && b.page?.busy == false }
    verify(payload(b) == "other|fixture=other")
    verify(!b.session.reopen())
    b.newTab()
    load(b, base)
    verify(payload(b) == "|")
    verify(payload(other) == "private|fixture=private")
    print(
      "PASS forget one group across cookies, local storage, on-disk visits and reopen, keeping bookmarks, second site and private data"
    )

    other.manageSites()
    wait("private records") { other.siteData.visible && !other.siteData.busy }
    verify(other.siteData.rows.contains { $0.name == "127.0.0.1" && $0.web && !$0.visits })
    verify(!other.siteData.rows.contains { $0.name == "localhost" })
    other.siteData.testSheet = { alert, reply in
      verify(alert.informativeText.contains("private window"))
      reply(true)
    }
    other.siteData.review(.web, id: other.siteData.rows.first { $0.name == "127.0.0.1" }!.id)
    wait("private clear") { !other.siteData.busy }
    verify(payload(other) == "|")
    b.previousTab()
    draw()
    verify(payload(b) == "other|fixture=other")
    verify(b.library.visitHosts().history.count == 2)
    print("PASS private data list and website-only removal are isolated to their own window")
    controller = b
    activeView = b.page?.view
    privateView = other.page?.view
    page = b.page as? WebPage
    testStore = b.store
    return identifier
  }
}
