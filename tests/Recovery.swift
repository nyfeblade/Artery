import AppKit
import Darwin

@MainActor
enum RecoveryTests {
  private static let fm = FileManager.default
  private static func location(_ id: UUID) -> URL {
    URL(fileURLWithPath: ".build").appending(path: id.uuidString).appending(path: "window-v1.json")
  }

  // Only this short-lived child process has an injected interruption. The
  // parent checks the terminating signal and reopens the files on disk.
  static func worker(_ base: String, id: UUID, cut: String) {
    let model = Session(file: location(id))
    verify(model.warning == nil)
    let id = model.open()
    verify(model.update(id, url: URL(string: base + "page/8")!, title: "Later tab"))
    model.files?.checkpoint = { point in
      if cut == point { Darwin.kill(getpid(), SIGKILL) }
    }
    _ = model.flush()
    exit(1)
  }

  static func run(_ base: String) throws {
    verify(base.hasPrefix("http://127.0.0.1:"))
    let env = ProcessInfo.processInfo.environment
    if let id = env["ARTERY_TEST_WRITER"].flatMap(UUID.init(uuidString:)),
      let cut = env["ARTERY_CUT"]
    {
      worker(base, id: id, cut: cut)
      exit(1)
    }
    let seed = Session(file: nil)
    let names = ["Launch notes", "Design review", "Reading list", "Typography", "Weekly plan"]
    for (index, title) in names.enumerated() {
      let id = index == 0 ? seed.active : seed.open()
      verify(seed.update(id, url: URL(string: base + "page/\(id)")!, title: title))
    }
    seed.pin(2)
    seed.select(4)
    let archive = seed.archive()
    for cut in ["staged", "primary", "mirroring", "first"] {
      let token = UUID()
      let file = location(token)
      defer { try? fm.removeItem(at: file.deletingLastPathComponent()) }
      if cut != "first" {
        let initial = Session(file: file, initial: archive)
        initial.finish()
      }
      let child = Process()
      child.executableURL = Bundle.main.executableURL
      var childEnv = env
      childEnv["ARTERY_TEST_WRITER"] = token.uuidString
      childEnv["ARTERY_CUT"] = cut == "first" ? "staged" : cut
      child.environment = childEnv
      try child.run()
      child.waitUntilExit()
      verify(child.terminationReason == .uncaughtSignal && child.terminationStatus == SIGKILL)
      let saved = Session(file: file)
      verify(saved.warning == nil)
      if cut == "first" {
        verify(saved.resume == .backup && saved.active == 2 && saved.tabs.count == 2)
      } else {
        verify(saved.resume == .interrupted && saved.tabs[0].id == 2 && saved.tabs[0].pinned)
        verify(saved.active == (cut == "staged" ? 4 : 6))
        verify(saved.tabs.count == (cut == "staged" ? 5 : 6))
      }
      let committed = saved.archive()
      saved.continueBrowsing()
      saved.finish()
      verify(try Data(contentsOf: file) == committed)
      verify(try Data(contentsOf: file.appendingPathExtension("recovery")) == committed)
      verify(!fm.fileExists(atPath: file.appendingPathExtension("pending").path))
      let second = Session(file: file)
      verify(second.resume == .none && second.archive() == committed)
      second.finish()
      print("PASS killed test process at", cut, "and reopened a consistent session")
    }
    try files(archive)
    try limits()
    try autosave()
    try window(base, archive)
  }

  private static func files(_ archive: Data) throws {
    let file = location(UUID())
    let folder = file.deletingLastPathComponent()
    defer { try? fm.removeItem(at: folder) }
    let mirror = file.appendingPathExtension("recovery")
    let initial = Session(file: file, initial: archive)
    verify(initial.flush())
    let concurrent = Session(file: file)
    verify(concurrent.warning != nil && concurrent.files == nil)
    concurrent.open()
    verify(!concurrent.flush())
    concurrent.finish()
    verify(try Data(contentsOf: file) == archive && Data(contentsOf: mirror) == archive)
    for path in [file, mirror, file.appendingPathExtension("open")] {
      let mode = try fm.attributesOfItem(atPath: path.path)[.posixPermissions] as! NSNumber
      verify(mode.intValue == 0o600)
    }
    initial.close(5)
    initial.finish()
    for path in [file, mirror] {
      let bytes = try Data(contentsOf: path)
      verify(!String(decoding: bytes, as: UTF8.self).contains("Weekly plan"))
    }
    print("PASS one writer, owner-only files and removal of closed tabs from both copies")

    let bad = Data("{broken".utf8)
    let wrong = Data(
      #"{"version":1,"tabs":[{"id":1,"url":"https://user@site.invalid","title":"","pinned":false}],"active":1,"next":2}"#
        .utf8)
    try bad.write(to: file)
    try wrong.write(to: mirror)
    let empty = Session(file: file)
    verify(empty.startupNotice != nil && empty.tabs.count == 1)
    empty.finish()
    verify(try Data(contentsOf: file) == bad && Data(contentsOf: mirror) == wrong)
    let fresh = Session(file: file)
    fresh.open()
    fresh.finish()
    let copies = try fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
      .filter { $0.lastPathComponent.contains(".unreadable-") }.map { try Data(contentsOf: $0) }
    verify(copies.count == 2 && copies.contains(bad) && copies.contains(wrong))
    verify(try Data(contentsOf: file) == Data(contentsOf: mirror))
    let reopened = Session(file: file)
    verify(reopened.tabs.count == 2 && reopened.resume == .none)
    reopened.finish()
    print("PASS two invalid copies survive quit and are preserved on the next real edit")

    let changed = Session(file: file)
    let correct = try Data(contentsOf: file)
    try bad.write(to: file)
    changed.open()
    verify(!changed.flush() && changed.warning != nil)
    verify(try Data(contentsOf: file) == bad && Data(contentsOf: mirror) == correct)
    try correct.write(to: file)
    verify(changed.flush() && changed.warning == nil)
    changed.finish()
    let small = try Data(contentsOf: file)
    try fm.removeItem(at: file)
    try fm.createSymbolicLink(at: file, withDestinationURL: mirror)
    let symlink = Session(file: file)
    verify(symlink.warning != nil && !symlink.flush())
    symlink.finish()
    verify(try Data(contentsOf: mirror) == small)
    try fm.removeItem(at: file)
    try small.write(to: file)
    let large = try FileHandle(forWritingTo: file)
    try large.truncate(atOffset: 16_777_217)
    try large.close()
    let oversize = Session(file: file)
    verify(oversize.warning != nil && !oversize.flush())
    verify(oversize.archive() == small && oversize.files == nil)
    oversize.finish()
    verify(try file.resourceValues(forKeys: [.fileSizeKey]).fileSize == 16_777_217)
    print("PASS changed, symlink and oversized files stay untouched, retry succeeds")
  }

  private static func limits() throws {
    let file = location(UUID())
    defer { try? fm.removeItem(at: file.deletingLastPathComponent()) }
    let live = Session(file: file)
    live.open()
    verify(live.flush())
    let good = try Data(contentsOf: file)
    let suffix = String(repeating: "x", count: 64_000)
    let url = URL(string: "https://example.invalid/" + suffix)!
    for _ in 0..<264 {
      let id = live.open()
      verify(live.update(id, url: url, title: "Long address"))
    }
    verify(!live.flush() && live.warning != nil)
    verify(try Data(contentsOf: file) == good)
    live.pin(3)
    verify(live.tabs[0].id == 3 && live.tabs[0].pinned)
    live.close(3)
    verify(live.reopen() && live.current.pinned && live.current.url == url.absoluteString)
    for id in 4...8 { live.close(UInt64(id)) }
    verify(live.flush() && live.warning == nil)
    let count = live.tabs.count
    live.finish()
    let restored = Session(file: file)
    verify(restored.tabs.count == count && restored.current.pinned)
    restored.finish()
    print("PASS over 16 MiB, previous save protected, pin, close, reopen and retry")
  }

  private static func autosave() throws {
    let file = location(UUID())
    defer { try? fm.removeItem(at: file.deletingLastPathComponent()) }
    let model = Session(file: file)
    let entered = DispatchSemaphore(value: 0)
    let allowWrite = DispatchSemaphore(value: 0)
    // The first save is automatic. The second is the explicit quit barrier,
    // which may execute synchronously on its caller's thread.
    var stages = 0
    model.files?.checkpoint = { point in
      guard point == "staged" else { return }
      stages += 1
      if stages == 1 {
        verify(!Thread.isMainThread)
        entered.signal()
        verify(allowWrite.wait(timeout: .now() + 3) == .success)
      }
    }
    model.open()
    let start = Date()
    while entered.wait(timeout: .now()) == .timedOut {
      RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
      verify(Date().timeIntervalSince(start) < 3)
    }
    model.open()
    let last = model.open()
    allowWrite.signal()
    model.finish()
    verify(stages == 2)
    let next = Session(file: file)
    verify(next.active == last && next.tabs.count == 4 && next.resume == .none)
    next.finish()
    print("PASS edits during background I/O and immediate quit keep newest tab order")
  }

  private static func window(_ base: String, _ archive: Data) throws {
    let file = location(UUID())
    let folder = file.deletingLastPathComponent()
    defer { try? fm.removeItem(at: folder) }
    let initial = Session(file: file, initial: archive)
    initial.finish()
    let broken = Data(archive.prefix(archive.count / 2))
    try broken.write(to: file)
    let app = Application.shared
    let b = Browser(ephemeral: false, file: file)
    app.browser = b
    NSApp.delegate = app
    app.menus()
    func draw(_ n: Int = 4) {
      for _ in 0..<n { verify(b.pump(wait: 0)) }
    }
    func key(_ string: String, _ code: UInt16, _ mods: NSEvent.ModifierFlags = []) {
      b.simulate(string, code: code, mods: mods)
      draw()
    }
    draw()
    verify(b.session.resume == .backup && b.pages.isEmpty && b.session.active == 4)
    verify(b.session.tabs.count == 5 && b.session.tabs[0].pinned)
    b.captureUI("ArteryRecovery")
    var revealed: URL?
    b.revealFolder = {
      revealed = $0
      return true
    }
    key("k", 40, .command)
    for c in "recovery files" { key(String(c), 0) }
    key("\r", 36)
    verify(revealed?.path == folder.path && b.pages.isEmpty && !b.paletteVisible)
    key("k", 40, .command)
    verify(b.paletteVisible && b.pages.isEmpty)
    key("\u{1b}", 53)
    verify(b.session.resume == .backup && b.pages.isEmpty)
    key("\r", 36)
    verify(b.session.resume == .none && b.pages.count == 1)
    let start = Bench.now()
    while b.page?.title != "Fixture 4" || b.page?.busy != false {
      verify(Bench.now() - start < 6000)
      verify(b.pump(wait: 6))
    }
    verify(b.page?.url?.absoluteString == base + "page/4")
    b.shutdown()
    app.browser = nil
    let repaired = try Data(contentsOf: file)
    verify(try Data(contentsOf: file.appendingPathExtension("recovery")) == repaired)
    let quarantined = try fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
      .filter { $0.lastPathComponent.contains(".unreadable-") }
    verify(try quarantined.count == 1 && Data(contentsOf: quarantined[0]) == broken)
    print("PASS restored selection and pin, zero page loads before Return, one afterward")
    try fm.removeItem(at: file)
    let c = Browser(ephemeral: false, file: file)
    app.browser = c
    verify(c.session.resume == .backup && c.pages.isEmpty)
    c.shutdown()
    let interrupted = Browser(ephemeral: false, file: file)
    app.browser = interrupted
    for _ in 0..<4 { verify(interrupted.pump(wait: 0)) }
    verify(interrupted.session.resume == .interrupted && interrupted.pages.isEmpty)
    interrupted.captureUI("ArteryInterrupted")
    interrupted.click(x: 842, y: 426 + CGFloat(artery_top(0)) / 2)
    for _ in 0..<4 { verify(interrupted.pump(wait: 0)) }
    verify(interrupted.page != nil && interrupted.session.active == 4)
    interrupted.shutdown()
    print("PASS quitting the recovery screen keeps pages paused until the next deliberate click")
    try fm.removeItem(at: file)
    let fresh = Browser(ephemeral: false, file: file)
    app.browser = fresh
    verify(fresh.session.resume == .backup && fresh.pages.isEmpty)
    fresh.newTab()
    verify(fresh.session.tabs.count == 6 && fresh.pages.isEmpty)
    fresh.shutdown()
    app.browser = nil
    let privateWindow = Browser(ephemeral: true, file: file)
    verify(privateWindow.pages.isEmpty && privateWindow.session.tabs.count == 1)
    verify(privateWindow.session.files == nil && privateWindow.session.resume == .none)
    privateWindow.revealFolder = { _ in
      verify(false)
      return false
    }
    privateWindow.showSessionFolder()
    privateWindow.shutdown()
    print("PASS command routes the regular session directory, private access stays off")
    let normal = Session(file: file)
    verify(normal.tabs.count == 6 && normal.current.url.isEmpty && normal.resume == .none)
    normal.finish()
    print("PASS new tab preserves the recovered group, private windows never enter recovery")
  }
}
