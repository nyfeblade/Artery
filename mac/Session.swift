import Foundation

struct Tab: Decodable, Equatable {
  let id: UInt64
  var url: String
  var title: String
  var pinned: Bool
  var caption: String {
    title.nonempty ?? URL(string: url)?.host() ?? "New tab"
  }
}

@MainActor
final class Session {
  enum Resume: UInt64 { case none, interrupted, backup, readOnly }
  private struct Order: Decodable {
    let ids: [UInt64]
    let pinned: Int
    let selected: Tab
  }
  private struct Snapshot: Decodable, Equatable {
    let version: UInt64
    let tabs: [Tab]
    let active: UInt64
    let next: UInt64
  }
  let handle: UInt64
  let folder: URL?
  private(set) var tabs: [Tab] = []
  private(set) var active: UInt64 = 0
  private(set) var files: SessionFiles?
  private(set) var resume = Resume.none
  private(set) var warning: String?
  private(set) var startupNotice: String?
  private var revision: UInt64 = 0
  private var changed = false
  private var pending: DispatchWorkItem?
  var onFailure: ((String) -> Void)?
  var onRecovery: (() -> Void)?

  /// Blood validates the model. The Mac parser also has to accept each
  /// stored address before a recovered tab can enter the live session.
  private static func decode(_ data: Data?) -> (UInt64, Snapshot)? {
    guard let data, data.count <= 16_777_216,
      let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data),
      snapshot.version == 1, !snapshot.tabs.isEmpty, snapshot.tabs.count <= 20_000,
      snapshot.tabs.allSatisfy({ $0.url.isEmpty || Bridge.safe(URL(string: $0.url)) != nil })
    else { return nil }
    let candidate = data.withUnsafeBytes {
      artery_restore($0.bindMemory(to: UInt8.self).baseAddress, $0.count)
    }
    guard candidate != 0 else { return nil }
    // Ambiguous input such as duplicate keys must never lead to a different
    // Swift selection and Blood selection. Normal archives match byte for byte.
    let encoded = Data(Bridge.string { artery_save(candidate, $0, $1) }.utf8)
    guard data == encoded || (try? JSONDecoder().decode(Snapshot.self, from: encoded)) == snapshot
    else {
      artery_destroy(candidate)
      return nil
    }
    return (candidate, snapshot)
  }

  init(file: URL?, initial: Data? = nil) {
    folder = file?.deletingLastPathComponent()
    var loaded: (UInt64, Snapshot)?
    if let file {
      do {
        let storage = try SessionFiles(file)
        if storage.readOnly {
          warning = "Session files unavailable. Changes won’t be saved."
        } else {
          files = storage
        }
        if let primary = Self.decode(storage.saved) {
          loaded = primary
          if storage.interrupted { resume = .interrupted }
          if storage.backup != storage.saved, storage.backup != nil {
            if let previous = Self.decode(storage.backup) {
              artery_destroy(previous.0)
            } else {
              storage.keepBackup = true
            }
          }
        } else {
          storage.keepPrimary = storage.saved != nil
          if let copy = Self.decode(storage.backup) {
            loaded = copy
            resume = .backup
          } else {
            storage.keepBackup = storage.backup != nil
            if let pending = Self.decode(storage.staged) {
              storage.promotePending = true
              loaded = pending
              resume = .backup
            } else if storage.keepPrimary || storage.keepBackup || storage.staged != nil {
              storage.keepPending = storage.staged != nil
              startupNotice = "Couldn’t restore tabs. The damaged files have been kept."
            } else {
              loaded = Self.decode(initial)
            }
          }
        }
        if storage.readOnly && loaded != nil { resume = .readOnly }
        changed =
          loaded != nil
          && (storage.saved == nil || storage.backup != storage.saved
            || storage.staged != nil || resume == .backup)
      } catch SessionFiles.Issue.busy {
        warning = "Another Artery window is using this profile. Changes won’t be saved."
      } catch {
        warning = "Profile unavailable. Changes won’t be saved."
      }
    } else {
      loaded = Self.decode(initial)
    }
    if let (candidate, snapshot) = loaded {
      handle = candidate
      tabs = snapshot.tabs
      active = snapshot.active
    } else {
      handle = artery_create(nil, 0)
      precondition(handle > 0)
      sync()
    }
    if current.url.isEmpty {
      if resume == .backup { startupNotice = "Tabs restored from a local copy." }
      resume = .none
    }
    if changed { schedule() }
  }

  func continueBrowsing() { resume = .none }
  deinit { artery_destroy(handle) }
  var current: Tab { tabs.first { $0.id == active }! }

  func archive() -> Data {
    Data(Bridge.string { artery_save(handle, $0, $1) }.utf8)
  }
  private func sync() {
    let bytes = Data(Bridge.string { artery_order(handle, $0, $1) }.utf8)
    guard let order = try? JSONDecoder().decode(Order.self, from: bytes) else {
      preconditionFailure("The engine returned an invalid tab order")
    }
    let previous = Dictionary(uniqueKeysWithValues: tabs.map { ($0.id, $0) })
    active = order.selected.id
    tabs = order.ids.enumerated().map { index, id in
      if id == active { return order.selected }
      // Pin, close and reopen can only introduce a new foreground tab.
      var tab = previous[id]!
      tab.pinned = index < order.pinned
      return tab
    }
  }
  private func schedule() {
    guard files != nil else { return }
    changed = true
    pending?.cancel()
    revision &+= 1
    let work = DispatchWorkItem { [weak self] in self?.autosave() }
    pending = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
  }
  // Serialize the live Blood model only on the main thread. File reads,
  // staging and renames run on one ordered queue, never on the input path.
  private func autosave() {
    guard let files, changed else { return }
    pending = nil
    let ticket = revision
    let data = archive()
    files.saveLater(data) { [weak self] success in
      guard let self, ticket == self.revision, self.files === files else { return }
      self.recordSave(success, empty: data.isEmpty)
    }
  }

  private func recordSave(_ success: Bool, empty: Bool) {
    changed = !success
    if success {
      if warning != nil {
        warning = nil
        onRecovery?()
      }
      return
    }
    let message =
      empty
      ? "Session too large to save. Close some tabs to retry."
      : "Couldn’t save tabs. Check the session files and available space."
    warning = message
    onFailure?(message)
  }

  static func persist(_ data: Data, to file: URL) throws {
    let dir = file.deletingLastPathComponent()
    try FileManager.default.createDirectory(
      at: dir, withIntermediateDirectories: true,
      attributes: [.posixPermissions: 0o700])
    guard !data.isEmpty else { throw CocoaError(.fileWriteUnknown) }
    try data.write(to: file, options: .atomic)
    try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
  }
  @discardableResult
  func flush() -> Bool {
    pending?.cancel()
    pending = nil
    guard let files else { return warning == nil }
    guard changed else { return true }
    revision &+= 1
    let data = archive()
    let success = files.saveNow(data)
    recordSave(success, empty: data.isEmpty)
    return success
  }

  func finish() {
    let ok = flush()
    files?.finish(clean: ok && resume == .none)
    files = nil
  }
  @discardableResult
  func open(background: Bool = false) -> UInt64 {
    let id = artery_open(handle, background)
    tabs.append(Tab(id: id, url: "", title: "", pinned: false))
    if !background { active = id }
    schedule()
    return id
  }
  func close(_ id: UInt64) {
    _ = artery_close(handle, id)
    sync()
    schedule()
  }
  func reopen() -> Bool {
    guard artery_reopen(handle) != 0 else { return false }
    sync()
    schedule()
    return true
  }
  func pin(_ id: UInt64) {
    artery_pin(handle, id)
    sync()
    schedule()
  }
  func select(_ id: UInt64) {
    let chosen = artery_select(handle, id)
    if chosen != 0 { active = chosen }
    schedule()
  }
  func step(forward: Bool) {
    active = artery_step(handle, forward)
    schedule()
  }
  @discardableResult
  func update(_ id: UInt64, url: URL, title: String) -> Bool {
    guard let index = tabs.firstIndex(where: { $0.id == id }), Bridge.safe(url) != nil else {
      return false
    }
    let link = url.absoluteString
    let label = String(decoding: title.utf8.prefix(1024), as: UTF8.self)
      .components(separatedBy: .controlCharacters).joined(separator: " ")
    guard link != tabs[index].url || label != tabs[index].title else { return false }
    let changed = Array(link.utf8).withUnsafeBufferPointer { input in
      Array(label.utf8).withUnsafeBufferPointer { text in
        artery_update(handle, id, input.baseAddress, input.count, text.baseAddress, text.count)
      }
    }
    if changed {
      tabs[index].url = link
      tabs[index].title = label
      schedule()
    }
    return changed
  }
}
