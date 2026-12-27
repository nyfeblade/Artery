import AppKit

@MainActor
protocol FixtureWindow: AnyObject {
  var window: NSWindow? { get }
  var root: NSView { get }
  var slot: UInt64 { get }
  var isPrivate: Bool { get }
}

extension Browser: FixtureWindow {}
extension SignInWindow: FixtureWindow {
  var isPrivate: Bool { request.ephemeral }
}
extension FixtureWindow {
  @discardableResult
  func captureUI(
    _ name: String, folder: URL = URL(fileURLWithPath: ".build", isDirectory: true),
    plainAddress: Bool = false
  ) -> CGImage? {
    let scale = window!.backingScaleFactor
    let width = Int(root.bounds.width * scale)
    let height = Int(root.bounds.height * scale)
    var data = Data(count: width * height * 4)
    let n = data.withUnsafeMutableBytes {
      artery_frame(slot, $0.bindMemory(to: UInt8.self).baseAddress, $0.count)
    }
    guard n == data.count else {
      print("No offscreen Metal pixels", width, height, n)
      verify(!plainAddress)
      return nil
    }
    if plainAddress {
      // The address has no separate fill, box or hairline at the page edge.
      // Also keep the lower left corner of the sidebar free of branding.
      data.withUnsafeBytes { raw in
        let pixels = raw.bindMemory(to: UInt32.self)
        let base = pixels[Int(60 * scale) * width + Int(5 * scale)]
        if !isPrivate {
          for y in (height - Int(50 * scale))..<(height - Int(18 * scale)) {
            for x in Int(8 * scale)..<Int(135 * scale) {
              verify(pixels[y * width + x] == base)
            }
          }
        }
        let bar = pixels[Int(3 * scale) * width + Int(310 * scale)]
        for y in 0..<Int(44 * scale) {
          for x in Int(338 * scale)..<(width - Int(6 * scale)) {
            if y >= Int(9 * scale) && y < Int(35 * scale)
              && x >= Int(348 * scale) && x < width - Int(18 * scale)
            {
              continue
            }
            verify(pixels[y * width + x] == bar)
          }
        }
      }
    }
    let image = CGImage(
      width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGBitmapInfo(
        rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue
          | CGBitmapInfo.byteOrder32Little.rawValue),
      provider: CGDataProvider(data: data as CFData)!, decode: nil, shouldInterpolate: false,
      intent: .defaultIntent)!
    let rep = NSBitmapImageRep(cgImage: image)
    try! rep.representation(using: .png, properties: [:])!.write(
      to: folder.appending(path: name + ".png"))
    return image
  }
  @discardableResult
  func captureLocalPage(
    _ name: String, frame: NSRect, snapshot: NSImage, plainAddress: Bool = false,
    folder: URL = URL(fileURLWithPath: ".build", isDirectory: true),
    companion: (frame: NSRect, snapshot: NSImage)? = nil, divider: NSImage? = nil
  ) -> CGContext {
    let chrome = captureUI(name, folder: folder, plainAddress: plainAddress)!
    let url = folder.appending(path: name + ".png")
    let scale = window!.backingScaleFactor
    let page = snapshot.cgImage(forProposedRect: nil, context: nil, hints: nil)!
    let output = CGContext(
      data: nil, width: chrome.width, height: chrome.height,
      bitsPerComponent: 8, bytesPerRow: chrome.width * 4,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        | CGBitmapInfo.byteOrder32Big.rawValue)!
    output.scaleBy(x: scale, y: scale)
    output.draw(chrome, in: root.bounds)
    output.draw(page, in: NSRect(x: frame.minX, y: 0, width: frame.width, height: frame.height))
    if let companion {
      let other = companion.snapshot.cgImage(forProposedRect: nil, context: nil, hints: nil)!
      let target = NSRect(
        x: companion.frame.minX, y: 0, width: companion.frame.width, height: companion.frame.height)
      output.draw(other, in: target)
      if let divider {
        let handle = divider.cgImage(forProposedRect: nil, context: nil, hints: nil)!
        output.draw(
          handle,
          in: NSRect(x: frame.maxX, y: 0, width: target.minX - frame.maxX, height: frame.height))
      }
    }
    let rep = NSBitmapImageRep(cgImage: output.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
    return output
  }
  func simulate(_ characters: String, code: UInt16, mods: NSEvent.ModifierFlags = []) {
    for type in [NSEvent.EventType.keyDown, .keyUp] {
      (NSApp as! FixtureApplication).postKey(
        NSEvent.keyEvent(
          with: type, location: .zero, modifierFlags: mods,
          timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window!.windowNumber,
          context: nil, characters: characters, charactersIgnoringModifiers: characters,
          isARepeat: false, keyCode: code)!)
    }
  }
  func click(x: Double, y: Double) {
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
      let point = NSPoint(x: x, y: root.bounds.height - y)
      NSApp.postEvent(
        NSEvent.mouseEvent(
          with: type, location: point, modifierFlags: [],
          timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window!.windowNumber,
          context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!, atStart: false)
    }
  }
}

/// Keep the fixture in the background. Blood's normal macOS host requests
/// activation when showing a window. These overrides apply only to tests.
final class FixtureApplication: ArteryApplication {
  // AppKit can copy posted events. A private queue marker delivers the
  // exact synthetic event and keeps physical keystrokes out of every test.
  private var pending = [Int: NSEvent]()
  private var serial = 0
  private let marker: Int16 = 1793

  func postKey(_ event: NSEvent) {
    serial += 1
    pending[serial] = event
    let token = NSEvent.otherEvent(
      with: .applicationDefined, location: .zero, modifierFlags: [], timestamp: event.timestamp,
      windowNumber: event.windowNumber, context: nil, subtype: marker, data1: serial, data2: 0)!
    postEvent(token, atStart: false)
  }

  func fixtureEvent(_ event: NSEvent, dequeue: Bool) -> NSEvent? {
    switch event.type {
    case .keyDown, .keyUp, .flagsChanged: return nil
    case .applicationDefined where event.subtype.rawValue == marker:
      return dequeue ? pending.removeValue(forKey: event.data1) : pending[event.data1]
    default: return event
    }
  }

  override func setActivationPolicy(_ policy: NSApplication.ActivationPolicy) -> Bool {
    super.setActivationPolicy(.accessory)
  }
  override func activate(ignoringOtherApps flag: Bool) {}
  override func activate() {}
  override var keyWindow: NSWindow? {
    // In the background there is no key window. Mirror front-to-back
    // ordering so a newer sign-in panel takes precedence over older tabs.
    if let key = super.keyWindow { return key }
    let eligible: (NSWindow) -> Bool = {
      $0.isVisible && ($0.windowController is SignInWindow || $0.windowController is Browser)
    }
    return orderedWindows.first(where: eligible) ?? windows.first(where: eligible)
  }
}
