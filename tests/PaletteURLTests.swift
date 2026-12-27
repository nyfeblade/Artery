import AppKit
import WebKit

@MainActor
enum PaletteURLTests {
  static func run(_ base: String) {
    verify(base.hasPrefix("http://127.0.0.1:"))
    let app = Application.shared
    let b = Browser(ephemeral: true)
    app.browser = b
    NSApp.delegate = app
    app.menus()
    defer {
      b.shutdown()
      app.browser = nil
    }
    func draw(_ count: Int = 1) {
      for _ in 0..<count { autoreleasepool { verify(b.pump(wait: 0)) } }
    }
    func until(_ label: String, _ predicate: () -> Bool) {
      let start = Bench.now()
      while !predicate() {
        if Bench.now() - start > 5000 {
          print("FAIL", label)
          exit(1)
        }
        verify(b.pump(wait: 4))
      }
    }
    func loaded(_ title: String) {
      until(title) { b.page?.title == title && b.page?.busy == false }
      draw(2)
    }
    func checkPage(_ script: String) {
      var result: Bool?
      (b.page as! WebPage).web.evaluateJavaScript(script) { value, _ in
        result = value as? Bool ?? false
      }
      until("page callback") { result != nil }
      if result != true {
        print("FAIL", script)
        exit(1)
      }
    }
    func palette() { b.simulate("k", code: 40, mods: .command) }
    func type(_ value: String) { for ch in value { b.simulate(String(ch), code: 0) } }
    func enter() { b.simulate("\r", code: 36) }
    func escape() { b.simulate("\u{1b}", code: 53) }

    draw(4)
    palette()
    draw()
    verify(b.paletteVisible && b.window?.firstResponder === b.editorView)
    type("example.com/docs")
    draw(3)
    verify(b.pages.isEmpty && b.paletteVisible)
    b.captureUI("PaletteURL")
    escape()
    draw(2)
    verify(!b.paletteVisible && b.pages.isEmpty)
    print("PASS first tick opens ⌘K and previewing a domain creates no page")

    // Opening the palette hides the new-tab field. Escape must restore
    // both its contents and focus so the draft can be completed.
    type(base)
    draw(3)
    palette()
    type("example.com")
    escape()
    draw(3)
    verify(!b.paletteVisible && b.pages.isEmpty)
    type("page/8")
    enter()
    draw(3)
    loaded("Fixture 8")
    verify(b.page?.url?.absoluteString == base + "page/8")
    b.newTab()
    draw(3)
    b.close(b.session.tabs[0].id)
    draw(3)
    verify(b.page == nil && b.session.tabs.count == 1)
    print("PASS Escape returns to the partially typed new-tab address")

    let loopback = String(base.dropFirst("http://".count))
    palette()
    type(loopback + "live/7")
    enter()
    draw(4)
    loaded("Workspace 7")
    verify(!b.paletteVisible && b.page?.url?.absoluteString == base + "live/7")
    print("PASS ⌘K from a blank tab handles a bare loopback host and port")

    let first = b.page!
    checkPage(
      """
      editor.focus()
      window.pageKeys = 0
      document.addEventListener('keydown', event => {
        if (!event.metaKey) window.pageKeys++
      })
      document.activeElement === editor
      """)
    palette()
    type("abc")
    draw(3)
    verify(b.paletteVisible)
    escape()
    draw(3)
    checkPage("window.pageKeys === 0 && editor.value === ''")
    print("PASS fast ⌘K typing stays out of the page, Escape preserves the draft")

    let address = base + "second?q=a%20b&n=2#section"
    palette()
    type(address)
    enter()
    draw(4)
    loaded("Page Two")
    verify(b.page === first && b.page?.url?.absoluteString == address)
    verify(!b.paletteVisible && b.session.tabs.count == 1)
    print("PASS queued ⌘K, URL and Return navigate the same tab with query and fragment")

    palette()
    draw()
    for ch in loopback + "page/21" {
      type(String(ch))
      draw()
    }
    palette()
    draw(2)
    b.simulate("\u{f701}", code: 125)
    enter()
    draw(3)
    loaded("Fixture 21")
    verify(b.session.tabs.count == 2 && b.page !== first && first.url?.absoluteString == address)
    print("PASS URL actions open a new tab and preserve the original page")

    let second = b.page!
    palette()
    type(loopback + "page/21")
    enter()
    draw(3)
    loaded("Fixture 21")
    verify(!b.paletteVisible && b.session.tabs.count == 2 && b.page === second)
    palette()
    type("javascript:alert(1)")
    enter()
    draw(3)
    verify(b.paletteVisible && b.page === second && b.page?.title == "Fixture 21")
    escape()
    draw(2)
    verify(!b.paletteVisible && !b.library.available)
    print("PASS invalid scheme stays local and private browsing keeps the library off")

    // Several input batches must survive one burst without losing the suffix.
    let long = base + "second?q=" + String(repeating: "a", count: 162) + "#end"
    palette()
    type(long)
    enter()
    draw(7)
    loaded("Page Two")
    verify(b.page === second && b.page?.url?.absoluteString == long)
    print("PASS long queued URL preserved through the final fragment")
  }
}
