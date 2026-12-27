import AppKit
import WebKit

/// Never enumerate site data until the user opens the dedicated picker.
/// The numeric choices expire when the list is replaced or dismissed.
@MainActor
final class SiteData {
  private static let cacheTypes: Set<String> = [
    WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache,
  ]
  private static let types = cacheTypes.union([
    WKWebsiteDataTypeCookies, WKWebsiteDataTypeLocalStorage, WKWebsiteDataTypeSessionStorage,
    WKWebsiteDataTypeIndexedDBDatabases, WKWebsiteDataTypeWebSQLDatabases,
    WKWebsiteDataTypeServiceWorkerRegistrations, WKWebsiteDataTypeFetchCache,
    WKWebsiteDataTypeFileSystem, WKWebsiteDataTypeMediaKeys, WKWebsiteDataTypeHashSalt,
  ])

  enum Operation: String {
    case cache = "siteCache"
    case web = "siteWeb"
    case visits = "siteVisits"
    case forget = "siteForget"
    var removesVisits: Bool { self == .visits || self == .forget }
    var title: String {
      switch self {
      case .cache: return "Clear Cache"
      case .web: return "Clear Website Data"
      case .visits: return "Remove Visits"
      case .forget: return "Forget Site"
      }
    }
  }

  @MainActor private struct Group {
    var record: WKWebsiteDataRecord?
    var types: Set<String> = []
    var hosts: Set<String> = []
    var visits = 0
    var closed = 0

    func permits(_ op: Operation) -> Bool {
      switch op {
      case .cache: return !types.isDisjoint(with: SiteData.cacheTypes)
      case .web: return record != nil
      case .visits: return !hosts.isEmpty
      case .forget: return record != nil && !hosts.isEmpty
      }
    }
    var summary: String {
      var labels = [String]()
      if types.contains(WKWebsiteDataTypeCookies) { labels.append("Cookies") }
      if !types.subtracting(SiteData.cacheTypes).subtracting([WKWebsiteDataTypeCookies]).isEmpty {
        labels.append("Storage")
      }
      if permits(.cache) { labels.append("Cache") }
      if visits > 0 { labels.append(visits == 1 ? "1 visit" : "\(visits) visits") }
      if closed > 0 { labels.append("\(closed) closed") }
      return labels.joined(separator: "  ·  ")
    }
  }
  struct Row: Encodable {
    let id: UInt64
    let name: String
    let detail: String
    let current: Bool
    let web: Bool
    let cache: Bool
    let visits: Bool
  }
  private struct Projection: Encodable {
    let rows: [Row]
    let message: String
  }

  weak var browser: Browser?
  private var generation: UInt64 = 0
  private var nextID: UInt64 = 0
  private var groups = [String: Group]()
  private var pending: Data?
  private(set) var visible = false
  private(set) var busy = false
  private(set) var rows = [Row]()
  private(set) var message = ""
  #if TESTING
    var testSheet: ((NSAlert, @escaping (Bool) -> Void) -> Void)?
  #endif

  func dismiss() {
    guard visible else { return }
    generation &+= 1
    visible = false
    busy = false
    pending = nil
    rows.removeAll()
    groups.removeAll()
    message = ""
  }

  func open() {
    dismiss()
    guard let browser else { return }
    visible = true
    busy = true
    let token = generation
    browser.store.fetchDataRecords(ofTypes: Self.types) { [weak self] records in
      guard let self, self.current(token) else { return }
      self.install(records)
    }
  }

  private func current(_ token: UInt64) -> Bool {
    guard let browser else { return false }
    return visible && generation == token && browser.paletteVisible
      && browser.paletteTab == browser.session.active && browser.pendingPalette == nil
      && !browser.focusPending
  }

  // Display the ASCII host in both the results and confirmation dialog.
  // A WebKit record remains the sole authority for WebKit deletion.
  static func name(_ display: String) -> String? {
    guard !display.isEmpty, display.utf8.count <= 1024,
      !display.contains(where: { "/\\%?#@".contains($0) || $0.isWhitespace }),
      !display.unicodeScalars.contains(where: { $0.properties.isBidiControl }),
      let url = Bridge.safe(URL(string: "https://" + display)), url.port == nil,
      let value = url.host()?.lowercased(), value.utf8.count <= 255,
      value.utf8.allSatisfy({
        (97...122).contains($0) || (48...57).contains($0) || [45, 46, 58, 91, 93, 95].contains($0)
      })
    else { return nil }
    return value
  }

  /// A visit is an exact host unless WebKit actually reports its parent
  /// group. Only match complete DNS labels and prefer the longest group.
  static func group(_ host: String, in web: Set<String>) -> String {
    if web.contains(host) || host.contains(":") || host.allSatisfy({ $0.isNumber || $0 == "." }) {
      return host
    }
    var suffix = host[...]
    while let dot = suffix.firstIndex(of: ".") {
      suffix = suffix[suffix.index(after: dot)...]
      if !suffix.contains(".") { break }
      if web.contains(String(suffix)) { return String(suffix) }
    }
    return host
  }

  private func collect(_ records: [WKWebsiteDataRecord]) -> [String: Group] {
    guard let browser else { return [:] }
    var result = [String: Group]()
    var ambiguous: Set<String> = []
    for record in records {
      guard let key = Self.name(record.displayName) else { continue }
      if result[key] != nil { ambiguous.insert(key) }
      let types = record.dataTypes.intersection(Self.types)
      if !types.isEmpty { result[key] = Group(record: record, types: types) }
    }
    for key in ambiguous { result.removeValue(forKey: key) }
    let web = Set(result.keys)
    let visits = browser.library.visitHosts()
    for (closed, names) in [(false, visits.history), (true, visits.closed)] {
      for host in names {
        guard Self.name(host) == host else { continue }
        let key = Self.group(host, in: web)
        result[key, default: Group()].hosts.insert(host)
        if closed { result[key]?.closed += 1 } else { result[key]?.visits += 1 }
      }
    }
    return result
  }

  private func install(_ records: [WKWebsiteDataRecord], result: String = "") {
    guard let browser else { return }
    busy = false
    groups = collect(records)
    let web = Set(groups.compactMap { $0.value.record == nil ? nil : $0.key })
    let host = Bridge.safe(browser.page?.url)?.host()?.lowercased() ?? ""
    let current = Self.group(host, in: web)
    var names = groups.keys.sorted()
    if let index = names.firstIndex(of: current) {
      names.remove(at: index)
      names.insert(current, at: 0)
    }
    rows = names.compactMap { name in
      guard let group = groups[name] else { return nil }
      nextID += 1
      return Row(
        id: nextID, name: name, detail: group.summary, current: name == current,
        web: group.permits(.web), cache: group.permits(.cache), visits: group.permits(.visits))
    }
    message = result
    pending = try? JSONEncoder().encode(Projection(rows: rows, message: result))
    if (pending?.count ?? Int.max) > 16_777_216 {
      rows.removeAll()
      groups.removeAll()
      message = "Couldn’t display the site list"
      pending = try? JSONEncoder().encode(Projection(rows: [], message: message))
    }
    browser.dirty = true
  }

  // AppKit callbacks can run while the desktop is borrowed by Blood.
  // Deliver their results only at the next host synchronization boundary.
  func project(_ slot: UInt64) {
    guard let data = pending else { return }
    pending = nil
    let accepted = data.withUnsafeBytes {
      artery_site_list(slot, $0.bindMemory(to: UInt8.self).baseAddress, $0.count)
    }
    if !accepted { dismiss() }
  }

  private func sheet(for name: String, group: Group, operation: Operation, privateWindow: Bool)
    -> NSAlert
  {
    let alert = NSAlert()
    alert.alertStyle = .warning
    let scope = group.record == nil ? "This host only" : "This site and its subdomains"
    let profile = privateWindow ? "this private window" : "your regular window"
    var effects = [String]()
    if operation == .cache {
      effects.append("Clear the browser cache. Keep cookies, offline storage and visits.")
    } else if operation != .visits {
      effects.append(
        "Remove cookies, site storage and caches. This can sign you out and erase offline work.")
    }
    if operation.removesVisits {
      var items = [String]()
      if group.visits > 0 {
        items.append(group.visits == 1 ? "1 history entry" : "\(group.visits) history entries")
      }
      if group.closed > 0 {
        items.append(
          group.closed == 1 ? "1 recently closed tab" : "\(group.closed) recently closed tabs")
      }
      effects.append("Remove " + items.joined(separator: " and ") + ".")
    }
    effects.append("Bookmarks and open tabs stay. Open pages can save data again.")
    alert.messageText = operation == .forget ? "Forget \(name)?" : "\(operation.title) for \(name)?"
    alert.informativeText = "\(scope) in \(profile).\n\n" + effects.joined(separator: "\n\n")
    alert.addButton(withTitle: "Cancel").keyEquivalent = "\r"
    alert.addButton(withTitle: operation.title).hasDestructiveAction = true
    return alert
  }

  func review(_ operation: Operation, id: UInt64) {
    guard current(generation), !busy, let browser, let window = browser.window,
      window.attachedSheet == nil, let row = rows.first(where: { $0.id == id }),
      let group = groups[row.name], group.permits(operation)
    else { return }
    let token = generation
    let selection = browser.selectionRevision
    let document = (browser.page as? WebPage)?.revision
    busy = true
    let dialog = sheet(
      for: row.name, group: group, operation: operation, privateWindow: browser.isPrivate)
    let reply: (Bool) -> Void = { [weak self, weak browser] accepted in
      guard let self, let browser, self.current(token) else { return }
      guard accepted else {
        self.busy = false
        return
      }
      browser.store.fetchDataRecords(ofTypes: Self.types) { [weak self, weak browser] records in
        guard let self, let browser, self.current(token) else { return }
        guard browser.selectionRevision == selection,
          (browser.page as? WebPage)?.revision == document,
          let fresh = self.collect(records)[row.name], fresh.permits(operation),
          fresh.record?.displayName == group.record?.displayName,
          !operation.removesVisits
            || (fresh.hosts == group.hosts && fresh.visits == group.visits
              && fresh.closed == group.closed),
          operation == .visits || operation == .cache || fresh.types == group.types
        else {
          self.install(records, result: "Site changed. Review it again.")
          return
        }
        self.apply(operation, name: row.name, group: fresh, records: records, token: token)
      }
    }
    #if TESTING
      if let testSheet {
        testSheet(dialog, reply)
        return
      }
    #endif
    dialog.beginSheetModal(for: window) { reply($0 == .alertSecondButtonReturn) }
  }

  private func apply(
    _ operation: Operation, name: String, group: Group,
    records: [WKWebsiteDataRecord], token: UInt64
  ) {
    guard let browser else { return }
    if operation.removesVisits && !browser.library.clearVisits(group.hosts) {
      install(records, result: "Couldn’t save history. Website data kept.")
      return
    }
    guard operation != .visits, let record = group.record else {
      install(records, result: "Visits removed")
      return
    }
    let types = operation == .cache ? group.types.intersection(Self.cacheTypes) : group.types
    let store = browser.store
    store.removeData(ofTypes: types, for: [record]) { [weak self] in
      store.fetchDataRecords(ofTypes: Self.types) { [weak self] remaining in
        guard let self, self.current(token) else { return }
        let stillPresent = remaining.contains {
          Self.name($0.displayName) == name && !$0.dataTypes.isDisjoint(with: types)
        }
        let result =
          stillPresent
          ? "Some site data remains. Close its tabs and retry."
          : operation == .cache
            ? "Browser cache cleared"
            : operation == .forget ? "Website data and visits cleared" : "Website data cleared"
        self.install(remaining, result: result)
      }
    }
  }
}
