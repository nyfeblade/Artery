import AppKit
import WebKit

@MainActor
enum BookmarkTests {
  static func run(_ base: String) throws {
    setbuf(stdout, nil)
    verify(Bundle.main.bundleIdentifier == "dev.artery.browser.bookmarktests")
    verify(base.hasPrefix("http://127.0.0.1:"))
    let fm = FileManager.default
    let dir = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: dir) }
    let src = dir.appending(path: "Fixture.html")
    let dst = dir.appending(path: "Export.html")
    let session = dir.appending(path: "window-v1.json")
    let file = dir.appending(path: "library-v1.json")
    let imported = URL(string: base + "page/41?a=1&b=2#anchor")!
    let keep = URL(string: "https://kept.example/one")!
    let manual = URL(string: "https://user.example/new")!
    let later = URL(string: "https://after.example/during-review")!
    let html = """
      <!DOCTYPE NETSCAPE-Bookmark-file-1>
      <META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=UTF-8">
      <TITLE>Bookmarks</TITLE><H1>Bookmarks</H1>
      <DL><p>
      <DT><H3 PERSONAL_TOOLBAR_FOLDER="true">Studio</H3>
      <DL><p>
        <DT><H3>Typography</H3>
        <DL><p>
          <DT><A HREF="https://type.example/atlas" ADD_DATE="1234" ICON="data:ignored">Atlas of Type</A>
          <DT><A HREF='https://index.example/letters'>Letters &amp; signs</A>
        </DL><p>
        <DT><H3>Field notes</H3>
        <DL><p>
          <DT><A HREF="https://paper.example/diary">Café architecture</A>
          <DT><A HREF="https://nature.example/sky">A guide to night skies</A>
        </DL><p>
      </DL><p>
      <DT><H3>Workshop</H3>
      <DL><p>
        <DT><H3>Orbit lab</H3>
        <DL><p>
          <DT><A HREF="\(base)page/41?a=1&amp;b=2#anchor">Journal 🌒</A>
        </DL><p>
      </DL><p>
      <DT><A HREF="https://example.org/path?q=sample&amp;x=1">A &lt;script&gt; &amp; &quot;quote&quot;</A>
      <DT><A HREF="https://kept.example/one">Do not overwrite</A>
      <DT><A HREF="https://type.example/atlas">Duplicate in file</A>
      <DT><A HREF="javascript:void(0)">No script links</A>
      <DT><A HREF="data:text/html,test">No data links</A>
      <DT><A HREF="file:///ignored">No local URLs</A>
      <DT><A HREF="https://name@example.org/">No embedded identity</A>
      <DT><A HREF="/relative">No relative paths</A>
      <DT><A HREF="https://localhost:90000/">No invalid ports</A>
      <script>window.location = '/never'</script><img src="\(base)never">
      </DL><p>
      """
    let original = Data(html.utf8)
    try original.write(to: src)
    let parsed = try BookmarkHTML.parse(original)
    verify(parsed.links.count == 8 && parsed.skipped == 6)
    verify(parsed.links[0].folder == "Studio\nTypography")
    verify(parsed.links[2].folder == "Studio\nField notes")
    verify(parsed.links[4].folder == "Workshop\nOrbit lab")
    verify(parsed.links[4].url == imported.absoluteString)
    verify(parsed.links[4].title == "Journal 🌒" && parsed.links[5].folder == "")
    verify(parsed.links[5].title == "A <script> & \"quote\"")
    let pointer = dir.appending(path: "redirect.html")
    try fm.createSymbolicLink(at: pointer, withDestinationURL: src)
    verify((try? BookmarkHTML.read(pointer)) == nil)
    for data in [
      Data("<a href='https://test.example/'>Page</a>".utf8), Data([0xff, 0x00]), Data(),
    ] {
      verify((try? BookmarkHTML.parse(data)) == nil)
    }
    print(
      "PASS nested bookmark HTML, Unicode, entities, invalid links, plain webpages and symlinks")

    let app = Application.shared
    let style = AppearancePreferences.shared
    style.chooseMode(1)
    var b = Browser(ephemeral: false, file: session)
    app.browser = b
    NSApp.delegate = app
    app.menus()
    defer {
      b.shutdown()
      app.browser = nil
      UserDefaults.standard.removePersistentDomain(forName: AppearancePreferences.testSuite)
    }
    var choices = 0
    func picker(_ save: Bool) -> URL? {
      choices += 1
      return save ? dst : src
    }
    b.bookmarkChooser = picker
    func draw(_ count: Int = 3) {
      for _ in 0..<count { autoreleasepool { verify(b.pump(wait: 0)) } }
    }
    func until(_ label: String, _ ready: () -> Bool) {
      let start = Bench.now()
      while !ready() {
        if Bench.now() - start > 9000 {
          print("FAIL", label, b.notice, b.paletteVisible, b.readingBookmarks)
          exit(1)
        }
        verify(b.pump(wait: 5))
      }
      draw()
    }
    func key(_ text: String, _ code: UInt16, _ mods: NSEvent.ModifierFlags = []) {
      b.simulate(text, code: code, mods: mods)
      draw()
    }
    func type(_ text: String) {
      for c in text { key(String(c), 0) }
    }
    func enter() { key("\r", 36) }
    func escape() { key("\u{1b}", 53) }
    func confirm() {
      key("\t", 48)
      enter()
    }
    func command(_ text: String) {
      key("k", 40, .command)
      verify(b.paletteVisible)
      type(text)
      enter()
    }
    func review() {
      command("import bookmarks")
      until("review") { b.paletteVisible && b.library.reviewingImport == false }
    }
    draw()
    verify(b.library.setBookmark(keep, title: "Existing"))
    let before = b.library.archive()
    review()
    let tmp = URL.temporaryDirectory
    b.captureUI("BookmarkReview", folder: tmp)
    print("Bookmark preview", tmp.appending(path: "BookmarkReview.png").path)
    key("\u{f703}", 124)
    b.captureUI("BookmarkNext", folder: tmp)
    enter()
    verify(!b.paletteVisible && b.library.archive() == before && !b.library.canUndoImport)
    verify(b.pages.isEmpty && choices == 1)
    review()
    b.click(x: b.root.bounds.midX + 212, y: b.root.bounds.midY + 141)
    draw()
    verify(!b.paletteVisible && b.library.bookmarkCount == 7 && b.library.canUndoImport)
    command("undo last bookmark")
    confirm()
    verify(b.library.archive() == before)
    print("PASS pointer confirmation and keyboard undo")
    review()
    verify(b.library.remember(later, title: "A new visit", save: false))
    confirm()
    verify(!b.paletteVisible && b.library.bookmarkCount == 7 && b.library.canUndoImport)
    verify(b.library.contains(keep) && b.library.contains(imported) && b.pages.isEmpty)
    verify(b.library.visitHosts().history.contains("after.example"))
    verify(try Data(contentsOf: src) == original)
    print(
      "PASS ⌘K review, default cancel and approved merge preserve existing saves, source bytes and pending visits"
    )

    command("export bookmarks")
    until("export") { !b.exportingBookmarks && fm.fileExists(atPath: dst.path) }
    let exported = try Data(contentsOf: dst)
    let text = String(decoding: exported, as: UTF8.self)
    verify(
      !text.contains("<script>") && !text.contains("after.example")
        && !text.contains("Do not overwrite"))
    verify(
      text.contains("Existing") && text.contains("&lt;script&gt;")
        && text.contains("a=1&amp;b=2#anchor"))
    let roundtrip = try BookmarkHTML.parse(exported)
    verify(roundtrip.links.count == 7 && roundtrip.skipped == 0)
    for (a, c) in zip(parsed.links.prefix(6), roundtrip.links.dropFirst()) {
      verify(a.url == c.url && a.title == c.title && a.folder == c.folder)
    }
    let attributes = try fm.attributesOfItem(atPath: dst.path)
    verify(attributes[.posixPermissions] as? Int == 0o600)
    let archive = b.library.exportData()!
    verify((try? BookmarkHTML.write(archive, to: src)) == nil)
    verify(try Data(contentsOf: src) == original)
    print(
      "PASS sandboxed export round trip, owner-only permissions, escaped text, preserved folders and no clobber"
    )

    review()
    confirm()
    verify(!b.paletteVisible && b.library.bookmarkCount == 7 && b.library.canUndoImport)
    key("b", 11, [.command, .option])
    verify(b.paletteVisible)
    type("orbit lab")
    enter()
    until("saved folder search") { b.page?.title == "Fixture 41" && b.page?.busy == false }
    verify(b.page?.url == imported)
    verify(b.library.setBookmark(imported, title: nil))
    verify(b.library.setBookmark(imported, title: "Saved again"))
    verify(b.library.setBookmark(manual, title: "New manual save"))
    let saveCount = b.library.bookmarkCount
    b.shutdown()
    app.browser = nil
    b = Browser(ephemeral: false, file: session)
    app.browser = b
    b.bookmarkChooser = picker
    until("restored") { b.page?.title == "Fixture 41" && b.page?.busy == false }
    verify(b.library.canUndoImport && b.library.bookmarkCount == saveCount)
    command("undo last bookmark")
    verify(b.paletteVisible && b.library.reviewingImport == true)
    escape()
    verify(b.library.bookmarkCount == saveCount)
    command("undo last bookmark")
    confirm()
    verify(!b.library.canUndoImport && b.library.bookmarkCount == 3)
    for link in [manual, keep, imported] { verify(b.library.contains(link)) }
    verify(b.library.visitHosts().history.contains("after.example"))
    print(
      "PASS search by folder, exact query and fragment, duplicate-only import, restart and selective undo"
    )

    review()
    verify(b.library.setBookmark(later, title: "During review"))
    confirm()
    verify(b.library.bookmarkCount == 4 && !b.library.canUndoImport)
    let snapshot = b.library.archive()
    let copy = dir.appending(path: "copy.json")
    review()
    try fm.moveItem(at: file, to: copy)
    try fm.createDirectory(at: file, withIntermediateDirectories: false)
    confirm()
    verify(!b.paletteVisible && b.library.archive() == snapshot)
    verify(b.library.bookmarkCount == 4 && !b.library.canUndoImport && !b.library.damaged)
    try fm.removeItem(at: file)
    try fm.moveItem(at: copy, to: file)
    verify(try Data(contentsOf: file) == snapshot)
    let privateWindow = Browser(ephemeral: true)
    privateWindow.bookmarkChooser = picker
    let observed = choices
    privateWindow.importBookmarks()
    privateWindow.exportBookmarks()
    privateWindow.undoBookmarkImport()
    verify(
      choices == observed && !privateWindow.library.available
        && privateWindow.library.bookmarkCount == 0)
    privateWindow.shutdown()
    print("PASS stale review, failed disk commit and private-window isolation")
  }
}
