import WebKit

/// Canonical origin only. No titles, paths, user info, queries or fragments
/// from the page are allowed in a permission or sign-in prompt.
struct WebOrigin: Equatable {
  let label: String

  init?(scheme: String, host: String, port: Int) {
    let scheme = scheme.lowercased()
    let host = host.lowercased()
    let local = ["127.0.0.1", "localhost", "::1", "[::1]"].contains(host)
    guard scheme == "https" || (scheme == "http" && local),
      (0...65535).contains(port), !host.isEmpty, host.utf8.count <= 253,
      host.utf8.allSatisfy({
        (97...122).contains($0) || (48...57).contains($0) || [45, 46, 58, 91, 93].contains($0)
      })
    else { return nil }
    let name = host.contains(":") && !host.hasPrefix("[") ? "[\(host)]" : host
    let standard = scheme == "https" ? 443 : 80
    label = "\(scheme)://\(name)" + (port == 0 || port == standard ? "" : ":\(port)")
  }

  init?(_ url: URL?) {
    guard let url = Bridge.safe(url), let host = url.host(), let scheme = url.scheme,
      url.port != 0
    else { return nil }
    self.init(scheme: scheme, host: host, port: url.port ?? 0)
  }

  init?(_ source: WKSecurityOrigin) {
    self.init(scheme: source.protocol, host: source.host, port: source.port)
  }
}
