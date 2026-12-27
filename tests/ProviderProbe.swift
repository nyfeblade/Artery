import AppKit
import Network
import WebKit

/// Test-target-only compatibility probe. The driver signs a dedicated bundle
/// with the sandbox and network client entitlements. Only pinned package samples
/// and an empty placeholder document are used. Never open a user's vault.
@available(macOS 15.4, *)
@MainActor
enum ProviderProbe {
  private static var rules: WKContentRuleList?
  private static let identifier = "dev.artery.browser.providercheck"
  private static func restrict(_ store: WKWebsiteDataStore) {
    let port = UInt16(ProcessInfo.processInfo.environment["ARTERY_REJECT_PORT"]!)!
    var proxy = ProxyConfiguration(
      httpCONNECTProxy: .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!))
    proxy.allowFailover = false
    store.proxyConfigurations = [proxy]
  }

  private static var experiment: String {
    ProcessInfo.processInfo.environment["ARTERY_PROBE_MODE"] ?? "baseline"
  }

  static func grantTestPermissions(_ context: WKWebExtensionContext) {
    guard Bundle.main.bundleIdentifier == identifier else { return }
    let permissions = context.webExtension.requestedPermissions
    if ["timers", "identity", "navigation"].contains(experiment), permissions.contains(.alarms) {
      context.setPermissionStatus(.grantedExplicitly, for: WKWebExtension.Permission.alarms)
    }
    if experiment == "navigation", permissions.contains(.webNavigation) {
      context.setPermissionStatus(.grantedExplicitly, for: WKWebExtension.Permission.webNavigation)
    }
  }

  static func isolate(_ configuration: WKWebExtensionController.Configuration) {
    guard Bundle.main.bundleIdentifier == identifier else { return }
    let base = WKWebViewConfiguration()
    base.websiteDataStore = configuration.defaultWebsiteDataStore
    restrict(base.websiteDataStore)
    base.userContentController.add(rules!)
    if ["identity", "navigation"].contains(experiment) {
      base.applicationNameForUserAgent = "Artery/0.9 (like Safari/605.1.15)"
    }
    configuration.webViewConfiguration = base
  }

  static func run() async throws {
    verify(Bundle.main.bundleIdentifier == identifier)
    let archive = Bundle.main.url(forResource: "sample", withExtension: "zip")!
    let site = URL(string: "https://example.invalid/")!
    let b = Browser(ephemeral: false)
    Application.shared.browser = b
    verify(b.store.identifier != nil)
    restrict(b.store)
    let spec = """
      [{"trigger":{"url-filter":"^https?://"},"action":{"type":"block"}},
       {"trigger":{"url-filter":"^wss?://"},"action":{"type":"block"}},
       {"trigger":{"url-filter":"^https://example[.]invalid/check$"},"action":{"type":"ignore-previous-rules"}},
       {"trigger":{"url-filter":"^https://example[.]invalid/$","resource-type":["document"]},
        "action":{"type":"ignore-previous-rules"}}]
      """
    rules = try await WKContentRuleListStore.default().compileContentRuleList(
      forIdentifier: "Offline", encodedContentRuleList: spec)
    print("STAGE package")
    fflush(stdout)
    let host = try await SiteExtension.prepare(archive: archive, for: site, owner: b)
    verify(!host.context.isLoaded && !host.context.hasAccessToPrivateData)
    verify(!host.context.hasAccessToAllURLs && !host.context.hasPermission(.tabs))
    verify(
      host.context.grantedPermissions.isEmpty && host.context.grantedPermissionMatchPatterns.isEmpty
    )
    print("STAGE load")
    fflush(stdout)
    try host.start()
    verify(host.context.hasPermission(.storage))
    verify(!host.context.hasPermission(.webRequest) && !host.context.hasPermission(.tabs))
    verify(!host.context.hasAccessToPrivateData && !host.context.hasAccessToAllURLs)
    let pageConfig = WKWebViewConfiguration()
    pageConfig.userContentController.add(rules!)
    let page = b.attach(b.session.active, config: pageConfig, addon: host)
    b.showSelected()
    page.web.loadHTMLString(
      """
      <!doctype html><meta http-equiv="Content-Security-Policy" content="default-src 'none'">
      <title>Isolated</title>
      """, baseURL: site)
    for _ in 0..<100 {
      if page.title == "Isolated" && !page.busy { break }
      try await Task.sleep(nanoseconds: 50_000_000)
    }
    guard page.title == "Isolated" && !page.busy else {
      if ProcessInfo.processInfo.environment["ARTERY_CONTROL"] == "1" {
        print(
          "Placeholder", page.failure ?? "no error", page.url == site, page.busy,
          host.context.isLoaded)
      }
      throw SiteExtension.Failure.inactive
    }
    verify(host.permits(page.url))
    print("STAGE background")
    fflush(stdout)
    var background = "none"
    if host.context.webExtension.hasBackgroundContent {
      background = "pending"
      Task {
        do {
          try await host.context.loadBackgroundContent()
          background = "loaded"
        } catch {
          background = "error-\((error as NSError).code)"
        }
      }
      for _ in 0..<50 {
        if background != "pending" { break }
        try await Task.sleep(nanoseconds: 100_000_000)
      }
    }
    try await Task.sleep(nanoseconds: 400_000_000)
    let action = host.context.action(for: host)
    let hasPopup = action?.presentsPopup == true
    let enabled = action?.isEnabled == true
    let starting = page.busy
    print("STAGE popup")
    fflush(stdout)
    b.showExtension()
    let start = Bench.now()
    var documentReady = false
    var controls = false
    var rendered = false
    var visible = false
    var login = false
    while Bench.now() - start < 6500 {
      try await Task.sleep(nanoseconds: 125_000_000)
      if host.access.status == "timeout" { break }
      guard host.popup?.isShown == true else { continue }
      visible = true
      guard hasPopup, let view = action?.popupWebView, !view.isLoading,
        view.url?.scheme == host.context.baseURL.scheme,
        view.url?.host() == host.context.baseURL.host()
      else { continue }
      // Boolean observations only. Do not return labels, inputs or text.
      let audit = """
        (() => {
          const on = el => el.getClientRects().length && getComputedStyle(el).visibility !== 'hidden';
          const buttons = [...document.querySelectorAll('button,a[href],[role=button]')].filter(on);
          return [(document.body?.innerText || "").trim().length > 0, buttons.length > 0,
            buttons.some(el => /log in|sign in|anmelden|connexion|iniciar sesi/i.test(el.innerText)) ||
              [...document.querySelectorAll('input[type=email]')].some(on)]
        })()
        """
      if let result = try? await view.evaluateJavaScript(audit) as? [Bool], result.count == 3 {
        documentReady = true
        rendered = result[0]
        controls = result[1]
        login = result[2]
        if login { break }
      }
    }
    // Classify known compatibility symptoms locally. Raw error text can
    // include URLs or script fragments. Never put it in the output.
    let symptoms: [String] = host.context.errors.map { error in
      let text = (error as NSError).localizedDescription
      if text.contains("alarms.onAlarm") { return "alarms" }
      if text.contains("device.toString") { return "device" }
      if text.contains("webNavigation.onCommitted") { return "navigation" }
      if text.contains("webRequest.onHeadersReceived") { return "request" }
      if text.contains("Notification clicked") { return "notifications" }
      if text.contains("Unable to fetch ServerConfig") { return "offline" }
      return "other"
    }
    let codes = host.context.errors.map { ($0 as NSError).code }.sorted()
    let record: [String: Any] = [
      "mode": experiment, "loaded": host.context.isLoaded, "background": background,
      "enabled": enabled, "initiallyBusy": starting, "popupDeclared": hasPopup,
      "popupShown": visible, "documentReady": documentReady, "hasText": rendered,
      "hasControls": controls, "loginAffordance": login, "contextErrorCodes": codes,
      "issues": symptoms.sorted(), "status": host.access.status,
      "alarms": host.context.hasPermission(.alarms),
      "webNavigation": host.context.hasPermission(.webNavigation),
      "webRequest": host.context.hasPermission(.webRequest),
    ]
    let report = try JSONSerialization.data(withJSONObject: record, options: .sortedKeys)
    print("PROBE", String(decoding: report, as: UTF8.self))
    fflush(stdout)
    b.shutdown()
    verify(!host.context.isLoaded)
    verify(
      host.context.grantedPermissions.isEmpty && host.context.grantedPermissionMatchPatterns.isEmpty
    )
  }
}
