import AppKit
import WebKit

/// Synthetic decisions and state changes only. No hardware request.
@MainActor
enum MediaTests {
  static func run(_ base: String) {
    verify(base.hasPrefix("http://127.0.0.1:"))
    let b = Browser(ephemeral: true)
    let app = Application.shared
    app.browser = b
    NSApp.delegate = app
    app.menus()
    defer {
      b.shutdown()
      app.browser = nil
    }
    func draw(_ count: Int = 3) {
      for _ in 0..<count { autoreleasepool { verify(b.pump(wait: 0)) } }
    }
    func until(_ label: String, _ done: () -> Bool) {
      let start = Bench.now()
      while !done() {
        if Bench.now() - start > 6000 {
          print("FAIL", label)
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
    verify(MediaOrigin(URL(string: "http://example.test/")) == nil)
    verify(MediaOrigin(URL(string: "https://user:password@example.test/")) == nil)
    verify(
      MediaOrigin(URL(string: "https://example.test:443/?q=private"))?.label
        == "https://example.test")
    verify(
      MediaOrigin(URL(string: "https://example.test:444/"))?.label == "https://example.test:444")
    draw()
    b.navigate(base + "page/1")
    until("initial document") { b.page?.title == "Fixture 1" && b.page?.busy == false }
    let first = b.session.active
    let p = b.page as! WebPage
    var stops = 0
    p.capture.stopFixture = { [weak p] in
      stops += 1
      p?.capture.observe(camera: .none, microphone: .none)
    }
    let origin = MediaOrigin(p.url)!
    verify(origin == p.capture.origin)
    var replies = [WKPermissionDecision]()
    func ask(main: Bool = true, other: Bool = false, devices: Devices = .both) {
      b.media.ask(
        page: p, origin: origin,
        frameOrigin: other ? MediaOrigin(URL(string: "https://other.test/")) : origin,
        mainFrame: main, devices: devices
      ) { replies.append($0) }
    }
    func focus() {
      verify(b.window!.makeFirstResponder(p.view))
      draw()
    }
    focus()
    let long = MediaOrigin(
      scheme: "https", host: String(repeating: "w", count: 55) + ".example.test", port: 0)!
    b.media.ask(page: p, origin: long, frameOrigin: long, mainFrame: true, devices: .camera) {
      verify($0 == .deny)
    }
    ask(main: false)
    ask(other: true)
    b.media.testForeground = false
    ask()
    b.media.testForeground = true
    ask(devices: [])
    verify(replies == [.deny, .deny, .deny, .deny] && b.media.ticket == nil)
    replies.removeAll()
    ask()
    let ticket = b.media.ticket!
    ask()
    draw()
    verify(b.paletteVisible && replies == [.deny] && !b.media.ready)
    b.media.decide(ticket, allow: true)
    verify(b.media.ticket == ticket && replies.count == 1)
    until("armed prompt") { b.media.ready }
    b.captureUI("ArteryPermission")
    key("\r", 36)
    verify(!b.paletteVisible && replies == [.deny, .deny] && p.capture.blocked)
    focus()
    ask()
    verify(b.media.ticket == nil && replies == [.deny, .deny, .deny])
    print(
      "PASS synthetic media requests reject frames, stale origins, duplicate requests, early approval and Return by default"
    )
    func reload() {
      let revision = p.revision
      p.reload()
      until("new document") { p.revision > revision && !p.busy && p.capture.origin == origin }
      focus()
    }
    reload()
    replies.removeAll()
    ask()
    until("ready after reload") { b.media.ready }
    b.media.decide(ticket, allow: true)
    verify(replies.isEmpty)
    key("\t", 48)
    key("\r", 36)
    verify(replies == [.grant] && p.capture.granted == .both && !b.paletteVisible)
    p.capture.observe(camera: .active, microphone: .muted)
    draw()
    verify(b.media.uses[first]?.devices == 3 && b.media.uses[first]?.muted == 2)
    b.newTab()
    draw()
    verify(b.page == nil && b.media.uses.count == 1)
    p.capture.observe(camera: .muted, microphone: .active)
    draw()
    b.click(x: b.root.bounds.width - 24, y: 22)
    draw()
    verify(b.paletteVisible && b.media.uses[first]?.muted == 1)
    b.captureUI("ArteryDevices")
    key("\r", 36)
    verify(stops == 1 && b.media.uses.isEmpty && p.capture.blocked)
    key("\u{1b}", 53)
    b.switchTo(first)
    draw()
    verify(p.capture.granted.isEmpty)
    print(
      "PASS simulated grant, live and muted indicators, background review and stop without hardware access"
    )

    reload()
    replies.removeAll()
    ask(devices: .microphone)
    draw()
    let stale = b.media.ticket!
    b.newTab()
    draw()
    b.media.decide(stale, allow: true)
    verify(replies == [.deny] && b.media.ticket == nil && !b.paletteVisible)
    b.switchTo(first)
    draw()
    focus()
    ask()
    draw()
    key("l", 37, .command)
    verify(replies == [.deny, .deny] && !b.paletteVisible)
    key("\u{1b}", 53)
    focus()
    ask()
    draw()
    reload()
    verify(replies.count == 3 && replies.last == .deny && !b.paletteVisible)
    ask()
    draw()
    b.close(first)
    draw()
    verify(
      replies == [.deny, .deny, .deny, .deny] && b.media.ticket == nil && b.media.uses.isEmpty)
    print("PASS pending camera and microphone decisions expire on switch, ⌘L, reload and close")
  }
}
