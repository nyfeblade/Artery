import AppKit

/// Bits 0...23 contain sRGB. A zero word means "use the browser palette".
/// Choose black or white after conversion so the host name always has at
/// least 4.5:1 contrast, including on saturated and mid-tone backgrounds.
enum PageTint {
  static func encode(theme: NSColor?, background: NSColor?) -> UInt64 {
    for candidate in [theme, background] {
      guard let rgb = candidate?.usingColorSpace(.sRGB), rgb.alphaComponent >= 0.999 else {
        continue
      }
      func byte(_ value: CGFloat) -> UInt64 {
        UInt64((max(0, min(1, value)) * 255).rounded())
      }
      func linear(_ value: UInt64) -> Double {
        let c = Double(value) / 255
        return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
      }
      let r = byte(rgb.redComponent)
      let g = byte(rgb.greenComponent)
      let b = byte(rgb.blueComponent)
      let luminance = 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
      let ink: UInt64 = luminance < 0.179 ? 2 : 1
      return (ink << 24) | (r << 16) | (g << 8) | b
    }
    return 0
  }
}
