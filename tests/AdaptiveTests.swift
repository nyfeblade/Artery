import AppKit
import WebKit

@MainActor
enum AdaptiveTests {
  static func run(_ base: String) {
    verify(base.hasPrefix("http://127.0.0.1:"))
    let app = Application.shared
    let seed = Session(file: nil)
    for i in 1...6 {
      let id = i == 1 ? seed.active : seed.open()
      verify(seed.update(id, url: URL(string: base + "toolbar/\(i)")!, title: "Pin \(i)"))
      seed.pin(id)
    }
    for (i, title) in ["Reading list", "Studio notes", "Design research", "Reference library"]
      .enumerated()
    {
      let id = seed.open()
      verify(seed.update(id, url: URL(string: base + "page/\(i+1)")!, title: title))
    }
    seed.select(1)
    let b = Browser(ephemeral: false, initial: seed.archive())
    app.browser = b
    NSApp.delegate = app
    app.menus()
    let style = AppearancePreferences.shared
    style.chooseMode(1)
    defer {
      b.shutdown()
      app.browser = nil
      UserDefaults.standard.removePersistentDomain(forName: AppearancePreferences.testSuite)
    }
    func draw(_ count: Int = 3) {
      for _ in 0..<count { autoreleasepool { verify(b.pump(wait: 0)) } }
    }
    func until(_ name: String, _ done: () -> Bool) {
      let start = Bench.now()
      while !done() {
        if Bench.now() - start > 5500 {
          print(
            "FAIL", name, "active", b.session.active, "tint",
            String(b.page?.toolbarTint ?? 0, radix: 16), "images", b.pinIcons.visible)
          exit(1)
        }
        verify(b.pump(wait: 5))
      }
      draw()
    }
    func click(_ x: CGFloat, _ y: CGFloat) {
      b.click(x: x, y: y)
      draw()
    }
    func key(_ text: String, _ code: UInt16, _ mods: NSEvent.ModifierFlags = []) {
      b.simulate(text, code: code, mods: mods)
      draw()
    }
    func tile(_ i: Int) {
      click(CGFloat(45 + 74 * ((i - 1) % 3)), CGFloat(66 + 50 * ((i - 1) / 3)))
      let tint: UInt64 = i % 2 == 0 ? 0x1f6f1e7 : 0x213141b
      until("tile \(i)") {
        b.session.active == UInt64(i) && b.page?.busy == false && b.page?.toolbarTint == tint
      }
    }
    // The Metal view and the WebKit surface are siblings. Capture just the
    // disposable fixture in its exact surface rectangle, never the desktop.
    func preview(_ name: String, _ rgb: UInt64) {
      let p = b.page as! WebPage
      verify(p.url?.absoluteString.hasPrefix(base + "toolbar/") == true)
      let frame = b.surface.frame
      verify(frame.minX == 238 && frame.width == b.root.bounds.width - 238)
      verify(frame.height == b.root.bounds.height - 44 && p.view.frame == b.surface.bounds)
      var snap: NSImage?
      p.web.takeSnapshot(with: nil) { image, error in
        verify(error == nil)
        snap = image
      }
      until("page snapshot") { snap != nil }
      let chrome = b.captureUI(name, plainAddress: true)!
      let url = URL(fileURLWithPath: ".build/\(name).png")
      let scale = b.window!.backingScaleFactor
      let page = snap!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
      let output = CGContext(
        data: nil, width: chrome.width, height: chrome.height,
        bitsPerComponent: 8, bytesPerRow: chrome.width * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
          | CGBitmapInfo.byteOrder32Big.rawValue)!
      output.scaleBy(x: scale, y: scale)
      output.draw(chrome, in: b.root.bounds)
      output.draw(page, in: NSRect(x: frame.minX, y: 0, width: frame.width, height: frame.height))
      let samples = output.data!.assumingMemoryBound(to: UInt8.self)
      let x = Int((b.root.bounds.width - 68) * scale)
      for y in 0..<Int(48 * scale) {
        let offset = (y * chrome.width + x) * 4
        let color =
          (UInt64(samples[offset]) << 16) | (UInt64(samples[offset + 1]) << 8)
          | UInt64(samples[offset + 2])
        if color != rgb {
          print("Color mismatch", y, String(color, radix: 16), String(rgb, radix: 16))
        }
        verify(color == rgb)
      }
      let rep = NSBitmapImageRep(cgImage: output.makeImage()!)
      try! rep.representation(using: .png, properties: [:])!.write(to: url)
    }

    verify(PageTint.encode(theme: .clear, background: nil) == 0)
    verify(PageTint.encode(theme: .black, background: .white) == 0x2000000)
    verify(PageTint.encode(theme: .white, background: .black) == 0x1ffffff)
    verify(PageTint.encode(theme: .clear, background: .black) == 0x2000000)
    until("initial site theme") { b.page?.toolbarTint == 0x213141b && b.page?.busy == false }
    verify(b.pages.count == 1)
    let first = b.page as! WebPage
    for i in 2...6 { tile(i) }
    tile(1)
    verify(b.page === first && b.pages.count == 6)
    until("six site icons") { b.pinIcons.visible.count == 6 }
    preview("ArteryToolbar", 0x13141b)
    tile(2)
    style.chooseMode(2)
    draw()
    preview("ArteryToolbarLight", 0xf6f1e7)
    print(
      "PASS six clickable pin icons, lazy restore, dark theme and light CSS fallback with opposite sidebar colors"
    )
    tile(1)
    first.web.evaluateJavaScript(
      "document.querySelector('meta').nextElementSibling.content='#dc1f3a'"
    ) { _, error in verify(error == nil) }
    until("live color") { first.toolbarTint == 0x2dc1f3a }
    b.captureUI("ArteryToolbarChanged", plainAddress: true)
    click(410, 22)
    verify(b.window?.firstResponder === b.editorView)
    key("\u{1b}", 53)
    verify(b.window?.firstResponder !== b.editorView)
    key("l", 37, .command)
    for c in base + "page/9" { b.simulate(String(c), code: 0) }
    key("\r", 36)
    until("address submit") { b.page?.title == "Fixture 9" && b.page?.busy == false }
    verify(!b.pinIcons.visible.contains(1))
    click(262, 22)
    until("back") { first.title.hasPrefix("Nightfall") && !first.busy }
    click(293, 22)
    until("forward") { first.title == "Fixture 9" && !first.busy }
    let revision = first.revision
    click(324, 22)
    until("reload") { first.revision > revision && !first.busy }
    b.window!.setContentSize(NSSize(width: 720, height: 440))
    draw(6)
    click(72, 204)
    until("first regular tab") { b.page?.title == "Fixture 1" }
    b.pinTab()
    draw()
    verify(b.session.tabs[6].pinned)
    tile(3)
    click(70, 204)
    verify(b.session.active == 7)
    b.pinTab()
    tile(3)
    b.pinTab()
    draw()
    verify(!b.pinIcons.visible.contains(3))
    b.captureUI("ArteryToolbarNarrow")
    print(
      "PASS changing theme, click and ⌘L, back, forward, reload, unpin and seventh pin in a 720 × 440 window"
    )
  }
}
