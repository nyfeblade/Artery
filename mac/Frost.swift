import AppKit

extension NSColor {
    convenience init(_ rgb: Int, _ alpha: CGFloat = 1) {
        self.init(srgbRed: CGFloat((rgb >> 16) & 255)/255,
                  green: CGFloat((rgb >> 8) & 255)/255, blue: CGFloat(rgb & 255)/255, alpha: alpha)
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
@MainActor private var imageCache: [String:NSImage] = [:]

@MainActor
func symbol(_ name: String) -> NSImage? {
    if let image = imageCache[name] { return image }
    let image = NSImage(systemSymbolName:name,accessibilityDescription:nil)?
        .withSymbolConfiguration(.init(pointSize:13,weight:.medium))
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
    b.contentTintColor = NSColor(0x323940)
    return b
}

final class Field: NSTextField {
    var onFocus: (() -> Void)?
    override func becomeFirstResponder() -> Bool { onFocus?(); return super.becomeFirstResponder() }
    override func mouseDown(with event: NSEvent) {
        let first = currentEditor() == nil
        onFocus?()
        super.mouseDown(with: event)
        if first { selectText(nil) }
    }
    init(_ placeholder: String) {
        super.init(frame: .zero)
        font = .systemFont(ofSize: 13)
        textColor = NSColor(0x050405)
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

final class AddressBar: NSView {
    let field = Field("Search or enter address")
    let glyph = NSImageView()
    override init(frame: NSRect) {
        super.init(frame: frame)
        round(11, fill: NSColor(0xf5f5f5, 0.82), line: NSColor(0x323940, 0.10))
        glyph.image = symbol("magnifyingglass")
        glyph.contentTintColor = NSColor(0x4c4d4f)
        addSubview(glyph)
        addSubview(field)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layout() {
        super.layout()
        let large = bounds.height > 40
        let start: CGFloat = large ? 18 : 10
        glyph.frame = NSRect(x: start, y: bounds.midY-9, width: 18, height: 18)
        field.frame = NSRect(x: start+25, y: bounds.midY-(large ? 11 : 9),
                             width: bounds.width-2*start-25, height: large ? 22 : 18)
    }
}

final class Home: NSView {
    let entry = AddressBar(frame: .zero)
    let title = NSTextField(labelWithString: "Artery")
    override init(frame: NSRect) {
        super.init(frame: frame)
        title.font = .systemFont(ofSize: 37, weight: .semibold)
        title.textColor = NSColor(0x050405)
        entry.field.font = .systemFont(ofSize: 16)
        entry.round(16, fill: NSColor(0xf5f5f5, 0.96), line: NSColor(0x323940, 0.12))
        addSubview(title)
        addSubview(entry)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layout() {
        super.layout()
        let w = min(515, bounds.width-80)
        entry.frame = NSRect(x: bounds.midX-w/2, y: bounds.height*0.51, width: w, height: 56).integral
        title.frame = NSRect(x: bounds.midX-30, y: entry.frame.maxY+28, width: 164, height: 52).integral
        needsDisplay = true
    }
    override func draw(_ dirtyRect: NSRect) {
        let w = bounds.width, h = bounds.height
        let blue = NSColor(0xa7c0d9)
        NSGradient(colors: [NSColor(0xcbd9e6),NSColor(0xf0f2f4),NSColor(0xe2e9ef)])?
            .draw(in: bounds, angle: 54)
        for i in 0..<3 {
            let p = NSBezierPath()
            p.move(to: .zero)
            if i == 0 {
                p.line(to: CGPoint(x: 0, y: h*0.44))
                p.curve(to: CGPoint(x: w,y: 0), controlPoint1: CGPoint(x: w*0.29,y: h*0.46),
                        controlPoint2: CGPoint(x: w*0.69,y: h*0.37))
            } else {
                p.line(to: CGPoint(x: w*(i == 1 ? 0.24 : 0.49), y: 0))
                let offset: CGFloat = i == 1 ? 0.0 : 0.13
                p.curve(to: CGPoint(x: w,y: h*(0.425-offset)),
                        controlPoint1: CGPoint(x: w*(0.41+offset), y: h*0.21),
                        controlPoint2: CGPoint(x: w*0.78, y: h*(0.40-offset)))
                p.line(to: CGPoint(x: w,y: 0))
            }
            p.close()
            NSGradient(starting: blue.withAlphaComponent(0.52),
                       ending: NSColor(0xf5f5f5,0.86))?.draw(in: p, angle: i == 0 ? 112 : 58)
            NSColor.white.withAlphaComponent(0.40).setStroke()
            p.lineWidth = 0.9
            p.stroke()
        }
        let mark = NSBezierPath()
        for points in [[(0.0,22.0),(9,2),(13.6,2),(4.5,22)],[(7.2,22),(15,5.4),(22.7,22),(18,22),(15,15),(11.9,22)]] {
            for (idx,p) in points.enumerated() {
                let point = CGPoint(x: bounds.midX-84+p.0*1.8, y: title.frame.midY+22-p.1*1.8)
                if idx == 0 { mark.move(to: point) } else { mark.line(to: point) }
            }
            mark.close()
        }
        NSColor(0xDC1F3A).setFill()
        mark.fill()
    }
}
