import AppKit

extension Browser {
  @objc func reviewDevices() { requestPalette(MediaAccess.reviewScope) }
  @objc func manageSites() { requestPalette(8) }
  @objc func downloads() { requestPalette(7) }
  @objc func palette() {
    #if TESTING
      (NSApp as? ArteryApplication)?.traceDispatch?("request")
    #endif
    requestPalette(0)
  }
  @objc func history() { requestPalette(3) }
  @objc func savedPages() { requestPalette(2) }
  @objc func searchTabs() { requestPalette(1) }

  @objc func showSessionFolder() {
    guard !isPrivate, let folder = session.folder else {
      notify("No session files in this window.")
      return
    }
    guard (try? folder.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true,
      revealFolder(folder)
    else {
      notify("Couldn’t open the session folder.")
      return
    }
  }

  func requestPalette(_ scope: UInt64) {
    if (scope == 2 || scope == 3) && !library.available {
      notify(
        isPrivate ? "History and bookmarks are off in private windows." : "Library unavailable.")
      return
    }
    if scope != 13 { library.discardReview() }
    if scope != MediaAccess.permissionScope { media.cancel() }
    pendingPalette = scope
    requestEditor()
  }

  func preparePalette() {
    guard let scope = pendingPalette else { return }
    pendingPalette = nil
    if scope == 13 && library.reviewingImport == nil { return }
    if scope == MediaAccess.permissionScope && media.ticket == nil { return }
    if scope == 6 {
      guard sendAccess() else { return }
    }
    if !paletteVisible {
      originalResponder = window?.firstResponder
      paletteTab = session.active
    }
    paletteVisible = true
    window?.makeFirstResponder(editorView)
    artery_palette(slot, session.handle, scope)
    transfers.visible = scope == 7
    transfers.project(slot)
    if scope == 8 { siteData.open() } else { siteData.dismiss() }
  }

  func restoreFocus() {
    if paletteTab == session.active, let prior = originalResponder {
      if !((window?.makeFirstResponder(prior)) ?? false) {
        window?.makeFirstResponder(page?.view ?? editorView)
      }
    }
    originalResponder = nil
    paletteVisible = false
  }

  @objc func bookmark() {
    guard library.available else {
      notify("Bookmarks are unavailable in this window.")
      return
    }
    guard let p = page, let url = Bridge.safe(p.url), !p.busy, p.failure == nil else {
      notify("Wait for the page to load.")
      return
    }
    if library.contains(url) {
      _ = library.setBookmark(url, title: nil)
    } else {
      _ = library.setBookmark(url, title: p.title)
    }
    dirty = true
  }

  @objc func confirmClearHistory() {
    guard let window, library.available else {
      notify("No history in this window.")
      return
    }
    let alert = NSAlert()
    alert.messageText = "Clear Artery history?"
    alert.informativeText =
      "This removes recent visits and the list of closed tabs. Open tabs, bookmarks, WebKit page navigation and site data stay on this Mac."
    alert.addButton(withTitle: "Cancel")
    alert.addButton(withTitle: "Clear History").hasDestructiveAction = true
    alert.beginSheetModal(for: window) { [weak self] result in
      guard let self, result == .alertSecondButtonReturn else { return }
      if self.library.clearHistory() { self.notify("History cleared", .done) }
      if self.paletteVisible { self.requestPalette(3) }
    }
  }

  private func copyAddress(_ url: URL?) {
    guard let link = Bridge.safe(url) else { return }
    let board = NSPasteboard.general
    board.clearContents()
    if board.setString(link.absoluteString, forType: .string) { showCopyFeedback() }
  }

  /// Resolve a verb only after Blood has returned from its event poll.
  /// Identifiers are stable across reordering. Ignore retired targets.
  func performCommand(_ command: String, id: UInt64, value: String) {
    if let operation = SiteData.Operation(rawValue: command) {
      siteData.review(operation, id: id)
      return
    }
    switch command {
    case "allowDevices", "denyDevices":
      media.decide(id, allow: command == "allowDevices")
      return
    case "stopDevices":
      media.stop(id)
      return
    case "stopAllDevices":
      media.stopAll()
      return
    case "devices":
      reviewDevices()
      return
    case "cancelDownload", "forgetDownload", "clearDownloads", "revealDownload":
      transfers.perform(command, id: id)
      return
    default: break
    }
    if id != 0 && !session.tabs.contains(where: { $0.id == id }) { return }
    if id != 0 && (command == "endExtension" || command == "showExtension") && id != session.active
    {
      return
    }
    switch command {
    case "chooseSplit": chooseSplit()
    case "pairTab": pairTab(id)
    case "pairURL": pairURL(value)
    case "paneLocation":
      guard surface.paired, id == session.active || id == companionID else { return }
      if id != session.active { switchTo(id) }
      focus()
    case "exitSplit": exitSplit()
    case "otherPane": focusOtherPane()
    case "swapPanes": swapPanes()
    case "equalPanes": equalPanes()
    case "widenPane": widenPane()
    case "narrowPane": narrowPane()
    case "customize": customize()
    case "compact": AppearancePreferences.shared.toggleCompact()
    case "resetLook": AppearancePreferences.shared.reset()
    case "appearance": if let tag = Int(value) { AppearancePreferences.shared.chooseMode(tag) }
    case "layout": if let tag = Int(value) { AppearancePreferences.shared.chooseLayout(tag) }
    case "previous": previousTab()
    case "next": nextTab()
    case "addExtension": chooseExtension()
    case "reviewExtension": reviewExtension()
    case "showExtension": showExtension()
    case "endExtension": closeExtension()
    case "restoreFocus": restoreFocus()
    case "commands": palette()
    case "downloads": downloads()
    case "sites": manageSites()
    case "tabs": searchTabs()
    case "new": newTab()
    case "sessionFolder": showSessionFolder()
    case "resume": if session.resume != .none { showSelected() }
    case "private": Application.shared.newPrivate()
    case "go": navigate(value)
    case "visit":
      guard let url = Bridge.safe(URL(string: value)) else { return }
      newTab()
      navigate(url.absoluteString)
    case "select": switchTo(id)
    case "close": if id == session.active { closeTab() } else { close(id) }
    case "closeCurrent": closeTab()
    case "reopen": reopenTab()
    case "pin":
      session.pin(id)
      dirty = true
    case "pinCurrent": pinTab()
    case "duplicate":
      guard let tab = session.tabs.first(where: { $0.id == id }) else { return }
      newTab()
      if !tab.url.isEmpty { navigate(tab.url) }
    case "duplicateCurrent": duplicateTab()
    case "copyCurrent": copyAddress(page?.url)
    case "copy": copyAddress(URL(string: value))
    case "importBookmarks": importBookmarks()
    case "exportBookmarks": exportBookmarks()
    case "undoBookmarks": undoBookmarkImport()
    case "applyBookmarks":
      guard paletteVisible, paletteTab == session.active, let undo = library.reviewingImport else {
        return
      }
      if library.applyReview() {
        dirty = true
        notify(undo ? "Import undone" : "Bookmarks imported", .done)
      }
    case "bookmark": bookmark()
    case "unsave":
      if let url = Bridge.safe(URL(string: value)), library.setBookmark(url, title: nil) {
        dirty = true
      }
    case "forget":
      if let url = Bridge.safe(URL(string: value)), library.remove(url, saved: false) {
        notify("Visit removed", .done)
      }
    case "location": focus()
    case "find": findInPage()
    case "back": back()
    case "forward": forward()
    case "reload": reload()
    case "zoomIn": zoomIn()
    case "zoomOut": zoomOut()
    case "zoomReset": resetZoom()
    case "options": requestPalette(9)
    case "dismissNotice": dismissNotice()
    case "page": window?.makeFirstResponder(page?.view ?? editorView)
    default: break
    }
  }
}
