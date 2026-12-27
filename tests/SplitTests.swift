import AppKit
import WebKit

@MainActor
enum SplitTests {
  static func run(_ base: String) {
    verify(base.hasPrefix("http://127.0.0.1:"))
    let app = Application.shared
    let seed = Session(file: nil)
    let alt = base.replacingOccurrences(of: "127.0.0.1", with: "localhost")
    let initial = [
      ("Nightfall", base + "toolbar/1"), ("Research", base + "page/3"),
      ("Daybreak", alt + "toolbar/2"), ("Reading list", base + "page/4"),
    ]
    for (i, row) in initial.enumerated() {
      let id = i == 0 ? seed.active : seed.open()
      verify(seed.update(id, url: URL(string: row.1)!, title: row.0))
    }
    seed.select(1)
    let b = Browser(ephemeral: false, initial: seed.archive())
    app.browser = b
    NSApp.delegate = app
    app.menus()
    let style = AppearancePreferences.shared
    style.chooseMode(1)
    let window = b.window!
    window.setContentSize(NSSize(width: 1440, height: 830))
    defer {
      b.shutdown()
      app.browser = nil
      UserDefaults.standard.removePersistentDomain(forName: AppearancePreferences.testSuite)
    }
    func draw(_ n: Int = 3) {
      for _ in 0..<n { autoreleasepool { verify(b.pump(wait: 0)) } }
    }
    func until(_ message: String, _ ready: () -> Bool) {
      let start = Bench.now()
      while !ready() {
        if Bench.now() - start > 6000 {
          print(
            "FAIL", message, "active", b.session.active, "other", b.companionID,
            "palette", b.paletteVisible)
          exit(1)
        }
        verify(b.pump(wait: 4))
      }
      draw()
    }
    func key(_ text: String, _ code: UInt16, _ mods: NSEvent.ModifierFlags = []) {
      b.simulate(text, code: code, mods: mods)
      draw()
    }
    func type(_ text: String) {
      for c in text { b.simulate(String(c), code: 0) }
      draw(text.count / 5 + 4)
    }
    func enter() { key("\r", 36) }
    func escape() { key("\u{1b}", 53) }
    func command(_ text: String) {
      key("k", 40, .command)
      verify(b.paletteVisible)
      type(text)
      enter()
    }
    func js(_ p: WebPage, _ script: String) {
      var ok: Bool?
      p.web.evaluateJavaScript(script) { value, _ in ok = value as? Bool ?? false }
      until("local page script") { ok != nil }
      verify(ok == true)
    }
    func geometry(_ left: WebPage, _ right: WebPage) {
      let surface = b.surface
      verify(surface.left === left.view && surface.right === right.view)
      verify(left.view.superview === surface && right.view.superview === surface)
      let a = left.view.frame
      let mid = surface.divider.frame
      let c = right.view.frame
      verify(
        a.minX == 0 && a.maxX == mid.minX && c.minX == mid.maxX && c.maxX == surface.bounds.width)
      verify(a.width >= 232 && c.width >= 232 && mid.width == 6)
      verify(a.height == surface.bounds.height && c.height == a.height)
      let mode = UInt64(style.layout.rawValue)
      verify(surface.frame.minX == CGFloat(artery_left(mode)))
      verify(a.height == b.root.bounds.height - CGFloat(artery_top(mode)))
    }
    func snapshot(_ p: WebPage) -> NSImage {
      verify(p.url?.host() == "127.0.0.1" || p.url?.host() == "localhost")
      var image: NSImage?
      p.web.takeSnapshot(with: nil) { result, error in
        verify(error == nil)
        image = result
      }
      until("page snapshot") { image != nil }
      return image!
    }
    func preview(_ name: String, _ a: WebPage, _ c: WebPage) {
      geometry(a, c)
      let first = snapshot(a)
      let second = snapshot(c)
      let grip = b.surface.divider
      let rep = grip.bitmapImageRepForCachingDisplay(in: grip.bounds)!
      grip.cacheDisplay(in: grip.bounds, to: rep)
      let divider = NSImage(size: grip.bounds.size)
      divider.addRepresentation(rep)
      let bitmap = b.captureLocalPage(
        name, frame: a.view.convert(a.view.bounds, to: b.root),
        snapshot: first, companion: (c.view.convert(c.view.bounds, to: b.root), second),
        divider: divider)
      let scale = window.backingScaleFactor
      let data = bitmap.data!.assumingMemoryBound(to: UInt8.self)
      for (page, color) in [(a, 0x13141b), (c, 0xf6f1e7)] {
        let site = page.view.convert(page.view.bounds, to: b.root)
        for x in [site.minX + 2, site.maxX - 2] {
          let y = 4 * Int(scale)
          let i = (y * bitmap.width + Int(x * scale)) * 4
          verify(Int(data[i]) * 65536 + Int(data[i + 1]) * 256 + Int(data[i + 2]) == color)
        }
      }
    }

    until("initial page") { b.page?.toolbarTint == 0x213141b && b.page?.busy == false }
    let a = b.page as! WebPage
    let install = """
      (()=>{ const box = document.createElement('input'); box.id = 'draft';
        box.style='position:fixed;bottom:12px;left:30px;opacity:0.001';
        document.body.append(box); window.clicks=0;
        document.addEventListener('click',()=>window.clicks++); return true })()
      """
    js(a, install)
    js(a, "(draft.value='left draft')==='left draft'")
    command("split view")
    verify(b.paletteVisible && b.pages.count == 1)
    type("daybreak")
    escape()
    verify(b.paletteVisible && b.pages.count == 1)
    enter()
    verify(b.paletteVisible)
    type("daybreak")
    enter()
    until("side by side") {
      b.session.active == 3 && b.companionID == 1 && b.page?.toolbarTint == 0x1f6f1e7
        && b.page?.busy == false
    }
    let c = b.page as! WebPage
    verify(b.pages.count == 2 && b.session.tabs.count == 4)
    js(c, install)
    js(c, "(draft.value='right draft')==='right draft'")
    preview("ArterySplit", a, c)
    js(a, "document.querySelector('meta[name=theme-color]').content='#dc1f3a';true")
    until("inactive pane theme") { a.toolbarTint & 0xffffff == 0xdc1f3a }
    let changed = b.captureUI("ArterySplitChanged")!
    verify(b.session.active == 3 && changed.width > 0)
    js(a, "document.querySelector('meta[name=theme-color]').content='#13141b';true")
    until("restore pane theme") { a.toolbarTint == 0x213141b }
    print("PASS ⌘K split picker, nested Escape, two loaded pages and two aligned site colors")

    b.click(x: 430, y: 330)
    draw()
    verify(b.session.active == 1 && b.page === a && window.firstResponder === a.view)
    js(a, "window.clicks===1")
    js(c, "window.clicks===0")
    b.zoomIn()
    verify(a.zoom > 1 && c.zoom == 1)
    b.resetZoom()
    key("\\", 42, [.option, .command])
    verify(b.session.active == 3 && window.firstResponder === c.view)
    b.click(x: 408, y: 22)
    draw()
    verify(b.session.active == 1 && window.firstResponder === b.editorView)
    escape()
    verify(window.firstResponder === a.view)
    key("l", 37, .command)
    verify(window.firstResponder === b.editorView)
    escape()
    geometry(a, c)
    print(
      "PASS pane click reached its page once, focused zoom, ⌥⌘\\ and address editing on both headers"
    )

    func drag(_ change: CGFloat, count: Int = 1) {
      let grip = b.surface.divider
      let point = grip.convert(NSPoint(x: 3, y: 100), to: nil)
      for kind in [NSEvent.EventType.leftMouseDown, .leftMouseDragged, .leftMouseUp] {
        let location = NSPoint(x: point.x + (kind == .leftMouseDown ? 0 : change), y: point.y)
        let event = NSEvent.mouseEvent(
          with: kind, location: location, modifierFlags: [],
          timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
          context: nil, eventNumber: 1, clickCount: count, pressure: 1)!
        NSApp.postEvent(event, atStart: false)
      }
      draw(5)
    }
    let before = a.view.frame.width
    drag(124)
    verify(abs(a.view.frame.width - before - 124) <= 1)
    preview("ArterySplitWide", a, c)
    drag(0, count: 2)
    verify(a.view.frame.width == before)
    command("widen current")
    verify(a.view.frame.width > before)
    command("swap panes")
    geometry(c, a)
    verify(b.session.active == 1 && a.view.frame.width > before)
    let preferred = b.surface.share
    window.setContentSize(NSSize(width: 720, height: 440))
    for layout in [0, 1, 2] {
      style.chooseLayout(layout)
      draw(6)
      geometry(c, a)
      verify(b.surface.share == preferred)
      key("l", 37, .command)
      verify(window.firstResponder === b.editorView)
      escape()
      verify(window.firstResponder === a.view)
    }
    style.chooseLayout(0)
    window.setContentSize(NSSize(width: 1440, height: 830))
    draw()
    verify(a.view.frame.width > before)
    print(
      "PASS real divider drag, equal reset, keyboard resize, swap and all layouts at minimum size")

    b.pinTab()
    b.switchTo(2)
    until("park pair") { b.page?.busy == false && b.page?.title == "Fixture 3" }
    verify(!b.surface.paired && b.page?.view.frame == b.surface.bounds)
    verify(a.view.superview == nil && c.view.superview == nil)
    b.switchTo(3)
    draw()
    geometry(c, a)
    js(a, "draft.value==='left draft'")
    js(c, "draft.value==='right draft'")
    verify(b.surface.share == preferred)
    key("\\", 42, .command)
    verify(!b.surface.paired && c.view.frame == b.surface.bounds && a.view.superview == nil)
    verify(b.session.tabs.count == 4)
    key("\\", 42, .command)
    verify(b.paletteVisible)
    type("nightfall")
    enter()
    geometry(c, a)
    key("w", 13, .command)
    verify(b.session.active == 3 && b.companionID == 0 && c.view.frame == b.surface.bounds)
    js(c, "draft.value==='right draft'")
    print(
      "PASS pin, leave, resume and separate without reloading or losing drafts, close to the surviving tab"
    )

    key("\\", 42, .command)
    type(base + "page/9?query=example#anchor")
    enter()
    until("new URL") { b.page?.title == "Fixture 9" && b.page?.busy == false }
    verify(b.companionID == 3 && b.page?.url?.fragment == "anchor")
    verify(b.page?.url?.query == "query=example")
    let page9 = b.page as! WebPage
    geometry(c, page9)
    key("l", 37, .command)
    type(base + "page/8")
    enter()
    until("independent navigation") { page9.title == "Fixture 8" && !page9.busy }
    b.back()
    until("independent back") { page9.title == "Fixture 9" && !page9.busy }
    js(c, "draft.value==='right draft'")
    b.close(3)
    draw()
    verify(!b.surface.paired && page9.view.frame == b.surface.bounds)
    print(
      "PASS URL entered directly into Split View, per-pane navigation, Back and background close")

    // The alternative action path must resolve the matched ID even after a pin.
    key("k", 40, .command)
    type("reading list")
    key("k", 40, .command)
    for _ in 0..<3 { key("\u{f701}", 125) }
    enter()
    until("secondary action") {
      b.session.active == 4 && b.page?.title == "Fixture 4" && b.page?.busy == false
    }
    let page4 = b.page as! WebPage
    geometry(page9, page4)
    key("k", 40, .command)
    verify(b.paletteVisible)
    b.swapPanes()
    draw()
    verify(b.paletteVisible && window.firstResponder === b.editorView)
    escape()
    verify(window.firstResponder === page4.view)
    geometry(page4, page9)
    b.click(x: b.root.bounds.width - 22, y: 22)
    draw()
    verify(!b.surface.paired && b.session.active == 4 && b.page === page4)
    let restored = Session(file: nil, initial: b.session.archive())
    verify(artery_split_other(restored.handle) == 0 && restored.tabs.count == b.session.tabs.count)
    print(
      "PASS pairing through tab actions, preserving overlay focus and exiting without closing either tab"
    )

    let many = Session(file: nil)
    for i in 1...1000 {
      let id = i == 1 ? many.active : many.open(background: true)
      let title = "Article \(i)"
      verify(many.update(id, url: URL(string: base + "page/\(i)")!, title: title))
    }
    let scratch = Browser(ephemeral: true, initial: many.archive())
    defer { scratch.shutdown() }
    func scratchDraw(_ n: Int = 4) {
      for _ in 0..<n { verify(scratch.pump(wait: 0)) }
    }
    func scratchReady(_ target: String) {
      let start = Bench.now()
      while scratch.page?.title != target || scratch.page?.busy != false {
        verify(Bench.now() - start < 8000)
        verify(scratch.pump(wait: 5))
      }
      scratchDraw()
    }
    scratchReady("Fixture 1")
    let first = scratch.page as! WebPage
    verify(!scratch.library.available && scratch.store !== b.store && scratch.pages.count == 1)
    scratch.simulate("\\", code: 42, mods: .command)
    scratchDraw()
    verify(scratch.paletteVisible)
    for c in "article 1000" { scratch.simulate(String(c), code: 0) }
    scratch.simulate("\r", code: 36)
    scratchDraw(8)
    scratchReady("Fixture 1000")
    verify(scratch.session.active == 1000 && scratch.pages.count == 2 && scratch.companionID == 1)
    verify(scratch.surface.left === first.view && scratch.surface.right === scratch.page?.view)
    verify(!b.surface.paired && b.session.active == 4)
    scratch.closeTab()
    scratchDraw()
    verify(scratch.page === first && first.view.frame == scratch.surface.bounds)
    print(
      "PASS private split finds tab 1,000, loads only two views and keeps the regular window separate"
    )
  }
}
