import AppKit

@MainActor
final class FindBar: NSView, NSTextFieldDelegate {
  let input = Field("Find on page")
  private let result = NSTextField(labelWithString: "")
  weak var browser: Browser?
  private var revision = 0

  init(owner: Browser) {
    browser = owner
    super.init(frame: NSRect(x: 0, y: 0, width: 354, height: 42))
    round(13, fill: NSColor(0xf5f5f5), line: NSColor(0x000000, 0.14))
    layer?.shadowOpacity = 0.12
    layer?.shadowOffset = .init(width: 0, height: -3)
    layer?.shadowRadius = 10
    input.frame = NSRect(x: 14, y: 11, width: 157, height: 20)
    input.delegate = self
    input.target = self
    input.action = #selector(next)
    result.frame = NSRect(x: 175, y: 12, width: 79, height: 17)
    result.font = .systemFont(ofSize: 11)
    result.textColor = .secondaryLabelColor
    addSubview(input)
    addSubview(result)
    let controls = [
      ("chevron.up", "Previous", #selector(previous)),
      ("chevron.down", "Next", #selector(next)), ("xmark", "Close", #selector(dismiss)),
    ]
    for (i, item) in controls.enumerated() {
      let button = icon(item.0, item.1, self, item.2)
      button.frame = NSRect(x: 255 + 30 * i, y: 7, width: 28, height: 28)
      addSubview(button)
    }
    isHidden = true
  }
  required init?(coder: NSCoder) { fatalError() }
  func open() {
    isHidden = false
    window?.makeFirstResponder(input)
    input.selectText(nil)
  }
  func reset() {
    guard !isHidden else { return }
    revision += 1
    result.stringValue = ""
    isHidden = true
  }
  @objc func dismiss() {
    reset()
    window?.makeFirstResponder(browser?.page?.view)
  }
  func search(backwards: Bool) {
    guard let page = browser?.page else { return }
    let query = input.stringValue
    revision += 1
    let ticket = revision
    page.find(query, backwards: backwards) { [weak self] found in
      guard let self, self.revision == ticket else { return }
      self.result.stringValue = found || query.isEmpty ? "" : "No matches"
    }
  }
  @objc func next() { search(backwards: false) }
  @objc func previous() { search(backwards: true) }
  func controlTextDidChange(_ obj: Notification) { next() }
  func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
    if selector == #selector(NSResponder.cancelOperation(_:)) {
      dismiss()
      return true
    }
    if selector == #selector(NSResponder.insertNewline(_:)) {
      search(backwards: NSApp.currentEvent?.modifierFlags.contains(.shift) == true)
      return true
    }
    return false
  }
}

extension Browser {
  @objc func findInPage() {
    guard page != nil else { return }
    findBar.open()
  }
  @objc func findNext() { if findBar.isHidden { findInPage() } else { findBar.next() } }
  @objc func findPrevious() { if findBar.isHidden { findInPage() } else { findBar.previous() } }
  func scale(_ increase: Bool) {
    guard let page else { return }
    let percent = UInt64((page.zoom * 100).rounded())
    let nextZoom = artery_zoom(percent, increase)
    guard nextZoom > 0 else { return }
    page.zoom = CGFloat(nextZoom) / 100
  }
  @objc func zoomIn() { scale(true) }
  @objc func zoomOut() { scale(false) }
  @objc func resetZoom() { page?.zoom = 1 }
}
