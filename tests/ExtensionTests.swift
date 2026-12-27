import AppKit
import WebKit

@available(macOS 15.4, *)
@MainActor
enum ExtensionTests {
  static func wait(_ label: String, until: () -> Bool) async throws {
    let start = Bench.now()
    while !until() {
      if Bench.now() - start > 6500 {
        print("FAIL waiting for", label)
        exit(1)
      }
      try await Task.sleep(nanoseconds: 10_000_000)
    }
  }

  static func run(_ base: String) async throws {
    verify(base.hasPrefix("http://127.0.0.1:"))
    verify(Bundle.main.bundleIdentifier == "dev.artery.browser.extensiontests")
    let url = URL(string: base + "signin")!
    let other = URL(
      string: url.absoluteString.replacingOccurrences(of: "127.0.0.1", with: "localhost"))!
    let fixture = Bundle.main.url(forResource: "fixture", withExtension: "zip")!
    let hidden = Browser(ephemeral: true)
    do {
      _ = try await SiteExtension.prepare(archive: fixture, for: url, owner: hidden)
      verify(false)
    } catch SiteExtension.Failure.unsuitable {}
    hidden.shutdown()
    verify(!SiteExtension.eligible(URL(string: "http://example.invalid/")))
    verify(!SiteExtension.eligible(URL(string: "https://abc:abc@example.invalid/")))
    let b = Browser(ephemeral: false)
    Application.shared.browser = b
    verify(b.store.isPersistent)
    if let sample = Bundle.main.url(forResource: "inspect", withExtension: "zip") {
      // Optional manifest-only probe. Never start this package or load a site.
      let site = URL(string: "https://example.invalid/")!
      let inspected = try await SiteExtension.prepare(archive: sample, for: site, owner: b)
      verify(!inspected.context.isLoaded)
      print("Parsed unstarted package. WebKit did not list", inspected.unrecognized)
      print("Artery would withhold", inspected.omitted.count, "named permissions")
      inspected.stop()
      exit(0)
    }
    do {
      _ = try await SiteExtension.prepare(
        archive: fixture, for: URL(string: "https://example.invalid/")!, owner: b)
      verify(false)
    } catch SiteExtension.Failure.unrelated {}
    print("PASS private windows, nonlocal HTTP, URL credentials and unrelated sites excluded")
    b.navigate(url.absoluteString)
    try await wait("original") { b.page?.title == "Demo sign-in" && !b.page!.busy }
    let source = b.page as! WebPage
    let sourceID = b.session.active
    let approval = b.selectionRevision
    let revision = source.revision
    verify(b.canAddExtension && b.currentApproval(source, url, revision, approval))
    b.newTab()
    b.switchTo(sourceID)
    verify(!b.currentApproval(source, url, revision, approval))
    func respond(_ addon: SiteExtension, allow: Bool, stale: Bool = false) async throws {
      let ticket = b.selectionRevision
      let run = Task {
        try await b.review(addon, source: source, revision: revision, selection: ticket)
      }
      try await wait("native review sheet") { b.window?.attachedSheet != nil }
      let sheet = b.window!.attachedSheet!
      verify(!addon.context.isLoaded)
      verify(addon.context.grantedPermissions.isEmpty)
      verify(addon.context.grantedPermissionMatchPatterns.isEmpty)
      if stale {
        b.newTab()
        b.switchTo(sourceID)
      }
      func button(_ view: NSView) -> NSButton? {
        if let control = view as? NSButton, control.title == (allow ? "Allow in New Tab" : "Cancel")
        {
          return control
        }
        for child in view.subviews {
          if let result = button(child) { return result }
        }
        return nil
      }
      guard let control = button(sheet.contentView!) else {
        print("Missing native approval control")
        exit(1)
      }
      control.performClick(nil)
      try await run.value
      try await wait("review closed") { b.window?.attachedSheet == nil && !sheet.isVisible }
    }
    let cancelled = try await SiteExtension.prepare(archive: fixture, for: url, owner: b)
    try await respond(cancelled, allow: false)
    verify(!cancelled.context.isLoaded && b.page === source)
    let stale = try await SiteExtension.prepare(archive: fixture, for: url, owner: b)
    do {
      try await respond(stale, allow: true, stale: true)
      verify(false)
    } catch SiteExtension.Failure.inactive {}
    verify(!stale.context.isLoaded && b.page === source)
    print("PASS native review cancellation and changed selection before confirmation")
    let addon = try await SiteExtension.prepare(archive: fixture, for: url, owner: b)
    verify(addon.omitted == ["clipboardWrite", "tabs"])
    verify(!addon.context.hasAccessToPrivateData)
    verify(!addon.context.hasPermission(.storage) && !addon.context.hasPermission(.tabs))
    verify(!addon.context.hasPermission(.clipboardWrite))
    verify(!addon.context.hasAccess(to: other))
    try await respond(addon, allow: true)
    verify(addon.context.hasPermission(.storage) && !addon.context.hasPermission(.tabs))
    verify(
      !addon.context.hasPermission(.webRequest) && !addon.context.hasPermission(.webNavigation))
    verify(addon.context.hasAccess(to: url) && !addon.context.hasAccess(to: other))
    verify(addon.access.origin == String(base.dropLast()))
    verify(addon.access.withheld == 2 && addon.access.storage)
    print("PASS site and storage grants start only after explicit approval")
    let targetID = b.session.active
    let target = b.page as! WebPage
    verify(target !== source && target.addon === addon && !b.canAddExtension)
    verify(!addon.permits(other) && !addon.permits(URL(string: "http://127.0.0.1:1/")))
    try await wait("dedicated extension tab") { target.title == "Demo sign-in" && !target.busy }
    try await Task.sleep(nanoseconds: 300_000_000)
    let marker = "document.documentElement.dataset.arteryExtension === 'loaded'"
    func check(_ p: WebPage, _ js: String) async throws -> Bool {
      try await p.web.evaluateJavaScript(js) as? Bool == true
    }
    func assertStorage(_ p: WebPage, _ expected: String) async throws {
      let start = Bench.now()
      var status = ""
      while status.isEmpty && Bench.now() - start < 4000 {
        try await Task.sleep(nanoseconds: 20_000_000)
        status =
          try await p.web.evaluateJavaScript(
            "document.documentElement.dataset.fixtureStorage || ''") as? String ?? ""
      }
      if status != expected { print("Storage status", status, "expected", expected) }
      verify(status == expected)
    }
    verify(try await check(target, marker))
    try await assertStorage(target, "fresh")
    verify(try await !check(source, marker))
    verify(addon.context.action(for: addon)?.presentsPopup == true)
    print("PASS WebKit injected only in the authorized tab with restricted grants")
    for name in ["art", "studio"] {
      verify(
        try await check(
          target,
          "document.querySelector('#demo-\(name)').click(); document.querySelector('#result').textContent === '\(name)'"
        ))
    }
    print("PASS two synthetic accounts completed the local sign-in form with one action each")
    func accessPanel() async throws {
      b.simulate("k", code: 40, mods: .command)
      try await wait("palette for access") { b.paletteVisible }
      var requested = false
      b.onPumpFinished = {
        if b.pendingPalette == 6 {
          requested = true
          b.onPumpFinished = nil
        }
      }
      for c in "extension access" { b.simulate(String(c), code: 0) }
      b.simulate("\r", code: 36)
      try await wait("access sheet from ⌘K") {
        requested && b.paletteVisible && b.pendingPalette == nil
      }
    }
    try await accessPanel()
    let preview = FileManager.default.temporaryDirectory
    var captured = false
    b.onPumpFinished = {
      b.onPumpFinished = nil
      b.captureUI("ArteryAccess", folder: preview)
      captured = true
    }
    b.dirty = true
    try await wait("extension view capture") { captured }
    print("Test access panel", preview.appending(path: "ArteryAccess.png").path)
    b.simulate("\r", code: 36)
    try await wait("dismissal by Return") { !b.paletteVisible }
    verify(b.page === target && addon.context.isLoaded && b.window?.firstResponder !== b.editorView)
    print("PASS Extension Access via ⌘K, safe default and restoration of page focus")
    // Real Blood toolbar click. Exercise the host request emitted by the widget.
    b.click(x: b.root.bounds.width - 24, y: 22)
    try await wait("toolbar popup") { addon.popup?.isShown == true }
    let popup = addon.popup
    b.switchTo(sourceID)
    try await wait("dismissal on tab switch") { popup?.isShown == false }
    b.switchTo(targetID)
    b.reload()
    try await wait("same-host reload") { !target.busy }
    try await assertStorage(target, "existing")
    // Simulate a provider whose action never returns a popup to the host.
    addon.controller.delegate = nil
    b.showExtension()
    try await wait("bounded popup failure") { addon.access.status == "timeout" }
    verify(addon.popup == nil && addon.context.isLoaded)
    addon.controller.delegate = addon
    // The asynchronous timeout can arrive during the input poll. Wait for
    // its first rendered frame before targeting the new toolbar control.
    var drewWarning = false
    b.onChromeTick = { _ in
      b.onChromeTick = nil
      b.captureUI("ArteryAccessWarning", folder: preview)
      drewWarning = true
    }
    b.dirty = true
    try await wait("warning indicator rendered") { drewWarning }
    b.click(x: b.root.bounds.width - 24, y: 22)
    try await wait("access panel from timeout indicator") { b.paletteVisible }
    b.simulate("\u{1b}", code: 53)
    try await wait("Escape from access") { !b.paletteVisible }
    verify(b.page === target && addon.access.status == "timeout")
    b.reviewExtension()
    try await wait("reopen access panel") { b.paletteVisible }
    b.simulate("\u{f702}", code: 123)
    b.simulate("\r", code: 36)
    try await wait("retry through the access panel") { addon.popup?.isShown == true }
    verify(!b.paletteVisible && addon.access.status == "clear")
    addon.dismiss()
    print("PASS missing popup callback, warning control, Escape and keyboard retry")
    b.duplicateTab()
    let duplicate = b.page as! WebPage
    try await wait("duplicate loaded") { duplicate.title == "Demo sign-in" && !duplicate.busy }
    verify(duplicate.addon == nil)
    verify(try await !check(duplicate, marker))
    b.switchTo(targetID)
    b.reviewExtension()
    try await wait("panel before redirect") { b.paletteVisible }
    b.navigate(base + "away")
    try await wait("redirect") { target.url == other && !target.busy }
    try await wait("redirect dismissed the access panel") { !b.paletteVisible }
    verify(target.addon == nil && !addon.context.isLoaded)
    verify(
      addon.context.grantedPermissionMatchPatterns.isEmpty
        && addon.context.grantedPermissions.isEmpty)
    do {
      try addon.start()
      verify(false)
    } catch SiteExtension.Failure.inactive {}
    verify(try await !check(target, marker))
    print("PASS action popup, duplicate isolation and revocation on cross-host redirect")
    b.switchTo(sourceID)
    let next = try await SiteExtension.prepare(archive: fixture, for: url, owner: b)
    try await respond(next, allow: true)
    try await wait("new tab loaded") { b.page?.title == "Demo sign-in" && b.page?.busy == false }
    try await assertStorage(b.page as! WebPage, "fresh")
    print("PASS temporary extension storage survives reload and resets between grants")
    // Exercise palette command selection using the keyboard.
    b.simulate("k", code: 40, mods: .command)
    try await wait("command palette") { b.paletteVisible }
    for c in "close extension" { b.simulate(String(c), code: 0) }
    b.simulate("\r", code: 36)
    try await wait("close through Blood") { !next.context.isLoaded }
    verify(!next.context.isLoaded)
    verify(
      next.context.grantedPermissions.isEmpty && next.context.grantedPermissionMatchPatterns.isEmpty
    )
    b.reopenTab()
    try await wait("reopen") { b.page?.title == "Demo sign-in" && b.page?.busy == false }
    verify(try await !check(b.page as! WebPage, marker))
    print("PASS closing and reopening the tab never restores extension authority")
    exit(0)
  }
}
