import AppKit

extension Application {
  func test(_ url: String, browser: Browser) {
    func capture(_ name: String) {
      let view = browser.root
      view.layoutSubtreeIfNeeded()
      view.displayIfNeeded()
      if let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
        view.cacheDisplay(in: view.bounds, to: rep)
        let file = URL(fileURLWithPath: ".build/" + name + ".png")
        try! rep.representation(using: .png, properties: [:])!.write(to: file)
      }
    }
    capture("Home")
    browser.navigate(url)
    var stage = 0
    let started = Date()
    Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
      MainActor.assumeIsolated {
        let p = browser.page
        if Date().timeIntervalSince(started) > 25 || p?.failure != nil {
          print("FAILED", stage, p?.failure ?? "timeout")
          exit(1)
        }
        guard let p, !p.busy, let current = p.url, !p.title.isEmpty else { return }
        if stage == 0 {
          print("Loaded", current.host() ?? "", p.title)
          if current.scheme == "https" { exit(0) }
          stage = 1
          browser.navigate(url + "second")
        } else if stage == 1 && p.title == "Page Two" && p.canGoBack {
          stage = 2
          browser.back()
        } else if stage == 2 && p.title == "Page One" && p.canGoForward {
          stage = 3
          browser.forward()
        } else if stage == 3 && p.title == "Page Two" {
          print("PASS navigation, back and forward")
          capture("Site")
          stage = 4
          browser.zoomIn()
          verify(abs(p.zoom - 1.1) < 0.001)
          browser.resetZoom()
          verify(p.zoom == 1)
          p.find("Page Two", backwards: false) { found in
            verify(found)
            stage = 5
          }
        } else if stage == 5 {
          stage = 6
          print("PASS WebKit find and Blood zoom")
          let action = #selector(Browser.focus)
          if NSApp.keyWindow === browser.window {
            verify(NSApp.target(forAction: action) as? Browser === browser)
            verify(NSApp.sendAction(action, to: nil, from: nil))
          } else {
            // A background test process has no global key window.
            verify(browser.window?.firstResponder?.tryToPerform(action, with: nil) == true)
          }
          verify(browser.address.field.stringValue == url + "second")
          verify(browser.address.field.currentEditor() != nil)
          browser.newTab()
          verify(browser.page == nil && browser.session.tabs.count == 2)
          browser.previousTab()
          verify(browser.page === p)
          verify(p.view.superview === browser.surface)
          browser.closeTab()
          verify(browser.session.tabs.count == 1)
          browser.reopenTab()
          verify(browser.session.current.url == url + "second")
          verify(browser.session.active != 1)
          print("PASS focus, open, switch, close, recover, menu routing")
          stage = 7
        } else if stage == 7 && p.title == "Page Two" {
          let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
          try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
          browser.transfers.fixtureDirectory = dir
          stage = 8
          browser.navigate(url + "download")
        } else if stage == 8, let dir = browser.transfers.fixtureDirectory,
          let data = try? Data(contentsOf: dir.appending(path: "download.txt")),
          data.count == 16
        {
          verify(String(decoding: data, as: UTF8.self) == "Artery test file")
          try! FileManager.default.removeItem(at: dir)
          print("PASS WebKit attachment download and file contents")
          exit(0)
        }
      }
    }
  }
}
