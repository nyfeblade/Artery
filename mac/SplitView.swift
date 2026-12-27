import AppKit

// Keep WebKit views in their existing parent when focus moves between panes.
// This preserves native text input, selections, navigation and in-page state.
@MainActor
final class PageSurface: NSView {
  private(set) weak var left: NSView?
  private(set) weak var right: NSView?
  private(set) var share: UInt64 = 500
  private(set) lazy var divider = PaneDivider(frame: .zero)
  private(set) var paired = false

  func show(_ active: NSView?, with companion: NSView?, activeOnLeft: Bool, share: UInt64) {
    let first = activeOnLeft ? active : companion
    let second = activeOnLeft ? companion : active
    let empty = active == nil
    if isHidden != empty { isHidden = empty }
    if first === left && right === second && self.share == share && paired == (second != nil) {
      return
    }
    retire(left, unless: first, or: second)
    retire(right, unless: first, or: second)
    left = first
    right = second
    self.share = share
    if paired && second == nil { divider.removeFromSuperview() }
    paired = second != nil
    guard let first else { return }
    present(first)
    if let second {
      present(second)
      if divider.superview == nil { addSubview(divider) }
      arrange()
    } else {
      if first.frame != bounds { first.frame = bounds }
    }
  }

  private func present(_ view: NSView) {
    if view.superview !== self { embed(view) }
    if view.isHidden { view.isHidden = false }
  }

  private func retire(_ view: NSView?, unless first: NSView?, or second: NSView?) {
    guard let view, view !== first, view !== second else { return }
    #if TESTING
      if Live.retainHidden {
        view.isHidden = true
        return
      }
    #endif
    view.removeFromSuperview()
  }

  override func resizeSubviews(withOldSize oldSize: NSSize) {
    if paired { arrange() } else { super.resizeSubviews(withOldSize: oldSize) }
  }

  func resize(to value: UInt64) {
    share = value
    arrange()
  }

  private func arrange() {
    guard let left, let right else { return }
    let width = CGFloat(artery_split_width(UInt64(max(0, bounds.width)), share))
    let gap = CGFloat(artery_split_gap())
    let edge = width + gap
    func place(_ view: NSView, _ x: CGFloat, _ w: CGFloat) {
      let target = NSRect(x: x, y: 0, width: max(0, w), height: bounds.height)
      if view.frame != target { view.frame = target }
    }
    place(left, 0, width)
    place(divider, width, gap)
    place(right, edge, bounds.width - edge)
  }
}

final class PaneDivider: NSView {
  private var offset: CGFloat?
  private var browser: Browser? { window?.windowController as? Browser }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .resizeLeftRight) }
  override func mouseDown(with event: NSEvent) {
    guard let browser, !browser.paletteVisible else { return }
    if event.clickCount == 2 {
      offset = nil
      browser.equalPanes()
    } else {
      offset = convert(event.locationInWindow, from: nil).x
    }
  }
  override func mouseDragged(with event: NSEvent) {
    guard let browser, let offset, let surface = superview else { return }
    let width = max(1, surface.bounds.width - frame.width)
    let x = surface.convert(event.locationInWindow, from: nil).x - offset
    browser.resizePanes(UInt64((max(0, min(width, x)) / width * 1000).rounded()))
  }
  override func mouseUp(with event: NSEvent) { offset = nil }
  override func viewDidMoveToSuperview() {
    offset = nil
    setAccessibilityElement(true)
    setAccessibilityRole(.splitter)
    setAccessibilityLabel("Page divider")
    setAccessibilityOrientation(.vertical)
    toolTip = "Drag to resize. Double-click for equal widths."
  }
  override func accessibilityPerformIncrement() -> Bool { moveDivider(100) }
  override func accessibilityPerformDecrement() -> Bool { moveDivider(-100) }
  private func moveDivider(_ delta: Int) -> Bool {
    guard let browser else { return false }
    browser.resizePanes(UInt64(max(0, Int(browser.surface.share) + delta)))
    return true
  }
  override func draw(_ dirtyRect: NSRect) {
    guard let browser else { return }
    let dark = browser.renderedDark == true
    NSColor(dark ? 0x000000 : 0xe7e7e7).setFill()
    bounds.fill()
    NSColor(dark ? 0xf5f5f5 : 0, browser.renderedContrast == true ? 0.72 : 0.29).setFill()
    NSBezierPath(
      roundedRect: NSRect(x: bounds.midX - 1, y: bounds.midY - 16, width: 2, height: 32),
      xRadius: 1, yRadius: 1
    ).fill()
  }
}

extension Browser {
  var companionID: UInt64 { artery_split_other(session.handle) }

  @objc func toggleSplit() {
    if companionID == 0 { chooseSplit() } else { exitSplit() }
  }
  @objc func chooseSplit() {
    guard page != nil else { return }
    requestPalette(12)
  }
  @objc func exitSplit() {
    guard companionID != 0 else { return }
    artery_separate(session.handle)
    showPage()
    dirty = true
  }

  func pairTab(_ id: UInt64) {
    guard page != nil, id != session.active, let tab = session.tabs.first(where: { $0.id == id }),
      pages[id] != nil || Bridge.safe(URL(string: tab.url)) != nil,
      artery_pair(session.handle, id)
    else { return }
    switchTo(id)
  }
  func pairURL(_ value: String) {
    guard page != nil, let url = Bridge.safe(URL(string: value)) else { return }
    let id = session.open(background: true)
    let p = attach(id)
    p.load(url)
    pairTab(id)
  }

  @objc func focusOtherPane() {
    let id = companionID
    if id != 0 { switchTo(id) }
  }

  @objc func swapPanes() {
    guard companionID != 0 else { return }
    artery_swap_panes(session.handle)
    showPage()
    dirty = true
  }

  @objc func equalPanes() { resizePanes(500) }
  @objc func widenPane() { resizeCurrent(100) }
  @objc func narrowPane() { resizeCurrent(-100) }

  private func resizeCurrent(_ amount: Int) {
    let delta = artery_split_left(session.handle) == session.active ? amount : -amount
    resizePanes(UInt64(max(0, Int(surface.share) + delta)))
  }

  func resizePanes(_ share: UInt64) {
    guard companionID != 0 else { return }
    artery_resize_panes(session.handle, share)
    surface.resize(to: artery_split_share(session.handle))
    dirty = true
  }

  // A click should both select the tab and reach the exact WebKit control
  // below it. Ignore browser overlays, sheets and clicks on the divider.
  func selectPane(for event: NSEvent) {
    guard surface.paired, !paletteVisible, window?.attachedSheet == nil,
      let other = pages[companionID]?.view, let parent = root.superview,
      let hit = root.hitTest(parent.convert(event.locationInWindow, from: nil)),
      hit === other || hit.isDescendant(of: other)
    else { return }
    focusOtherPane()
  }
}
