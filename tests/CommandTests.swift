import AppKit

/// Exercise the same shortcut routing, Blood input queue, Metal scene and WebKit
/// callbacks as the app. No navigation outside the loopback server.
@MainActor
enum CommandTests {
  static func run(_ base: String) throws {
    verify(base.hasPrefix("http://127.0.0.1:"))
    let folder = URL(fileURLWithPath: ".build").appending(path: UUID().uuidString)
    let file = folder.appending(path: "window-v1.json")
    defer { try? FileManager.default.removeItem(at: folder) }
    let initial = Session(file: nil)
    for i in 1...99 {
      let id = i == 1 ? initial.active : initial.open()
      let title = i == 97 ? "Pull Request Review" : "Workspace \(i)"
      initial.update(id, url: URL(string: base + "page/\(i)")!, title: title)
    }
    initial.open()
    let b = Browser(ephemeral: false, file: file, initial: initial.archive())
    let app = Application.shared
    app.browser = b
    NSApp.delegate = app
    app.menus()

    func draw(_ count: Int = 1) {
      for _ in 0..<count { autoreleasepool { verify(b.pump(wait: 0)) } }
    }
    func until(_ message: String, _ predicate: () -> Bool) {
      let started = Bench.now()
      while !predicate() {
        if Bench.now() - started > 6000 {
          print("FAIL", message)
          exit(1)
        }
        verify(b.pump(wait: 4))
      }
    }
    func key(_ text: String, _ code: UInt16, _ mods: NSEvent.ModifierFlags = []) {
      b.simulate(text, code: code, mods: mods)
      draw(2)
    }
    func type(_ text: String) {
      for ch in text { key(String(ch), 0) }
    }
    func open() {
      key("k", 40, .command)
      verify(b.paletteVisible && b.window?.firstResponder === b.editorView)
    }
    func escape() { key("\u{1b}", 53) }
    func enter() { key("\r", 36) }
    // Opt in to phase profiling on a separate run. Store only durations.
    let tracing = ProcessInfo.processInfo.environment["ARTERY_PHASES"] == "1"
    let phases = PumpPhases()
    if tracing {
      b.onPhase = phases.mark
      (NSApp as? ArteryApplication)?.traceDispatch = phases.event
    }
    draw(4)
    verify(b.pages.isEmpty && b.session.tabs.count == 100)
    phases.group = "first"
    let first = Bench.now()
    open()
    let cold = Bench.now() - first
    phases.group = nil
    b.captureUI("PaletteHome")
    key("\t", 48)
    for _ in 0..<9 { key("\u{f701}", 125) }
    b.captureUI("PaletteScroll")
    key("\t", 48, .shift)
    type("prr")
    b.captureUI("PaletteFiltered")
    verify(b.pages.isEmpty)
    enter()
    verify(!b.paletteVisible && b.session.active == 97)
    until("Selected a restored tab") { b.page?.title == "Fixture 97" && b.page?.busy == false }
    let original = b.page!
    draw(3)
    verify(b.window?.firstResponder !== b.editorView)
    print("PASS ⌘K matched prr, restored tab 97 and loaded it in WebKit")
    open()
    b.captureUI("PalettePage")
    verify(b.page === original && !b.surface.isHidden)
    type("fixture 97")
    key("k", 40, .command)
    b.captureUI("PaletteActions")
    escape()
    verify(b.paletteVisible)
    escape()
    verify(!b.paletteVisible && b.window?.firstResponder !== b.editorView)
    verify(b.page === original)
    print("PASS actions, nested Escape, page retention and focus")
    key("d", 2, .command)
    verify(b.library.contains(URL(string: base + "page/97")!) && b.notice.isEmpty)
    key("y", 16, .command)
    verify(b.paletteVisible)
    b.captureUI("PaletteHistory")
    escape()
    key("b", 11, [.command, .option])
    verify(b.paletteVisible)
    enter()
    verify(b.session.active == 101)
    until("Saved link reopened") { b.page?.title == "Fixture 97" && b.page?.busy == false }
    verify(b.page !== original)
    b.closeTab()
    draw(2)
    open()
    type("rct")
    enter()
    verify(b.session.active == 102)
    until("Reopened closed tab") { b.page?.title == "Fixture 97" && b.page?.busy == false }
    print("PASS bookmark, history, saved page navigation and reopening by alias")
    open()
    type("workspace 33")
    key("k", 40, .command)
    key("\u{f701}", 125)
    enter()
    verify(b.session.tabs[0].id == 33 && b.session.tabs[0].pinned)
    verify(b.session.active == 102)
    print("PASS secondary action pins a background tab without losing current tab")
    open()
    b.click(x: 84, y: 378)
    draw(3)
    verify(!b.paletteVisible)
    print("PASS click outside dismisses the overlay")
    open()
    type("workspace 49")
    b.click(x: 466, y: 268)
    draw(3)
    verify(!b.paletteVisible && b.session.active == 49)
    until("Clicked result") { b.page?.title == "Fixture 49" && b.page?.busy == false }
    b.switchTo(102)
    draw(2)
    print("PASS category change, row scrolling and pointer selection")

    let link = URL(string: base + "page/77?privateTerm=abc#fragment")!
    verify(b.library.remember(link, title: "Sample", save: false))
    verify(b.library.flush())
    let copy = Session(file: nil)
    let lib = BrowserLibrary(session: copy, beside: file)
    let encoded = String(decoding: lib.archive(), as: UTF8.self)
    verify(
      encoded.contains("page/77") && !encoded.contains("privateTerm")
        && !encoded.contains("fragment"))
    let saved = URL(string: base + "page/97")!
    verify(lib.contains(saved))
    verify(lib.clearHistory())
    verify(lib.contains(saved))
    verify(!String(decoding: lib.archive(), as: UTF8.self).contains("page/77"))
    verify(lib.remove(saved, saved: true))
    verify(!lib.contains(saved))
    let broken = folder.appending(path: "library-v1.json")
    let invalid = Data("corrupt fixture".utf8)
    try invalid.write(to: broken)
    let damaged = BrowserLibrary(session: Session(file: nil), beside: file)
    verify(damaged.damaged && !damaged.remember(saved, title: "Do not replace", save: true))
    verify(!damaged.flush())
    verify((try Data(contentsOf: broken)) == invalid)
    let off = BrowserLibrary(session: Session(file: nil), beside: nil)
    verify(!off.remember(saved, title: "Privacy", save: false) && !off.contains(saved))
    print(
      "PASS disk persistence, stripped history, clearing, bookmark removal and private isolation")

    var opening = [Double]()
    var filtering = [Double]()
    var firstPumps = [Double]()
    for _ in 0..<25 {
      phases.group = "open"
      let t = Bench.now()
      open()
      opening.append(Bench.now() - t)
      phases.group = "key"
      for ch in "work 42" {
        let next = Bench.now()
        b.simulate(String(ch), code: 0)
        draw()
        firstPumps.append(Bench.now() - next)
        draw()
        filtering.append(Bench.now() - next)
      }
      phases.group = nil
      escape()
      verify(!b.paletteVisible && b.page?.title == "Fixture 97")
    }
    func p95(_ values: [Double]) -> Double {
      values.sorted()[Int(ceil(0.95 * Double(values.count))) - 1]
    }
    print(
      String(
        format: "100+ tabs, first ⌘K %.2f ms, 25 opens p95 %.2f ms, 175 key updates p95 %.2f ms",
        cold, p95(opening), p95(filtering)))
    let measurements: [String: Any] = [
      "tabs": b.session.tabs.count, "firstOpenMs": cold, "openMs": opening, "keyMs": filtering,
      "firstPumpMs": firstPumps,
    ]
    try JSONSerialization.data(
      withJSONObject: measurements, options: [.prettyPrinted, .sortedKeys]
    ).write(to: URL(fileURLWithPath: ".build/commands.json"))
    if tracing { try phases.save() }

    b.captureUI("ArteryBookmarked")
    key("d", 2, .command)
    verify(!b.library.contains(URL(string: base + "page/97")!) && b.notice.isEmpty)
    key("d", 2, .command)
    verify(b.library.contains(URL(string: base + "page/97")!) && b.notice.isEmpty)
    print("PASS bookmark, remove and save again without notification text")

    // The open tab, a saved page and history all match this host. A more
    // specific URL still wins, including when the query arrives in one poll.
    let active = b.session.active
    let here = b.page
    let exact = base + "second?case=Keep#End"
    b.simulate("k", code: 40, mods: .command)
    for ch in exact { b.simulate(String(ch), code: 0) }
    b.simulate("\r", code: 36)
    draw(4)
    until("Exact URL in a regular window") {
      b.page?.title == "Page Two" && b.page?.busy == false
    }
    verify(b.session.active == active && b.page === here && b.page?.url?.absoluteString == exact)
    verify(!b.paletteVisible)
    print("PASS regular window ⌘K URL opens in place with 101 tabs and a populated library")
    let blocked = folder.appending(path: "no-writes")
    let isolated = BrowserLibrary(
      session: Session(file: nil), beside: blocked.appending(path: "session.json"))
    verify(isolated.setBookmark(saved, title: "Preserve"))
    let relocated = folder.appending(path: "relocated")
    try FileManager.default.moveItem(at: blocked, to: relocated)
    try Data("blocked".utf8).write(to: blocked)
    verify(!isolated.setBookmark(saved, title: nil) && isolated.contains(saved))
    verify(!isolated.setBookmark(link, title: "Fail") && !isolated.contains(link))
    verify(!isolated.damaged && isolated.contains(saved))
    print("PASS failed bookmark saves and removals preserve the original indicator")
    b.shutdown()
    app.browser = nil
  }
}

@MainActor
private final class PumpPhases {
  var group: String?
  private var samples = [String: [[String: Double]]]()
  private var row = [String: Double]()
  private var wall = 0.0
  private var cpu = 0.0

  private var events: [[String: Double]] = []
  private var origin: Double = 0
  func event(_ name: String) {
    guard group == "first" || group == "open" else { return }
    events.append([name: Bench.now() - origin])
  }

  func mark(_ name: String) {
    guard let group else { return }
    let now = Bench.now()
    let thread = Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)) / 1_000_000
    if name == "start" {
      row = [:]
      origin = now
      event("start")
    } else {
      event(name)
      row[name + "Ms"] = now - wall
      row[name + "ThreadMs"] = thread - cpu
      if name == "actions" { samples[group, default: []].append(row) }
    }
    wall = now
    cpu = thread
  }

  func save() throws {
    try JSONSerialization.data(withJSONObject: events, options: [.sortedKeys])
      .write(to: URL(fileURLWithPath: ".build/command-dispatch.json"))
    try JSONSerialization.data(withJSONObject: samples, options: [.sortedKeys])
      .write(to: URL(fileURLWithPath: ".build/command-phases.json"))
  }
}
