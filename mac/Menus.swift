import AppKit

extension NSMenu {
  @discardableResult
  func command(
    _ title: String, _ action: Selector, _ key: String = "",
    _ modifiers: NSEvent.ModifierFlags = .command, target: AnyObject? = nil
  ) -> NSMenuItem {
    let item = addItem(withTitle: title, action: action, keyEquivalent: key)
    item.keyEquivalentModifierMask = modifiers
    item.target = target
    return item
  }
  func section(_ title: String) -> NSMenu {
    let menu = NSMenu(title: title)
    addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = menu
    return menu
  }
}

extension Application {
  func menus() {
    let bar = NSMenu()
    let app = bar.section("Artery")
    app.command("About Artery", #selector(NSApplication.orderFrontStandardAboutPanel(_:)))
    app.addItem(.separator())
    app.command("Appearance…", #selector(Browser.customize), ",")
    app.addItem(.separator())
    app.command("Hide Artery", #selector(NSApplication.hide(_:)), "h")
    app.command(
      "Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option])
    app.command("Show All", #selector(NSApplication.unhideAllApplications(_:)))
    app.addItem(.separator())
    app.command("Quit Artery", #selector(NSApplication.terminate(_:)), "q")
    let file = bar.section("File")
    file.command("New Tab", #selector(Browser.newTab), "t")
    file.command(
      "New Private Window", #selector(newPrivate), "n", [.command, .shift], target: self)
    file.command("Reopen Closed Tab", #selector(Browser.reopenTab), "t", [.command, .shift])
    file.addItem(.separator())
    file.command("Show Session Folder in Finder", #selector(Browser.showSessionFolder))
    file.addItem(.separator())
    file.command("Close Tab", #selector(Browser.closeTab), "w")
    file.command("Close Window", #selector(NSWindow.performClose(_:)), "w", [.command, .shift])
    let edit = bar.section("Edit")
    for (title, name, key) in [
      ("Undo", "undo:", "z"), ("Redo", "redo:", "Z"), ("Cut", "cut:", "x"),
      ("Copy", "copy:", "c"), ("Paste", "paste:", "v"), ("Select All", "selectAll:", "a"),
    ] {
      edit.command(
        title, NSSelectorFromString(name), key.lowercased(),
        key == "Z" ? [.command, .shift] : .command)
    }
    edit.addItem(.separator())
    edit.command("Find on Page", #selector(Browser.findInPage), "f")
    edit.command("Find Next", #selector(Browser.findNext), "g")
    edit.command("Find Previous", #selector(Browser.findPrevious), "g", [.command, .shift])
    let view = bar.section("View")
    AppearancePreferences.shared.install(in: view)
    view.addItem(.separator())
    view.command("Zoom In", #selector(Browser.zoomIn), "=")
    view.command("Zoom Out", #selector(Browser.zoomOut), "-")
    view.command("Actual Size", #selector(Browser.resetZoom), "0")
    view.addItem(.separator())
    view.command(
      "Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control])
    let go = bar.section("Go")
    let host = NSApp as! ArteryApplication
    host.paletteItem = go.command("Command Palette", #selector(Browser.palette), "k")
    go.command("Search Open Tabs", #selector(Browser.searchTabs), "a", [.command, .shift])
    host.locationItem = go.command("Open Location", #selector(Browser.focus), "l")
    go.command("Back", #selector(Browser.back), "[")
    go.command("Forward", #selector(Browser.forward), "]")
    go.command("Reload or Stop", #selector(Browser.reload), "r")
    go.addItem(.separator())
    let engines = go.section("Search Engine")
    for (id, name) in ["DuckDuckGo", "Google", "Startpage"].enumerated() {
      let item = engines.command(name, #selector(changeProvider), target: self)
      item.tag = id
      item.state = id == UserDefaults.standard.integer(forKey: "SearchProvider") ? .on : .off
    }
    let library = bar.section("Library")
    library.command("Save or Remove Bookmark", #selector(Browser.bookmark), "d")
    library.command("Import Bookmarks…", #selector(Browser.importBookmarks))
    library.command("Export Bookmarks…", #selector(Browser.exportBookmarks))
    library.command("Undo Last Bookmark Import…", #selector(Browser.undoBookmarkImport))
    library.addItem(.separator())
    library.command("Saved Pages", #selector(Browser.savedPages), "b", [.command, .option])
    library.command("History", #selector(Browser.history), "y")
    library.command("Downloads", #selector(Browser.downloads), "l", [.command, .option])
    library.addItem(.separator())
    let pause = library.command("Pause History", #selector(toggleHistory), target: self)
    pause.state = UserDefaults.standard.bool(forKey: "PauseHistory") ? .on : .off
    library.command("Camera and Microphone…", #selector(Browser.reviewDevices))
    library.command("Manage Site Data…", #selector(Browser.manageSites))
    library.command("Clear History…", #selector(Browser.confirmClearHistory))
    let tabs = bar.section("Tabs")
    tabs.command("Pin or Unpin Tab", #selector(Browser.pinTab))
    tabs.command("Duplicate Tab", #selector(Browser.duplicateTab))
    tabs.addItem(.separator())
    tabs.command("Split View…", #selector(Browser.toggleSplit), "\\")
    tabs.command("Focus Other Pane", #selector(Browser.focusOtherPane), "\\", [.command, .option])
    tabs.command("Swap Panes", #selector(Browser.swapPanes))
    tabs.command("Equalize Panes", #selector(Browser.equalPanes))
    tabs.command("Widen Current Pane", #selector(Browser.widenPane))
    tabs.command("Narrow Current Pane", #selector(Browser.narrowPane))
    tabs.addItem(.separator())
    tabs.command("Next Tab", #selector(Browser.nextTab), "\t", .control)
    tabs.command("Previous Tab", #selector(Browser.previousTab), "\t", [.control, .shift])
    tabs.addItem(.separator())
    for n in 1...9 {
      tabs.command(n == 9 ? "Last Tab" : "Tab \(n)", #selector(Browser.selectNumber(_:)), "\(n)")
        .tag = n
    }
    let extensions = bar.section("Extensions")
    extensions.command("Open Site With Extension…", #selector(Browser.chooseExtension))
    extensions.command("Show Extension", #selector(Browser.showExtension), "e", [.command, .shift])
    extensions.command("Extension Access…", #selector(Browser.reviewExtension))
    extensions.command("Close Extension Tab", #selector(Browser.closeExtension))
    let window = bar.section("Window")
    window.command("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m")
    window.command("Zoom", #selector(NSWindow.performZoom(_:)))
    NSApp.windowsMenu = window
    NSApp.mainMenu = bar
    installTitlebarHandling()
    // A focused web view can consume key equivalents before the responder
    // chain reaches our browser commands. Give just these menus priority
    // inside Artery page views. Leave editing, sheets and popups to AppKit.
    if let pageShortcuts { NSEvent.removeMonitor(pageShortcuts) }
    // Appearance lives in the app menu. A focused page can otherwise
    // delay or consume ⌘, just as it can ⌘K in the Go menu.
    let browserMenus = [app, go, library, tabs, file, extensions, view]
    pageShortcuts = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
      guard
        event.modifierFlags.contains(.command)
          || (event.keyCode == 48 && event.modifierFlags.contains(.control)),
        let window = event.window, window === NSApp.keyWindow, window.attachedSheet == nil,
        let browser = window.windowController as? Browser,
        let page = browser.page?.view, let responder = window.firstResponder as? NSView,
        responder === page || responder.isDescendant(of: page)
      else { return event }
      #if TESTING
        (NSApp as? ArteryApplication)?.traceDispatch?("menu")
        defer { (NSApp as? ArteryApplication)?.traceDispatch?("handled") }
      #endif
      for menu in browserMenus where menu.performKeyEquivalent(with: event) { return nil }
      return event
    }
  }
  // Full-size titlebars can interpret a click as the start of a drag.
  // Forward the Metal toolbar presses to the Blood view consistently
  // across the titlebar boundary. Blood tracks releases and drags. Leave
  // native title buttons, the drag margin and hosted views to AppKit.
  private func installTitlebarHandling() {
    guard titlebarClicks == nil else { return }
    titlebarClicks = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
      guard let window = event.window, window.attachedSheet == nil else { return event }
      if let browser = window.windowController as? Browser, browser.surface.paired {
        browser.selectPane(for: event)
      }
      let root: NSView
      let editor: NSView
      let side: Bool
      if let browser = window.windowController as? Browser, !browser.paletteVisible {
        root = browser.root
        editor = browser.editorView
        side = browser.renderedLayout == .sidebar
      } else if let login = window.windowController as? SignInWindow {
        root = login.root
        editor = login.editorView
        side = false
      } else {
        return event
      }
      let point = root.convert(event.locationInWindow, from: nil)
      let y = root.isFlipped ? point.y : root.bounds.height - point.y
      guard y >= (side ? 3 : 8) && y < (side ? CGFloat(artery_top(0)) - 3 : 48),
        point.x >= (side ? CGFloat(artery_left(0)) + 8 : 86) && point.x < root.bounds.width - 8,
        let frame = root.superview,
        root.hitTest(frame.convert(event.locationInWindow, from: nil)) === editor
      else { return event }
      if !window.isKeyWindow { window.makeKeyAndOrderFront(nil) }
      // The view forwards the event to its superview after recording it.
      let movable = window.isMovable
      window.isMovable = false
      editor.mouseDown(with: event)
      window.isMovable = movable
      return nil
    }
  }

  @objc func toggleHistory(_ sender: NSMenuItem) {
    sender.state = sender.state == .on ? .off : .on
    UserDefaults.standard.set(sender.state == .on, forKey: "PauseHistory")
  }
  @objc func changeProvider(_ sender: NSMenuItem) {
    UserDefaults.standard.set(sender.tag, forKey: "SearchProvider")
    for item in sender.menu?.items ?? [] { item.state = item == sender ? .on : .off }
  }
}

extension Browser: NSMenuItemValidation {
  func validateMenuItem(_ item: NSMenuItem) -> Bool {
    switch item.action {
    case #selector(importBookmarks): return library.available && !readingBookmarks
    case #selector(exportBookmarks): return library.bookmarkCount > 0
    case #selector(undoBookmarkImport): return library.canUndoImport && !readingBookmarks
    case #selector(toggleSplit):
      item.title = surface.paired ? "Exit Split View" : "Split View…"
      return page != nil
    case #selector(focusOtherPane), #selector(swapPanes), #selector(equalPanes),
      #selector(widenPane), #selector(narrowPane):
      return surface.paired
    case #selector(chooseExtension): return canAddExtension
    case #selector(showExtension): return (page as? WebPage)?.addon != nil && page?.busy == false
    case #selector(reviewExtension), #selector(closeExtension):
      return (page as? WebPage)?.addon != nil
    default: return true
    }
  }
}
