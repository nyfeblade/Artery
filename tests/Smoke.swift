import AppKit
extension Application {
    func test(_ url: String, browser: Browser) {
        func capture(_ name: String) {
            let view = browser.root
            view.layoutSubtreeIfNeeded()
            view.displayIfNeeded()
            if let rep = view.bitmapImageRepForCachingDisplay(in:view.bounds) {
                view.cacheDisplay(in:view.bounds,to:rep)
                let file = URL(fileURLWithPath:".build/" + name + ".png")
                try! rep.representation(using:.png,properties:[:])!.write(to:file)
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
                    print("FAILED",stage,p?.failure ?? "timeout")
                    exit(1)
                }
                guard let p, !p.busy, let current = p.url, !p.title.isEmpty else { return }
                if stage == 0 {
                    print("Loaded",current.host() ?? "",p.title)
                    if current.scheme == "https" { exit(0) }
                    stage = 1
                    browser.navigate(url+"second")
                } else if stage == 1 && p.title == "Page Two" && p.canGoBack {
                    stage = 2
                    browser.back()
                } else if stage == 2 && p.title == "Page One" && p.canGoForward {
                    stage = 3
                    browser.forward()
                } else if stage == 3 && p.title == "Page Two" {
                    print("PASS navigation, back and forward")
                    capture("Site")
                    browser.focus()
                    precondition(browser.address.field.stringValue == url+"second")
                    precondition(browser.address.field.currentEditor() != nil)
                    browser.newTab()
                    precondition(browser.page == nil && browser.session.tabs.count == 2)
                    browser.previousTab()
                    precondition(browser.page === p)
                    precondition(p.view.superview === browser.surface)
                    browser.closeTab()
                    precondition(browser.session.tabs.count == 1)
                    browser.reopenTab()
                    precondition(browser.session.current.url == url+"second")
                    precondition(browser.session.active != 1)
                    precondition(NSApp.target(forAction:#selector(Browser.focus)) as? Browser === browser)
                    print("PASS focus, open, switch, close, recover, menu routing")
                    exit(0)
                }
            }
        }
    }
}
