import AppKit

// Preferences are shared between windows, including private ones. No site
// or window data enters these defaults. Blood supplies the page insets.
@MainActor
final class AppearancePreferences: NSObject {
  enum Mode: Int, CaseIterable { case system, light, dark }
  enum Layout: Int, CaseIterable { case sidebar, top, compact }
  private let defaults: UserDefaults
  private let key = "ArteryAppearanceV1"
  private(set) var mode: Mode
  private(set) var layout: Layout
  private var previous: Layout
  private(set) var dark = false
  private(set) var contrast = false
  private var systemObservation: NSKeyValueObservation?
  private var contrastObservation: NSObjectProtocol?
  private var modeItems = [NSMenuItem]()
  private var layoutItems = [NSMenuItem]()
  private weak var compactItem: NSMenuItem?
  private let windows = NSHashTable<Browser>.weakObjects()

  #if TESTING
    static let testSuite = "dev.artery.browser.tests.look." + UUID().uuidString
    static let shared = AppearancePreferences(defaults: UserDefaults(suiteName: testSuite)!)
  #else
    static let shared = AppearancePreferences(defaults: .standard)
  #endif

  init(defaults: UserDefaults) {
    self.defaults = defaults
    let values = defaults.dictionary(forKey: key) as? [String: Int] ?? [:]
    mode = Mode(rawValue: values["mode"] ?? 0) ?? .system
    layout = Layout(rawValue: values["layout"] ?? 0) ?? .sidebar
    previous = values["previous"] == Layout.top.rawValue ? .top : .sidebar
    super.init()
    refresh()
  }

  func register(_ browser: Browser) {
    windows.add(browser)
    guard systemObservation == nil else { return }
    systemObservation = NSApp.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
      Task { @MainActor in self?.refresh() }
    }
    contrastObservation = NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil,
      queue: .main
    ) { [weak self] _ in
      Task { @MainActor in self?.refresh() }
    }
  }
  func unregister(_ browser: Browser) {
    windows.remove(browser)
  }
  private func refresh() {
    let system = NSApp.effectiveAppearance
    dark =
      mode == .dark || (mode == .system && system.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua)
    contrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    for item in modeItems { item.state = item.tag == mode.rawValue ? .on : .off }
    for item in layoutItems { item.state = item.tag == layout.rawValue ? .on : .off }
    compactItem?.title = layout == .compact ? "Leave Compact Mode" : "Enter Compact Mode"
    for browser in windows.allObjects {
      browser.surface.appearance = system
      for page in browser.pages.values { page.view.appearance = system }
      browser.dirty = true
    }
  }
  private func save() {
    defaults.set(
      ["mode": mode.rawValue, "layout": layout.rawValue, "previous": previous.rawValue], forKey: key
    )
    refresh()
  }
  func chooseMode(_ value: Int) {
    guard let next = Mode(rawValue: value) else { return }
    mode = next
    save()
  }
  func chooseLayout(_ value: Int) {
    guard let next = Layout(rawValue: value) else { return }
    if layout != .compact { previous = layout }
    layout = next
    save()
  }
  @objc func toggleCompact() {
    chooseLayout(layout == .compact ? previous.rawValue : Layout.compact.rawValue)
  }
  @objc func reset() {
    mode = .system
    layout = .sidebar
    previous = .sidebar
    defaults.removeObject(forKey: key)
    refresh()
  }
  @objc private func selectMode(_ item: NSMenuItem) { chooseMode(item.tag) }
  @objc private func selectLayout(_ item: NSMenuItem) { chooseLayout(item.tag) }

  func install(in view: NSMenu) {
    let appearance = view.section("Appearance")
    let tabs = view.section("Tab Layout")
    modeItems = ["System", "Light", "Dark"].enumerated().map { index, label in
      let item = appearance.command(label, #selector(selectMode), target: self)
      item.tag = index
      return item
    }
    layoutItems = ["Sidebar", "Top Tabs", "Compact"].enumerated().map { index, label in
      let item = tabs.command(label, #selector(selectLayout), target: self)
      item.tag = index
      return item
    }
    compactItem = view.command(
      "Enter Compact Mode", #selector(toggleCompact), "s", [.control, .command], target: self)
    refresh()
  }
}

extension Browser {
  func applyAppearance(_ style: AppearancePreferences) {
    let layout = UInt64(style.layout.rawValue)
    let x = CGFloat(artery_left(layout))
    let top = CGFloat(artery_top(layout))
    let rect = NSRect(
      x: x, y: root.isFlipped ? top : 0,
      width: root.bounds.width - x, height: root.bounds.height - top)
    if surface.frame != rect {
      surface.frame = rect
    }
    let origin = NSPoint(
      x: root.bounds.width - 382, y: root.isFlipped ? top + 10 : root.bounds.height - top - 54)
    if findBar.frame.origin != origin { findBar.setFrameOrigin(origin) }
    if renderedDark != style.dark || renderedContrast != style.contrast {
      renderedDark = style.dark
      renderedContrast = style.contrast
      if surface.paired { surface.divider.needsDisplay = true }
      let stroke = NSColor(style.dark ? 0xf5f5f5 : 0x000000, style.contrast ? 0.48 : 0.14)
      let paper = NSColor(style.dark ? 0x222222 : 0xf5f5f5)
      surface.layer?.backgroundColor = paper.cgColor
      findBar.round(13, fill: paper, line: stroke)
    }
  }

  @objc func customize() { requestPalette(5) }
}
