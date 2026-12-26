import AppKit
import WebKit

/// Check the real wait path. A long fallback deadline must never delay
/// typed shortcuts or a WebKit update by a whole polling interval.
@MainActor
enum Wake {
  static func run(_ base: String) async throws {
    verify(base.hasPrefix("http://127.0.0.1:"))
    let browser = Browser(ephemeral: true)
    Application.shared.browser = browser
    browser.navigate(base + "page/1")
    let began = Bench.now()
    while browser.page?.title != "Fixture 1" || browser.page?.busy == true {
      verify(Bench.now() - began < 8000)
      try await Task.sleep(nanoseconds: 10_000_000)
    }
    let page = browser.page as! WebPage
    var delays = [Double]()
    for i in 1...3 {
      try await Task.sleep(nanoseconds: 770_000_000)
      var received = false
      let start = Bench.now()
      // Escape restores native focus when the host consumes the outbox,
      // after the Blood tick. Observe completion of the entire iteration.
      browser.onPumpFinished = {
        let ready =
          i == 1
          ? browser.paletteVisible
          : (i == 2
            ? !browser.paletteVisible : browser.window?.title.hasPrefix("Updated —") == true)
        if !received && ready {
          delays.append(Bench.now() - start)
          received = true
        }
      }
      switch i {
      case 1: browser.simulate("k", code: 40, mods: .command)
      case 2: browser.simulate("\u{1b}", code: 53)
      default: _ = try await page.web.evaluateJavaScript("document.title = 'Updated'")
      }
      while !received {
        if Bench.now() - start > 2000 {
          print("No update for idle test", i)
          exit(1)
        }
        try await Task.sleep(nanoseconds: 5_000_000)
      }
      browser.onPumpFinished = nil
    }
    print("Idle wake, ⌘K / Escape / WebKit title (ms)", delays.map { String(format: "%.2f", $0) })
    verify(delays.count == 3 && delays.allSatisfy { $0 < 250 })
    verify(
      browser.page === page && !browser.paletteVisible
        && browser.window?.firstResponder !== browser.editorView)
    print("PASS key events and WebKit callbacks interrupt idle waiting")
    exit(0)
  }
}
