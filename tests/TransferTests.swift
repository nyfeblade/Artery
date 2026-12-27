import AppKit
import WebKit

@MainActor
enum TransferTests {
  static func run(_ base: String) throws {
    setbuf(stdout, nil)
    verify(Bundle.main.bundleIdentifier == "dev.artery.browser.transfertests")
    verify(base.hasPrefix("http://127.0.0.1:"))
    let app = Application.shared
    let folder = URL.temporaryDirectory.appending(
      path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let preview = FileManager.default.temporaryDirectory
    let b = Browser(ephemeral: false)
    app.browser = b
    NSApp.delegate = app
    app.menus()
    AppearancePreferences.shared.chooseMode(2)
    let manager = b.transfers
    manager.fixtureDirectory = folder
    defer {
      b.shutdown()
      app.browser = nil
      try? FileManager.default.removeItem(at: folder)
      UserDefaults.standard.removePersistentDomain(forName: AppearancePreferences.testSuite)
    }
    func draw(_ count: Int = 3) {
      for _ in 0..<count { autoreleasepool { verify(b.pump(wait: 0)) } }
    }
    func wait(_ label: String, _ ready: () -> Bool) {
      let start = Bench.now()
      while !ready() {
        if Bench.now() - start > 6000 {
          print("FAIL", label, manager.rows(), b.page?.failure ?? "", b.page?.title ?? "")
          fflush(stdout)
          exit(1)
        }
        autoreleasepool { verify(b.pump(wait: 5)) }
      }
      draw()
    }
    func js(_ script: String) -> String {
      var result: String?
      (b.page as! WebPage).web.evaluateJavaScript(script) { value, _ in
        result = value as? String ?? "error"
      }
      wait("script") { result != nil }
      return result!
    }
    func key(_ value: String, _ code: UInt16, _ mods: NSEvent.ModifierFlags = []) {
      b.simulate(value, code: code, mods: mods)
      draw()
    }
    func escape() { key("\u{1b}", 53) }
    func remove() { key("\u{7f}", 51) }
    func enter() { key("\r", 36) }
    func panel() {
      key("l", 37, [.command, .option])
      verify(manager.visible && b.paletteVisible)
    }
    func get(_ route: String, _ filename: String, _ status: String) {
      manager.fixtureName = filename
      b.navigate(base + route)
      wait(route) {
        manager.rows().first?.label == filename && manager.rows().first?.status == status
      }
    }
    verify(Transfers.suggestion("../..\\path/..evil\u{202e}\n.txt") == "evil.txt")
    verify(Transfers.suggestion("../.") == "Download")
    draw()
    key("k", 40, .command)
    for ch in "downloads" { b.simulate(String(ch), code: 0) }
    enter()
    verify(manager.visible && manager.rows().isEmpty && b.pages.isEmpty)
    b.captureUI("DownloadsEmpty", folder: preview)
    escape()
    verify(!manager.visible && !b.paletteVisible)
    print(
      "PASS ⌘K Downloads opens an empty window list, Escape dismisses, unsafe name characters removed"
    )

    b.navigate(base + "upload")
    wait("upload form") { b.page?.title == "Upload" && b.page?.busy == false }
    let original = b.page as! WebPage
    let first = folder.appending(path: "one.txt")
    let second = folder.appending(path: "two.txt")
    try Data("One".utf8).write(to: first)
    try Data("Two".utf8).write(to: second)
    var choice: (([URL]?) -> Void)?
    var multiple = false
    var directories = false
    original.fixturePicker = { origin, many, folders, deliver in
      verify(origin == String(base.dropLast()))
      multiple = many
      directories = folders
      choice = deliver
    }
    func pick(_ index: Int, _ files: [URL]?, stale: Bool = false) {
      choice = nil
      // The fixture stays in the background. Ask WebKit to activate a
      // real file input and wait for the normal UI delegate callback.
      verify(js("document.querySelectorAll('input')[\(index)].click(); 'choose'") == "choose")
      wait("choose \(index)") { choice != nil }
      verify(directories == (index == 2))
      if index < 2 { verify(multiple == (index == 1)) }
      if stale {
        b.newTab()
        b.previousTab()
        draw()
      }
      choice!(files)
      choice = nil
      draw()
    }
    pick(0, nil)
    verify(js("String(one.files.length)") == "0")
    pick(0, [first, second])
    verify(js("String(one.files.length)") == "0")
    pick(0, [first], stale: true)
    verify(js("String(one.files.length)") == "0")
    pick(0, [first])
    wait("one file") { js("window.got") == "One" }
    pick(1, [first, second])
    wait("two files") { js("window.got") == "One,Two" }
    verify(
      js(
        """
        window.uploaded = 'pending';
        fetch('/upload', {method:'POST', body:many.files[1]}).then(r=>window.uploaded=String(r.status));
        'started'
        """) == "started")
    wait("upload") { js("window.uploaded") == "204" }
    pick(2, nil)
    verify(js("String(folder.files.length)") == "0")
    print(
      "PASS sandboxed WebKit single and multiple file reads, loopback upload, cancelled folder, stale tab refusal and single-file limit"
    )

    let previousChoices = manager.fixtureChoices
    manager.fixtureName = nil
    b.navigate(base + "download")
    wait("cancelled save") { manager.fixtureChoices > previousChoices && manager.activeCount == 0 }
    verify(manager.rows().isEmpty)
    get("download", "Notes.txt", "saved")
    let saved = folder.appending(path: "Notes.txt")
    let content = try String(contentsOf: saved, encoding: .utf8)
    verify(content == "Artery test file")
    let quarantine = saved.withUnsafeFileSystemRepresentation { path in
      guard let path else { return false }
      return getxattr(path, "com.apple.quarantine", nil, 0, 0, 0) > 0
    }
    verify(quarantine)
    print("PASS saved file has the expected bytes and macOS quarantine metadata")
    var found: URL?
    manager.reveal = { found = $0 }
    panel()
    enter()
    verify(found == saved)
    escape()
    verify(!manager.visible && !b.paletteVisible)
    get("download", "one.txt", "failed")
    let unchanged = try String(contentsOf: first, encoding: .utf8)
    verify(unchanged == "One")
    panel()
    remove()
    wait("remove failed") { manager.rows().count == 1 }
    escape()
    print(
      "PASS only saved downloads reveal their file, existing destinations preserved, removal keeps files"
    )
    let late = folder.appending(path: "Late.txt")
    get("late", "Late.txt", "saving")
    try Data("Another app".utf8).write(to: late, options: .withoutOverwriting)
    wait("race at completion") { manager.rows().first?.status == "failed" }
    let preserved = try String(contentsOf: late, encoding: .utf8)
    verify(preserved == "Another app")
    panel()
    remove()
    wait("race dismissed") { manager.rows().count == 1 }
    escape()
    print("PASS competing file created during transfer survives completion")
    get("broken", "Interrupted.zip", "failed")
    get("slow", "Field recordings.zip", "saving")
    wait("determinate progress") { (manager.rows().first?.percent ?? 0) > 2 }
    verify(manager.rows()[0].percent < 100)
    var quitCount = 0
    var closeCount = 0
    manager.confirmFixture = { count, quit, _ in
      if quit { quitCount = count } else { closeCount = count }
    }
    verify(app.applicationShouldTerminate(NSApp) == .terminateCancel && quitCount == 1)
    b.window!.performClose(nil)
    wait("close guard") { closeCount == 1 }
    verify(manager.activeCount == 1)
    b.closeTab()
    draw()
    b.click(x: b.root.bounds.width - 24, y: 22)
    draw()
    verify(manager.visible && b.paletteVisible)
    let progress = manager.rows()[0].percent
    wait("progress after tab closed") { manager.rows()[0].percent > progress + 3 }
    draw()
    b.captureUI("Downloads", folder: preview)
    print("Test downloads panel", preview.appending(path: "Downloads.png").path)
    verify(manager.rows()[1].status == "failed")
    print(
      "PASS interrupted HTTP transfer, quit and close guards, progress continues after closing the originating tab"
    )

    key("\u{f701}", 125)
    key("\u{f701}", 125)
    found = nil
    enter()
    verify(found == saved)
    escape()
    get("unknown", "Archive.bin", "saving")
    verify(manager.rows()[0].percent == 101 && manager.activeCount == 2)
    panel()
    remove()
    wait("cancel unknown") { manager.rows().first?.status == "cancelled" }
    verify(manager.activeCount == 1)
    b.click(x: 798, y: 348)
    wait("cancel known") { manager.rows()[1].status == "cancelled" }
    verify(manager.activeCount == 0)
    let leftovers = ["Interrupted.zip", "Field recordings.zip", "Archive.bin"].filter {
      FileManager.default.fileExists(atPath: folder.appending(path: $0).path)
    }
    verify(leftovers.isEmpty)
    verify(manager.fixtureStaging.count == 5)
    for staging in manager.fixtureStaging {
      verify(!FileManager.default.fileExists(atPath: staging.deletingLastPathComponent().path))
    }
    print("PASS no partial files at final destinations, all five transfer directories removed")
    let privateWindow = Browser(ephemeral: true)
    verify(privateWindow.transfers.rows().isEmpty)
    privateWindow.shutdown()
    draw()
    verify(manager.rows().count == 4)
    b.click(x: 380, y: 531)
    wait("clear") { manager.rows().isEmpty }
    let retained = try String(contentsOf: saved, encoding: .utf8)
    verify(retained == content)
    print(
      "PASS arrow keys and Return, keyboard and pointer cancellation, unknown size, private isolation, clear retains files"
    )
  }
}
