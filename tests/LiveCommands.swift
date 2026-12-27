import AppKit
import WebKit

extension Live {
  // Reuse the loaded-page setup and its draft, focus and frame checks. Run
  // with the real waiting event loop. Do not call pump from inside a poll.
  static func commands(_ browser: Browser, count: Int, pageCheck: String) async throws {
    verify(browser.pages.count == count)
    var opens = [Double]()
    var choices = [Double]()
    var responses = [Double]()
    var firstFrames = [Double]()
    var secondFrames = [Double]()
    var order = [Int]()

    func completed(_ ready: @escaping () -> Bool, post: () -> Void) async -> Double {
      await withCheckedContinuation { done in
        browser.onPumpFinished = {
          guard ready() else { return }
          browser.onPumpFinished = nil
          done.resume(returning: Bench.now())
        }
        post()
      }
    }

    // Walk every page once, starting off the last (currently active) tab.
    // A stride of 37 visits each page once for the 2, 10 and 100 tab sets.
    let stride = count.isMultiple(of: 37) ? 1 : 37
    for i in 0..<count {
      guard memoryPressure() == 1 else {
        print("Stopped for memory pressure")
        exit(3)
      }
      let id = (i * stride % count) + 1
      let watchdog = DispatchWorkItem {
        print(
          "Palette timed out at switch", i + 1, "to page", id,
          "active", browser.session.active, "palette", browser.paletteVisible,
          "visible", browser.window?.occlusionState.contains(.visible) == true)
        exit(1)
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: watchdog)
      verify(!browser.paletteVisible && browser.session.active != UInt64(id))
      let before = Bench.now()
      let opened = await completed(
        { browser.paletteVisible },
        post: {
          browser.simulate("k", code: 40, mods: .command)
        })
      verify(browser.window?.firstResponder === browser.editorView)
      opens.append(opened - before)
      let start = Bench.now()
      let selected = await completed(
        { !browser.paletteVisible },
        post: {
          for ch in "workspace \(id)" { browser.simulate(String(ch), code: 0) }
          browser.simulate("\r", code: 36)
        })
      guard browser.session.active == UInt64(id), let page = browser.page as? WebPage,
        page.view.superview === browser.surface, !page.busy, page.failure == nil
      else {
        print("Expected tab", id, "selected", browser.session.active)
        exit(1)
      }
      let ack: Any? = try await withCheckedThrowingContinuation { continuation in
        page.web.callAsyncJavaScript(pageCheck, arguments: ["id": id], in: nil, in: .page) {
          continuation.resume(with: $0)
        }
      }
      let responded = Bench.now()
      watchdog.cancel()
      guard let timings = ack as? [NSNumber], timings.count == 5, timings[0].intValue == id else {
        print("Invalid draft or visibility on tab", id)
        exit(1)
      }
      firstFrames.append(timings[1].doubleValue)
      secondFrames.append(timings[2].doubleValue)
      choices.append(selected - start)
      responses.append(responded - start)
      order.append(id)
    }
    verify(Set(order).count == count && browser.pages.count == count)
    print("PASS ⌘K switched through", count, "loaded pages with every draft and DOM marker intact")
    let result: [String: Any] = [
      "tabs": count, "order": order, "openMs": opens, "queryThroughSelectionMs": choices,
      "queryThroughEditedFrameCallbacksMs": responses,
      "toFirstCallbackMs": firstFrames, "betweenCallbacksMs": secondFrames,
    ]
    try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
      .write(to: URL(fileURLWithPath: ".build/live-commands-\(count).json"))
  }
}
