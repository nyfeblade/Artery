import AppKit
import WebKit

@MainActor
enum AppearanceTests {
  static func run(_ base: String) throws {
    verify(base.hasPrefix("http://127.0.0.1:"))
    let style = AppearancePreferences.shared
    let system = NSApp.appearance
    defer {
      NSApp.appearance = system
      UserDefaults.standard.removePersistentDomain(forName: AppearancePreferences.testSuite)
    }
    let app = Application.shared
    let seed = Session(file: nil)
    let titles = [
      "Launch notes", "Design review", "Reading list", "Typography", "WebKit", "Documentation",
      "Color studies", "Weekly plan",
    ]
    for (i, title) in titles.enumerated() {
      let id = i == 0 ? seed.active : seed.open()
      verify(seed.update(id, url: URL(string: base + "page/\(i+1)")!, title: title))
    }
    seed.pin(1)
    seed.open()
    let b = Browser(ephemeral: false, initial: seed.archive())
    app.browser = b
    NSApp.delegate = app
    app.menus()
    func draw(_ count: Int = 3) {
      for _ in 0..<count { autoreleasepool { verify(b.pump(wait: 0)) } }
    }
    func key(_ value: String, _ code: UInt16, _ mods: NSEvent.ModifierFlags = []) {
      b.simulate(value, code: code, mods: mods)
      draw()
    }
    func type(_ value: String) {
      for c in value { key(String(c), 0) }
    }
    func click(_ x: CGFloat, _ y: CGFloat) {
      b.click(x: x, y: y)
      draw()
    }
    func wait(_ label: String, _ condition: () -> Bool) {
      let start = Bench.now()
      while !condition() {
        if Bench.now() - start > 5500 {
          print("FAIL", label)
          exit(1)
        }
        verify(b.pump(wait: 6))
      }
      draw()
    }
    func inspect(_ js: String) {
      var ok: Bool?
      (b.page as! WebPage).web.evaluateJavaScript(js) { result, _ in ok = result as? Bool ?? false }
      wait("page check") { ok != nil }
      verify(ok == true)
    }
    func geometry(_ layout: AppearancePreferences.Layout) {
      verify(style.layout == layout)
      let left = CGFloat(artery_left(UInt64(layout.rawValue)))
      let top = CGFloat(artery_top(UInt64(layout.rawValue), false))
      verify(b.surface.frame.width == b.root.bounds.width - left - 8)
      verify(b.surface.frame.height == b.root.bounds.height - top - 8)
      verify(b.surface.frame.minX == left)
      if let page = b.page { verify(page.view.frame == b.surface.bounds) }
    }
    draw(5)
    verify(style.mode == .system && style.layout == .sidebar)
    NSApp.appearance = NSAppearance(named: .darkAqua)
    wait("following dark system") { style.dark }
    b.captureUI("ArteryDarkSidebar", plainAddress: true)
    key("l", 37, .command)
    b.captureUI("ArteryDarkAddress", plainAddress: true)
    type("example.com/docs")
    b.captureUI("ArteryDarkEditing", plainAddress: true)
    key("\u{1b}", 53)
    verify(b.pages.isEmpty)
    NSApp.appearance = NSAppearance(named: .aqua)
    wait("following light system") { !style.dark }
    b.captureUI("ArteryLightSidebar", plainAddress: true)
    click(104, 76)
    b.captureUI("ArteryLightAddress", plainAddress: true)
    type("example.com/docs")
    b.captureUI("ArteryLightEditing", plainAddress: true)
    key("\u{1b}", 53)
    verify(b.pages.isEmpty)
    print("PASS borderless sidebar address and no divider in both themes, idle, focused and typed")
    print("PASS app-local appearance changes and initial layout")
    key(",", 43, .command)
    verify(b.paletteVisible)
    b.captureUI("ArteryAppearance")
    click(748, 287)
    verify(style.mode == .dark && b.renderedDark == true)
    click(590, 413)
    geometry(.top)
    b.captureUI("ArteryDarkAppearance")
    key("\u{1b}", 53)
    verify(!b.paletteVisible)
    b.captureUI("ArteryDarkTop")
    print("PASS live theme and top layout by pointer")
    key("s", 1, [.command, .control])
    geometry(.compact)
    b.captureUI("ArteryCompact")
    key("s", 1, [.command, .control])
    geometry(.top)
    let saved = AppearancePreferences(
      defaults: UserDefaults(suiteName: AppearancePreferences.testSuite)!)
    verify(saved.mode == .dark && saved.layout == .top)
    key("k", 40, .command)
    type("sidebar")
    key("\r", 36)
    geometry(.sidebar)
    print("PASS compact toggle, stored choices and command palette")
    key(",", 43, .command)
    key("\t", 48)
    key("\t", 48)
    key(" ", 49)
    verify(style.mode == .light)
    key("\u{f701}", 125)
    key("\r", 36)
    geometry(.top)
    key("\u{1b}", 53)
    b.captureUI("ArteryLightTop")
    key("l", 37, .command)
    type(base + "live/7")
    style.chooseLayout(2)
    draw()
    key("\r", 36)
    wait("preserved location editor") { b.page?.title == "Workspace 7" && b.page?.busy == false }
    let original = b.page!
    inspect(
      "window.oldScheme=matchMedia('(prefers-color-scheme: dark)').matches; document.querySelector('textarea').value='Persistent draft'; true"
    )
    key(",", 43, .command)
    verify(b.paletteVisible)
    click(748, 287)
    click(430, 413)
    geometry(.sidebar)
    verify(style.mode == .dark)
    click(745, 518)
    verify(!b.paletteVisible && b.page === original && b.window!.firstResponder !== b.editorView)
    inspect(
      "window.oldScheme === matchMedia('(prefers-color-scheme: dark)').matches && document.querySelector('textarea').value==='Persistent draft'"
    )
    print("PASS live document, color scheme, draft and focus across layout changes")
    b.findInPage()
    style.chooseLayout(1)
    draw()
    verify(b.findBar.frame.intersects(b.surface.frame) && !b.findBar.isHidden)
    b.findBar.dismiss()
    b.window!.setContentSize(NSSize(width: 720, height: 440))
    draw(6)
    geometry(.top)
    b.captureUI("ArteryNarrowTop")
    key(",", 43, .command)
    b.captureUI("ArteryNarrowOptions")
    key("\u{1b}", 53)
    key("k", 40, .command)
    type("light")
    b.captureUI("ArteryDarkCommands")
    key("\r", 36)
    verify(style.mode == .light)
    style.reset()
    draw()
    geometry(.sidebar)
    verify(style.mode == .system && !style.dark)
    verify(b.session.tabs.count == 9 && b.pages.count == 1)
    print("PASS narrow window, find, dark commands and reset")
    style.chooseLayout(1)
    draw()
    click(22, 70)
    verify(b.session.active == 8)
    click(392, 70)
    verify(b.session.active == 7)
    click(518, 70)
    verify(b.session.active == 8)
    click(656, 70)
    verify(b.session.active == 9 && b.page === original && b.session.tabs.count == 9)
    click(690, 70)
    verify(b.session.tabs.count == 10 && b.page == nil)
    click(615, 70)
    verify(b.session.tabs.count == 9 && b.page === original)
    key("s", 1, [.command, .control])
    geometry(.compact)
    for y: CGFloat in [28, 16, 39] {
      click(628, y)
      verify(b.paletteVisible && b.window!.isMovable)
      key("\u{1b}", 53)
    }
    verify(b.window!.firstResponder !== b.editorView)
    click(664, 22)
    verify(b.paletteVisible && b.window!.isMovable)
    key("\u{1b}", 53)
    click(326, 22)
    verify(b.window!.firstResponder === b.editorView)
    key("\u{1b}", 53)
    verify(b.window!.firstResponder !== b.editorView)
    inspect("document.querySelector('textarea').value==='Persistent draft'")
    print("PASS overflow, pointer tab selection, new, close and compact tab search")
    let other = Browser(ephemeral: true)
    verify(other.session.tabs.count == 1 && other.isPrivate && other.store !== b.store)
    verify(other.pump(wait: 0))
    verify(other.surface.frame.minX == 8)
    other.performCommand("appearance", id: 0, value: "2")
    other.performCommand("layout", id: 0, value: "0")
    draw()
    verify(other.pump(wait: 0))
    verify(b.renderedDark == true && other.renderedDark == true)
    verify(other.surface.frame.minX == 238 && b.surface.frame.minX == 238)
    verify(b.session.tabs.count == 9 && !other.library.available && other.pages.isEmpty)
    other.shutdown()
    style.reset()
    draw()
    verify(b.renderedDark == false && b.page === original)
    print("PASS shared appearance, independent windows and private data separation")
    b.shutdown()
    app.browser = nil
  }
}
