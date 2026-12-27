import AppKit

extension Browser {
  func captureUI(
    _ name: String, folder: URL = URL(fileURLWithPath: ".build", isDirectory: true),
    plainAddress: Bool = false
  ) {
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
      return
    }
    if plainAddress {
      // The former field perimeter and divider must exactly match the
      // sidebar, including the filled area above and below the glyphs.
      data.withUnsafeBytes { raw in
        let pixels = raw.bindMemory(to: UInt32.self)
        let base = pixels[Int(60 * scale) * width + Int(5 * scale)]
        for y in Int(54 * scale)..<Int(112 * scale) {
          for x in Int(10 * scale)..<Int(228 * scale) {
            if y >= Int(65 * scale) && y < Int(91 * scale)
              && x >= Int(21 * scale) && x < Int(220 * scale)
            {
              continue
            }
            verify(pixels[y * width + x] == base)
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
  }
  func simulate(_ characters: String, code: UInt16, mods: NSEvent.ModifierFlags = []) {
    for type in [NSEvent.EventType.keyDown, .keyUp] {
      NSApp.postEvent(
        NSEvent.keyEvent(
          with: type, location: .zero, modifierFlags: mods,
          timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window!.windowNumber,
          context: nil, characters: characters, charactersIgnoringModifiers: characters,
          isARepeat: false, keyCode: code)!, atStart: false)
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
  override func activate(ignoringOtherApps flag: Bool) {}
  override func activate() {}
  override var keyWindow: NSWindow? {
    super.keyWindow ?? windows.first { $0.windowController is Browser }
  }
}
