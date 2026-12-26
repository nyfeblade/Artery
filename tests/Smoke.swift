import AppKit

extension Application {
  func test(_ url: String, browser: Browser) {
    verify(browser.pump(wait: 0))
    browser.captureUI("BloodHome")
    verify(NSApp is FixtureApplication)
    for c in url {
      browser.simulate(String(c), code: 0)
      verify(browser.pump(wait: 0))
    }
    for _ in 0..<5 { verify(browser.pump(wait: 0)) }
    browser.captureUI("BloodTyped")
    browser.simulate("\r", code: 36)
    for _ in 0..<4 { verify(browser.pump(wait: 0)) }
    verify(browser.page != nil)
    print("PASS typing and submitting in Blood UI")
    enum Step {
      case firstPage, secondPage, back, forward, finding, found
      case location, submitted, newTab, reselected, reopened, attachment
      case privateWindow, privateClosed
    }
    var stage = Step.firstPage
    let started = Date()
    Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [browser] _ in
      MainActor.assumeIsolated {
        let p = browser.page
        if Date().timeIntervalSince(started) > 16 || p?.failure != nil {
          print("FAILED", stage, p?.failure ?? "timeout")
          exit(1)
        }
        if stage == .newTab {
          guard browser.session.tabs.count == 2 else { return }
          verify(browser.page == nil)
          browser.click(x: 64, y: 173)
          stage = .reselected
          return
        }
        guard let p, !p.busy, let current = p.url, !p.title.isEmpty else { return }
        if stage == .firstPage {
          print("Loaded", current.host() ?? "", p.title)
          if current.scheme == "https" { exit(0) }
          stage = .secondPage
          browser.navigate(url + "second")
        } else if stage == .secondPage && p.title == "Page Two" && p.canGoBack {
          stage = .back
          browser.back()
        } else if stage == .back && p.title == "Page One" && p.canGoForward {
          stage = .forward
          browser.forward()
        } else if stage == .forward && p.title == "Page Two" {
          print("PASS navigation, back and forward")

          stage = .finding
          browser.zoomIn()
          verify(abs(p.zoom - 1.1) < 0.001)
          browser.resetZoom()
          verify(p.zoom == 1)
          p.find("Page Two", backwards: false) { found in
            verify(found)
            stage = .found
          }
        } else if stage == .found {
          print("PASS WebKit find and Blood zoom")
          browser.simulate("l", code: 37, mods: .command)
          stage = .location
        } else if stage == .location {
          guard browser.window?.firstResponder === browser.editorView else { return }
          browser.simulate("\r", code: 36)
          stage = .submitted
        } else if stage == .submitted {
          guard browser.window?.firstResponder !== browser.editorView else { return }
          verify(browser.page?.url?.absoluteString == url + "second")
          browser.onChromeTick = { [weak browser] selected in
            guard let browser, selected != 1, browser.page == nil else { return }
            browser.captureUI("BloodTabs")
            browser.onChromeTick = nil
          }
          browser.click(x: 64, y: 132)
          stage = .newTab
        } else if stage == .reselected {
          verify(browser.session.active == 1)
          verify(browser.page === p)
          verify(p.view.superview === browser.surface)
          browser.closeTab()
          verify(browser.session.tabs.count == 1)
          browser.reopenTab()
          verify(browser.session.current.url == url + "second")
          verify(browser.session.active != 1)
          print("PASS focus, open, switch, close, recover, menu routing")
          stage = .reopened
        } else if stage == .reopened && p.title == "Page Two" {
          let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
          try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
          browser.transfers.fixtureDirectory = dir
          stage = .attachment
          browser.navigate(url + "download")
        } else if stage == .attachment, let dir = browser.transfers.fixtureDirectory,
          let data = try? Data(contentsOf: dir.appending(path: "download.txt")),
          data.count == 16
        {
          verify(String(decoding: data, as: UTF8.self) == "Artery test file")
          try! FileManager.default.removeItem(at: dir)
          print("PASS WebKit attachment download and file contents")
          self.newPrivate()
          stage = .privateWindow
        } else if stage == .privateWindow, let other = self.privateWindows.first {
          verify(other.store !== browser.store && !other.store.isPersistent)
          verify(other.session.tabs.count == 1 && other.session.current.url.isEmpty)
          verify(other.pages.isEmpty && other.page == nil)
          other.window?.performClose(nil)
          stage = .privateClosed
        } else if stage == .privateClosed && self.privateWindows.isEmpty {
          print("PASS private window has a separate store and closes independently")
          exit(0)
        }
      }
    }
  }
}
