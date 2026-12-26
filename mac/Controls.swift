import AppKit

extension NSColor {
  convenience init(_ rgb: Int, _ alpha: CGFloat = 1) {
    self.init(
      srgbRed: CGFloat((rgb >> 16) & 255) / 255,
      green: CGFloat((rgb >> 8) & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: alpha)
  }
}

extension NSView {
  func round(_ radius: CGFloat, fill: NSColor, line: NSColor = .clear) {
    wantsLayer = true
    layer?.cornerCurve = .continuous
    layer?.cornerRadius = radius
    layer?.backgroundColor = fill.cgColor
    layer?.borderColor = line.cgColor
    layer?.borderWidth = 1
  }

  func embed(_ child: NSView) {
    child.frame = bounds
    child.autoresizingMask = [.width, .height]
    addSubview(child)
  }
}

// All symbols here come from a fixed set of native controls. Loading the
// same configured images on every recycled row costs time during a jump.
@MainActor private var imageCache: [String: NSImage] = [:]

@MainActor
func symbol(_ name: String) -> NSImage? {
  if let image = imageCache[name] { return image }
  let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
    .withSymbolConfiguration(.init(pointSize: 13, weight: .medium))
  imageCache[name] = image
  return image
}

@MainActor
func icon(_ name: String, _ label: String, _ target: AnyObject, _ action: Selector) -> NSButton {
  let b = NSButton(image: symbol(name) ?? NSImage(), target: target, action: action)
  b.isBordered = false
  b.bezelStyle = .regularSquare
  b.toolTip = label
  b.setAccessibilityLabel(label)
  b.contentTintColor = NSColor(0x000000)
  return b
}

final class Field: NSTextField {
  init(_ placeholder: String) {
    super.init(frame: .zero)
    font = .systemFont(ofSize: 13)
    textColor = NSColor(0x000000)
    placeholderString = placeholder
    setAccessibilityLabel(placeholder)
    isBezeled = false
    drawsBackground = false
    focusRingType = .none
    usesSingleLineMode = true
    cell?.wraps = false
    cell?.isScrollable = true
    lineBreakMode = .byTruncatingTail
  }
  required init?(coder: NSCoder) { fatalError() }
}
