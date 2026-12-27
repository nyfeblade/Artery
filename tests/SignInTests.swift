import AppKit
import AuthenticationServices
import WebKit

@MainActor
enum SignInTests {
  static func run(_ base: String) {
    verify(base.hasPrefix("http://127.0.0.1:"))
    verify(Bundle.main.bundleIdentifier == "dev.artery.browser.signintests")
    let caps =
      Bundle.main.object(
        forInfoDictionaryKey: "ASWebAuthenticationSessionWebBrowserSupportCapabilities")
      as! [String: Bool]
    verify(
      caps == [
        "IsSupported": true, "EphemeralBrowserSessionIsSupported": true,
        "CallbackURLMatchingIsSupported": true,
      ])
    let app = Application.shared
    let signIns = app.signIns
    app.startDesktop(artery_desktop(false), forSignIn: true)
    NSApp.delegate = app
    app.menus()
    ASWebAuthenticationSessionWebBrowserSessionManager.shared.sessionHandler = signIns
    verify(app.browser == nil && app.privateWindows.isEmpty && signIns.hasWork)
    let style = AppearancePreferences.shared
    style.chooseMode(1)
    defer {
      signIns.shutdown()
      UserDefaults.standard.removePersistentDomain(forName: AppearancePreferences.testSuite)
    }
    var replies = [AppSignIn.Outcome]()
    let match = ASWebAuthenticationSession.Callback.customScheme("artery-fixture")
    let start = URL(string: base + "auth/login?temporary=sample")!
    let first = URL(string: "artery-fixture://done/return?choice=1&state=sample#result")!
    let second = URL(string: "artery-fixture://done/return?choice=2&state=sample#result")!
    let https = ASWebAuthenticationSession.Callback.https(host: "127.0.0.1", path: "/return")
    let httpsTarget = URL(string: "https://127.0.0.1/return?state=sample#result")!
    verify(https.matchesURL(httpsTarget) && match.matchesURL(first))
    verify(!https.matchesURL(URL(string: "https://127.0.0.1/other")!))
    verify(!https.matchesURL(URL(string: "https://unrelated.invalid/return")!))
    func item(_ url: URL, _ ephemeral: Bool, _ matcher: ASWebAuthenticationSession.Callback? = nil)
      -> AppSignIn
    {
      AppSignIn(id: UUID(), url: url, ephemeral: ephemeral, callback: matcher ?? match) {
        replies.append($0)
      }
    }
    func until(_ label: String, _ done: () -> Bool) {
      let now = Bench.now()
      while !done() {
        if Bench.now() - now > 8500 || !signIns.hasWork {
          print(
            "Sign-in test failed", label, "replies", replies.count, "has active window",
            signIns.active != nil)
          exit(1)
        }
        autoreleasepool {
          if let browser = app.browser { verify(browser.pump(wait: 5)) }
          signIns.pump(wait: app.browser == nil ? 5 : 0)
        }
      }
    }
    func opened() -> SignInWindow {
      until("committed origin") {
        guard let view = signIns.active else { return false }
        return !view.origin.isEmpty && !view.web.isLoading && !view.web.isHidden
      }
      let view = signIns.active!
      verify(view.origin == String(base.dropLast()))
      verify(view.window!.title == (view.request.ephemeral ? "Private sign-in" : "Sign in"))
      verify(view.web.frame.height == view.root.bounds.height - CGFloat(artery_sign_in_top()))
      if #available(macOS 15.4, *) { verify(view.web.configuration.webExtensionController == nil) }
      return view
    }
    func script(_ view: SignInWindow, _ script: String) {
      var result: Bool?
      view.web.evaluateJavaScript(script) { value, _ in result = value as? Bool ?? false }
      until("site assertion") { result != nil }
      verify(result == true)
    }
    func completed(_ count: Int, _ expected: URL) {
      until("callback") { !signIns.hasWork }
      verify(replies.count == count && signIns.active == nil)
      guard case .callback(let value) = replies.last else {
        verify(false)
        return
      }
      verify(value.absoluteString == expected.absoluteString)
    }

    let login = item(start, false)
    signIns.enqueue(login)
    weak var retired: SignInWindow?
    autoreleasepool {
      let view = opened()
      retired = view
      verify(app.browser == nil && view.web.configuration.websiteDataStore === signIns.sharedStore)
      script(
        view, "document.cookie='marker=shared; path=/'; document.cookie.includes('marker=shared')")
      var snap: NSImage?
      view.web.takeSnapshot(with: nil) { image, error in
        verify(error == nil)
        snap = image
      }
      until("local page image") { snap != nil }
      let folder = FileManager.default.temporaryDirectory
      view.captureLocalPage("AppSignIn", frame: view.web.frame, snapshot: snap!, folder: folder)
      print("Sign-in preview", folder.appending(path: "AppSignIn.png").path)
      let other = item(start, true)
      signIns.enqueue(other)
      verify(replies.count == 1 && signIns.request === login)
      guard case .closed = replies[0] else {
        verify(false)
        return
      }
      replies.removeAll()
      signIns.withdraw(other.id)
      verify(login.outcome == nil)
      // A callback loaded inside an iframe does not finish the main request.
      script(
        view,
        """
        (()=>{let f=document.createElement('iframe'); f.src='artery-fixture://done/return?source=child';
        document.body.append(f);return true})()
        """)
      let settle = Bench.now()
      until("embedded navigation") { Bench.now() - settle > 120 }
      verify(replies.isEmpty && login.outcome == nil)
      view.web.evaluateJavaScript(
        "document.getElementById('direct').click()", completionHandler: nil)
      completed(1, first)
      login.deliver()
      verify(replies.count == 1)
    }
    verify(retired == nil)
    print(
      "PASS sandboxed sign-in launch without restore, isolated window, embedded-frame rejection, one custom-scheme callback, single completion and release"
    )

    signIns.enqueue(item(start, true))
    autoreleasepool {
      let view = opened()
      let store = view.web.configuration.websiteDataStore
      verify(!store.isPersistent && store !== signIns.sharedStore)
      script(view, "!document.cookie.includes('marker=shared')")
      script(
        view, "document.cookie='marker=private; path=/'; document.cookie.includes('marker=private')"
      )
      view.web.evaluateJavaScript(
        "document.getElementById('redirect').click()", completionHandler: nil)
      completed(2, second)
    }
    signIns.enqueue(item(start, true, https))
    autoreleasepool {
      let view = opened()
      script(view, "!document.cookie.includes('marker=')")
      view.web.evaluateJavaScript(
        "location.href='https://127.0.0.1/return?state=sample#result'", completionHandler: nil)
      completed(3, httpsTarget)
    }
    signIns.enqueue(item(start, false))
    autoreleasepool {
      let view = opened()
      script(
        view,
        "document.cookie.includes('marker=shared') && !document.cookie.includes('marker=private')")
      view.click(x: view.root.bounds.width - 50, y: 26)
      until("cancel button") { !signIns.hasWork }
      guard case .closed = replies.last else {
        verify(false)
        return
      }
      verify(replies.count == 4)
    }
    print(
      "PASS custom scheme after HTTP redirect, HTTPS matcher, cookie reuse, fresh ephemeral stores and Blood Cancel"
    )
    signIns.enqueue(item(URL(string: base + "auth/instant")!, false))
    completed(5, second)
    let withdrawn = item(start, false)
    signIns.enqueue(withdrawn)
    autoreleasepool {
      let view = opened()
      signIns.withdraw(withdrawn.id)
      verify(
        withdrawn.decision(
          for: first, main: true, fromMain: true, newWindow: false, download: false) == 0)
      view.closeTab()
      until("withdrawn") { !signIns.hasWork }
      verify(replies.count == 5)
    }
    let queued = item(start, true)
    signIns.enqueue(queued)
    signIns.withdraw(queued.id)
    signIns.pump(wait: 0)
    verify(!signIns.hasWork && replies.count == 5)
    signIns.enqueue(item(start, true))
    autoreleasepool {
      let view = opened()
      view.window!.performClose(nil)
      until("window close") { !signIns.hasWork }
      verify(replies.count == 6)
      guard case .closed = replies.last else {
        verify(false)
        return
      }
    }
    for invalid in [
      "http://example.invalid/", "file:///bad", "https://user@example.invalid/",
      "data:text/plain,example",
    ] {
      signIns.enqueue(item(URL(string: invalid)!, false))
      signIns.pump(wait: 0)
      guard case .failed = replies.last else {
        verify(false)
        return
      }
      verify(signIns.active == nil)
    }
    verify(replies.count == 10)
    signIns.enqueue(item(start, true))
    autoreleasepool {
      let view = opened()
      view.webViewWebContentProcessDidTerminate(view.web)
      until("failed process") { !signIns.hasWork }
      guard case .failed = replies.last else {
        verify(false)
        return
      }
    }
    let profile = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    let regular = Browser(ephemeral: false, file: profile.appending(path: "window-v1.json"))
    app.browser = regular
    defer {
      regular.shutdown()
      app.browser = nil
      try? FileManager.default.removeItem(at: profile)
    }
    verify(regular.store === signIns.sharedStore && regular.library.available)
    regular.navigate(base + "page/19")
    let began = Bench.now()
    while regular.page?.title != "Fixture 19" || regular.page?.busy == true {
      verify(Bench.now() - began < 6000 && regular.pump(wait: 4))
    }
    for _ in 0..<5 { verify(regular.pump(wait: 0)) }
    regular.bookmark()
    verify(regular.library.contains(URL(string: base + "page/19")!))
    let tabs = regular.session.archive()
    let saved = regular.library.archive()
    let focus = regular.window!.firstResponder
    let page = regular.page
    signIns.enqueue(item(start, false))
    autoreleasepool {
      let view = opened()
      verify(view.web.configuration.websiteDataStore === regular.store)
      script(view, "document.cookie.includes('marker=shared')")
      view.web.evaluateJavaScript("location.href='/auth/more'", completionHandler: nil)
      until("second sign-in page") {
        view.web.url?.path == "/auth/more" && view.web.canGoBack && !view.web.isLoading
          && !view.web.isHidden
      }
      view.click(x: 103, y: 26)
      until("sign-in back") {
        view.web.url?.path == "/auth/login" && !view.web.isLoading && !view.web.isHidden
      }
      verify(view.window === NSApp.keyWindow)
      verify((NSApp.target(forAction: #selector(Browser.closeTab)) as AnyObject?) === view)
      regular.simulate("w", code: 13, mods: .command)
      for _ in 0..<3 {
        verify(regular.pump(wait: 0))
        signIns.pump(wait: 0)
      }
      verify(regular.page === page && signIns.active === view)
      view.simulate("w", code: 13, mods: .command)
      until("close shortcut") { !signIns.hasWork }
      verify(replies.count == 12)
      guard case .closed = replies.last else {
        verify(false)
        return
      }
    }
    signIns.enqueue(item(start, false))
    autoreleasepool {
      let view = opened()
      view.web.evaluateJavaScript(
        "document.getElementById('direct').click()", completionHandler: nil)
      completed(13, first)
    }
    for _ in 0..<4 { verify(regular.pump(wait: 0)) }
    verify(regular.page === page && regular.window!.firstResponder === focus)
    verify(regular.session.archive() == tabs && regular.library.archive() == saved)
    verify(!regular.paletteVisible && regular.pages.count == 1)
    print(
      "PASS sign-in Back and ⌘W beside a regular window with unchanged focus, live tab, session, bookmarks and history"
    )
    signIns.enqueue(item(start, true))
    _ = opened()
    signIns.shutdown()
    verify(!signIns.hasWork && replies.count == 14)
    guard case .closed = replies.last else {
      verify(false)
      return
    }
    print(
      "PASS initial redirect before commit, caller cancellation, close, unsupported URLs, simulated process failure and shutdown"
    )
  }
}
