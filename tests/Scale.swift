import AppKit

/// Measure sidebar and command work with 100 or 1,000 restored records,
/// 1,000 or 10,000 saved pages, and 512 history items. Only three live web views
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
    let large = ProcessInfo.processInfo.environment["ARTERY_LARGE_LIBRARY"] == "1"
    let scratch = URL(fileURLWithPath: ".build", isDirectory: true).appending(
      path: UUID().uuidString)
    let file = large ? scratch.appending(path: "window-v1.json") : nil
    defer { if large { try? FileManager.default.removeItem(at: scratch) } }
    let b = Browser(ephemeral: false, file: file, initial: records.archive())
    let app = Application.shared
    app.browser = b
    NSApp.delegate = app
    app.menus()
    func links(_ n: Int, kind: String) -> [[String: String]] {
      (1...n).map { ["title": "\(kind) document \($0)", "url": base + "\(kind)/\($0)"] }
    }
    let saved = large ? 10_000 : 1000
    let library: [String: Any] = [
      "version": 1, "saved": large ? [] : links(saved, kind: "saved"),
      "history": links(512, kind: "history"),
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
    if large {
      var html = "<!DOCTYPE NETSCAPE-Bookmark-file-1><DL><p><DT><H3>Archive</H3><DL><p>"
      for folder in 1...100 {
        let label = folder == 100 ? "Orchard notes" : "Reading group \(folder)"
        html += "<DT><H3>\(label)</H3><DL><p>"
        for row in 1...100 {
          let i = (folder - 1) * 100 + row
          html += "<DT><A HREF=\"\(base)page/\(i+1000)\">Saved article \(i)</A>\n"
        }
        html += "</DL><p>"
      }
      html += "<DT><A HREF=\"\(base)page/11001\">Extra</A></DL><p></DL><p>"
      let parsed = try BookmarkHTML.parse(Data(html.utf8))
      verify(parsed.links.count == saved + 1)
      let input = try JSONEncoder().encode(parsed)
      let begin = Bench.now()
      verify(b.library.review(input, undo: false))
      b.requestPalette(13)
      tick(3)
      let reviewMs = Bench.now() - begin
      key("\t", 48)
      let apply = Bench.now()
      key("\r", 36)
      let applyMs = Bench.now() - apply
      verify(b.library.canUndoImport && b.library.bookmarkCount == UInt64(saved))
      verify(b.library.contains(URL(string: base + "page/11000")!))
      verify(!b.library.contains(URL(string: base + "page/11001")!))
      verify(b.pages.count == 1 && !b.paletteVisible)
      print(
        String(
          format:
            "PASS 10,001 inputs, 10,000 saved, one excluded by limit. Review %.2f ms, confirm %.2f ms",
          reviewMs, applyMs))
    }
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
    print("PASS", count, "restored tabs,", saved, "saved pages, 60 jumps and filtered selection")
    summarize("Jump + Blood tick", jumps)
    summarize("Open", opens)
    summarize("Key", keys)
    summarize("Jump CPU", jumpCPU)
    summarize("Open CPU", openCPU)
    summarize("Key CPU", keyCPU)
    let result: [String: Any] = [
      "tabs": count, "liveAtTiming": 3, "history": 512, "saved": saved, "jumpAndTickMs": jumps,
      "openMs": opens, "keyMs": keys,
      "jumpThreadCpuMs": jumpCPU, "openThreadCpuMs": openCPU, "keyThreadCpuMs": keyCPU,
    ]
    let suffix = large ? "-large" : ""
    try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
      .write(to: URL(fileURLWithPath: ".build/scale-\(count)\(suffix).json"))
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
      b.click(x: 86, y: 154)
      tick(3)
      verify(b.session.active == 1)
      print("PASS pointer targets after scrolling to the end and moving a pinned tab")
    }
    if large {
      key("b", 11, [.command, .option])
      verify(b.paletteVisible)
      for ch in "orchard notes" { key(String(ch)) }
      key("\r", 36)
      let start = Bench.now()
      while b.page?.title != "Fixture 11000" || b.page?.busy != false {
        verify(Bench.now() - start < 5000)
        verify(b.pump(wait: 4))
      }
      print("PASS Saved Pages found bookmark 10,000 by folder path")
    }
    b.shutdown()
    app.browser = nil
  }
}
