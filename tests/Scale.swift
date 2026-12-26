import AppKit

/// Measure sidebar and command work with 100 or 1,000 restored records,
/// 1,000 saved pages, and 512 history items. Only three live web views
/// participate in the jump loop. See Live.swift for the loaded-page case.
@MainActor
enum Scale {
  static func run(_ base: String, _ count: Int) throws {
    verify(base.hasPrefix("http://127.0.0.1:") && (count == 100 || count == 1000))
    let records = Session(file: nil)
    for i in 1...count {
      let id = i == 1 ? records.active : records.open()
      verify(records.update(id, url: URL(string: base + "page/\(i)")!, title: "Project \(i)"))
    }
    let b = Browser(ephemeral: false, initial: records.archive())
    let app = Application.shared
    app.browser = b
    NSApp.delegate = app
    app.menus()
    func links(_ n: Int, kind: String) -> [[String: String]] {
      (1...n).map { ["title": "\(kind) document \($0)", "url": base + "\(kind)/\($0)"] }
    }
    let library: [String: Any] = [
      "version": 1, "saved": links(1000, kind: "saved"), "history": links(512, kind: "history"),
    ]
    let bytes = try JSONSerialization.data(withJSONObject: library)
    verify(
      bytes.withUnsafeBytes {
        artery_read_library(b.session.handle, $0.bindMemory(to: UInt8.self).baseAddress, $0.count)
      })
    func tick(_ n: Int = 1) {
      for _ in 0..<n { autoreleasepool { verify(b.pump(wait: 0)) } }
    }
    func ready(_ id: Int) {
      let start = Bench.now()
      while b.page?.title != "Fixture \(id)" || b.page?.busy == true {
        if Bench.now() - start > 8000 {
          print("Missing fixture", id)
          exit(1)
        }
        verify(b.pump(wait: 4))
      }
      tick(3)
    }
    func key(_ text: String, _ code: UInt16 = 0, _ mods: NSEvent.ModifierFlags = []) {
      b.simulate(text, code: code, mods: mods)
      tick(2)
    }
    ready(count)
    b.captureUI("Scale-End-\(count)")
    let targets = [1, count / 2, count]
    for id in targets {
      b.switchTo(UInt64(id))
      ready(id)
    }
    verify(b.pages.count == 3)
    func cpuMs() -> Double {
      Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)) / 1_000_000
    }
    var jumpCPU = [Double]()
    var openCPU = [Double]()
    var keyCPU = [Double]()
    var jumps = [Double]()
    for i in 0..<60 {
      let id = targets[i % targets.count]
      let t = Bench.now()
      let cpu = cpuMs()
      b.switchTo(UInt64(id))
      tick()
      jumps.append(Bench.now() - t)
      jumpCPU.append(cpuMs() - cpu)
      verify(b.session.active == UInt64(id) && b.page?.title == "Fixture \(id)")
    }
    var opens = [Double]()
    var keys = [Double]()
    let query = "project \(count-7)"
    for i in 0...12 {
      let t = Bench.now()
      let cpu = cpuMs()
      key("k", 40, .command)
      verify(b.paletteVisible && b.window?.firstResponder === b.editorView)
      opens.append(Bench.now() - t)
      openCPU.append(cpuMs() - cpu)
      for ch in query {
        let t = Bench.now()
        let cpu = cpuMs()
        key(String(ch))
        keys.append(Bench.now() - t)
        keyCPU.append(cpuMs() - cpu)
      }
      if i == 12 { key("\r", 36) } else { key("\u{1b}", 53) }
      verify(!b.paletteVisible)
    }
    verify(b.session.active == UInt64(count - 7))
    ready(count - 7)
    func summarize(_ name: String, _ values: [Double]) {
      let s = values.sorted()
      print(
        String(
          format: "%@ p50 %.2f, p95 %.2f, max %.2f ms", name, s[(s.count - 1) / 2],
          s[Int(ceil(0.95 * Double(s.count))) - 1], s.last!))
    }
    print("PASS", count, "restored tabs, full library, 60 jumps and filtered selection")
    summarize("Jump + Blood tick", jumps)
    summarize("Open", opens)
    summarize("Key", keys)
    summarize("Jump CPU", jumpCPU)
    summarize("Open CPU", openCPU)
    summarize("Key CPU", keyCPU)
    let result: [String: Any] = [
      "tabs": count, "liveAtTiming": 3, "history": 512, "saved": 1000, "jumpAndTickMs": jumps,
      "openMs": opens, "keyMs": keys,
      "jumpThreadCpuMs": jumpCPU, "openThreadCpuMs": openCPU, "keyThreadCpuMs": keyCPU,
    ]
    try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
      .write(to: URL(fileURLWithPath: ".build/scale-\(count).json"))
    if ProcessInfo.processInfo.environment["ARTERY_REFERENCE"] != "1" {
      b.switchTo(1)
      tick(3)
      b.switchTo(UInt64(count))
      tick(3)
      b.click(x: 86, y: b.root.bounds.height - 114)
      tick(3)
      verify(b.session.active == UInt64(count - 1))
      ready(count - 1)
      b.pinTab()
      tick(3)
      verify(b.session.tabs.first?.id == UInt64(count - 1))
      b.click(x: 86, y: 211)
      tick(3)
      verify(b.session.active == 1)
      print("PASS pointer targets after scrolling to the end and moving a pinned tab")
    }
    b.shutdown()
    app.browser = nil
  }
}
