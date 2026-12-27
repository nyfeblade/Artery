import AppKit
import WebKit

// Only the loopback fixture is instrumented. A draft and a DOM-only token
// detect refreshes. The second frame callback follows the edit in the page.
@MainActor
enum Live {
  static let retainHidden = ProcessInfo.processInfo.environment["ARTERY_RETAIN"] == "1"
  static func memoryPressure() -> Int32 {
    var level: Int32 = 0
    var size = MemoryLayout<Int32>.size
    sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0)
    return level
  }
  static func hostFootprint() -> Double {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(
      MemoryLayout.size(ofValue: info) / MemoryLayout<integer_t>.stride)
    let result = withUnsafeMutablePointer(to: &info) {
      $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
        task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
      }
    }
    return result == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : -1
  }
  static func run(base: String, count: Int) async throws {
    verify(base.hasPrefix("http://127.0.0.1:") && count >= 2 && count <= 100)
    let browser = Browser(ephemeral: true)
    Application.shared.browser = browser
    // WebKit suspends frame callbacks if every pixel is behind another window.
    // Leave a narrow strip visible without activating the app or taking input.
    if let window = browser.window, let screen = window.screen {
      let area = screen.visibleFrame
      window.setFrameOrigin(NSPoint(x: area.minX - window.frame.width + 60, y: area.minY))
      window.orderFrontRegardless()
    }
    let family = ProcessInfo.processInfo.environment["ARTERY_FAMILY"] == "1"
    let start = Bench.now()
    var load: [Double] = []
    var memory: [Double] = []
    for id in 1...count {
      guard memoryPressure() == 1 else {
        print("Stopped at", id - 1, "pages for memory pressure")
        exit(3)
      }
      let stamp = Bench.now()
      if id > 1 { browser.newTab() }
      browser.navigate(base + "live/\(id)")
      while browser.page?.title != "Workspace \(id)" || browser.page?.busy == true {
        if Bench.now() - stamp > 8000 {
          print("Timed out loading", id)
          exit(1)
        }
        try await Task.sleep(nanoseconds: 3_000_000)
      }
      guard let page = browser.page as? WebPage else { exit(1) }
      let text = try await page.web.evaluateJavaScript(
        """
        window.sessionMarker = \(id);
        document.querySelector('textarea').value = 'Draft \(id)';
        document.querySelector('h1').textContent
        """)
      verify(text as? String == "Workspace \(id)")
      load.append(Bench.now() - stamp)
      memory.append(hostFootprint())
      if id % 10 == 0 || id == count {
        print(
          "Loaded", id, "views in", Int(Bench.now() - start), "ms, host footprint",
          Int(memory.last!), "MiB")
        fflush(stdout)
      }
    }
    let throttle =
      (browser.page as! WebPage).web.configuration.preferences.inactiveSchedulingPolicy == .throttle
    print("Detached policy", throttle ? "throttle" : "suspend")
    func sample(_ phase: String) {
      print("FAMILY", phase)
      fflush(stdout)
    }
    if family {
      sample("loaded")
      for _ in 0..<10 {
        try await Task.sleep(nanoseconds: 1_000_000_000)
        if memoryPressure() != 1 {
          print("Stopped for memory pressure")
          exit(3)
        }
      }
      sample("settled")
      for _ in 0..<5 {
        try await Task.sleep(nanoseconds: 1_000_000_000)
        if memoryPressure() != 1 {
          print("Stopped for memory pressure")
          exit(3)
        }
      }
      sample("idle")
      try await Task.sleep(nanoseconds: 300_000_000)
    }
    let js = """
      const entered = performance.now();
      const draft = document.querySelector('textarea');
      if (window.sessionMarker !== id || draft.value !== 'Draft ' + id) { return -1; }
      draft.focus();
      draft.value += '.';
      draft.dispatchEvent(new Event('input', {bubbles:true}));
      const ok = document.querySelector('output').textContent === draft.value;
      draft.value = draft.value.slice(0,-1);
      const edited = performance.now();
      await new Promise(resolve => requestAnimationFrame(resolve));
      const first = performance.now();
      await new Promise(resolve => requestAnimationFrame(resolve));
      const second = performance.now();
      return ok && document.visibilityState === 'visible' && document.activeElement === draft ? [id, first - entered, second - first, edited - entered, window.backgroundPulses || 0] : [-2];
      """
    if ProcessInfo.processInfo.environment["ARTERY_LIVE_PALETTE"] == "1" {
      try await commands(browser, count: count, pageCheck: js)
      exit(0)
    }
    var samples = [Double]()
    var firstFrame = [Double]()
    var edit = [Double]()
    var callback = [Double]()
    var secondFrame = [Double]()
    var host = [Double]()
    var order = [Int]()
    var chrome = [Double]()
    var pulses = [Int]()
    for i in 0..<100 {
      guard memoryPressure() == 1 else {
        print("Stopped for memory pressure")
        exit(3)
      }
      let id = (i * 37 % count) + 1
      let before = Bench.now()
      browser.onChromeTick = { current in
        if current == UInt64(id), chrome.count == i { chrome.append(Bench.now() - before) }
      }
      browser.switchTo(UInt64(id))
      let elapsed = Bench.now() - before
      guard let page = browser.page as? WebPage, page.view.superview === browser.surface,
        page.url?.absoluteString == base + "live/\(id)", !page.busy, page.failure == nil
      else {
        print("Page was not available", id)
        exit(1)
      }
      let watchdog = DispatchWorkItem {
        print(
          "No frame response within 4 seconds at switch", i + 1, "tab", id,
          "memory pressure", memoryPressure(), "visible",
          browser.window?.occlusionState.contains(.visible) == true)
        exit(1)
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: watchdog)
      let ack: Any? = try await withCheckedThrowingContinuation { continuation in
        page.web.callAsyncJavaScript(js, arguments: ["id": id], in: nil, in: .page) { result in
          continuation.resume(with: result)
        }
      }
      let total = Bench.now() - before
      while chrome.count == i { try await Task.sleep(nanoseconds: 1_000_000) }
      watchdog.cancel()
      browser.onChromeTick = nil
      guard let times = ack as? [NSNumber], times.count == 5, times[0].intValue == id else {
        print("Invalid draft or visibility", id, ack ?? "nil")
        exit(1)
      }
      pulses.append(times[4].intValue)
      firstFrame.append(times[1].doubleValue)
      secondFrame.append(times[2].doubleValue)
      edit.append(times[3].doubleValue)
      // Upper bound for switch-to-edit. Includes reply transit and timer rounding.
      callback.append(total - times[1].doubleValue - times[2].doubleValue + times[3].doubleValue)
      samples.append(total)
      host.append(elapsed)
      order.append(id)
    }
    let sorted = samples.sorted()
    print(
      String(
        format:
          "%d loaded tabs, 100 verified switches, host p95 %.2f ms, edit + 2 frame callbacks p50 %.2f, p95 %.2f, max %.2f ms",
        count, host.sorted()[94], sorted[49], sorted[94], sorted[99]))
    let result: [String: Any] = [
      "tabs": count, "loadMs": load, "hostFootprintMiB": memory, "order": order,
      "editMs": edit, "selectionAndEditEstimateMs": callback, "toFirstCallbackMs": firstFrame,
      "betweenCallbacksMs": secondFrame, "selectionMs": host,
      "selectionToEditedFrameCallbacksMs": samples,
      "selectionToChromeTickMs": chrome,
      "policy": throttle ? "throttle" : "suspend", "idlePause": family,
      "fixtureTimers": ProcessInfo.processInfo.environment["ARTERY_PULSE"] == "1",
      "hiddenTimerCalls": pulses,
      "retainedInWindow": retainHidden,
    ]
    let path = URL(fileURLWithPath: ".build/live-\(count).json")
    try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
      .write(to: path)
    exit(0)
  }
}
