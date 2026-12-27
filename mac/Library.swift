import Foundation

/// A separate archive so saving a tab selection never rewrites the library.
/// A private window gets no file and cannot read or append normal visits.
@MainActor
final class BrowserLibrary {
  private let session: Session
  private let file: URL?
  private var pending: DispatchWorkItem?
  private var changed = false
  private(set) var reviewingImport: Bool?
  private(set) var damaged = false
  var onFailure: ((String) -> Void)?
  var available: Bool { file != nil && !damaged }

  init(session: Session, beside location: URL?) {
    self.session = session
    file = location?.deletingLastPathComponent().appending(path: "library-v1.json")
    guard let file, FileManager.default.fileExists(atPath: file.path) else { return }
    guard let bytes = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize,
      bytes <= 16_777_216, let data = try? Data(contentsOf: file)
    else {
      damaged = true
      return
    }
    damaged = !data.withUnsafeBytes { p in
      artery_read_library(session.handle, p.bindMemory(to: UInt8.self).baseAddress, p.count)
    }
  }

  func contains(_ url: URL) -> Bool {
    guard available else { return false }
    return Array(url.absoluteString.utf8).withUnsafeBufferPointer {
      artery_saved(session.handle, $0.baseAddress, $0.count)
    }
  }

  @discardableResult
  func remember(_ url: URL, title: String, save: Bool) -> Bool {
    guard available, Bridge.safe(url) != nil,
      var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
    else { return false }
    if !save {
      components.percentEncodedQuery = nil
      components.percentEncodedFragment = nil
    }
    guard let clean = Bridge.safe(components.url) else { return false }
    let caption = String(decoding: title.utf8.prefix(508), as: UTF8.self)
      .components(separatedBy: .controlCharacters).joined(separator: " ")
    let accepted = Array(clean.absoluteString.utf8).withUnsafeBufferPointer { link in
      Array(caption.utf8).withUnsafeBufferPointer { text in
        artery_remember(
          session.handle, link.baseAddress, link.count, text.baseAddress, text.count, save)
      }
    }
    if accepted { schedule() }
    return accepted
  }

  // Only publish a change to the bookmark indicator after the archive
  // commits. Roll back to the in-memory snapshot, including pending visits.
  func setBookmark(_ url: URL, title: String?) -> Bool {
    guard available else { return false }
    let before = archive()
    if let title {
      guard remember(url, title: title, save: true) else {
        onFailure?("Couldn’t save this address. Check its length or your saved page limit.")
        return false
      }
      if flush() { return true }
    } else {
      guard contains(url) else { return false }
      if remove(url, saved: true) { return true }
    }
    let restored = before.withUnsafeBytes { bytes in
      artery_read_library(session.handle, bytes.bindMemory(to: UInt8.self).baseAddress, bytes.count)
    }
    if !restored { damaged = true }
    return false
  }

  @discardableResult
  func remove(_ url: URL, saved: Bool) -> Bool {
    guard available else { return false }
    let removed = Array(url.absoluteString.utf8).withUnsafeBufferPointer {
      artery_forget(session.handle, $0.baseAddress, $0.count, saved)
    }
    if removed {
      changed = true
      return flush()
    }
    return false
  }
  var bookmarkCount: UInt64 {
    available ? artery_bookmark_count(session.handle, false) : 0
  }

  var canUndoImport: Bool {
    available && artery_bookmark_count(session.handle, true) > 0
  }

  func exportData() -> Data? {
    guard bookmarkCount > 0 else { return nil }
    let json = Bridge.string { artery_export_bookmarks(session.handle, $0, $1) }
    return json.isEmpty ? nil : Data(json.utf8)
  }

  func review(_ data: Data, undo: Bool) -> Bool {
    guard available, !undo || canUndoImport else { return false }
    discardReview()
    let ready = data.withUnsafeBytes {
      artery_stage_bookmarks(
        session.handle, undo, $0.bindMemory(to: UInt8.self).baseAddress, $0.count)
    }
    if ready { reviewingImport = undo }
    return ready
  }

  func discardReview() {
    guard reviewingImport != nil else { return }
    artery_discard_bookmarks(session.handle)
    reviewingImport = nil
  }

  // A live history write can be pending while the review panel is open.
  // Keep it in the candidate and leave its timer intact on a failed write.
  func applyReview() -> Bool {
    guard available, let file, reviewingImport != nil else { return false }
    defer { discardReview() }
    let json = Bridge.string { artery_bookmark_candidate(session.handle, $0, $1) }
    guard !json.isEmpty else {
      onFailure?("Check for changes or try a smaller bookmark file.")
      return false
    }
    let data = Data(json.utf8)
    do {
      try Session.persist(data, to: file)
    } catch {
      onFailure?("Couldn’t save the bookmark changes.")
      return false
    }
    pending?.cancel()
    pending = nil
    changed = false
    guard
      data.withUnsafeBytes({
        artery_read_library(session.handle, $0.bindMemory(to: UInt8.self).baseAddress, $0.count)
      })
    else {
      damaged = true
      onFailure?("Couldn’t reopen the saved library.")
      return false
    }
    return true
  }

  struct VisitHosts: Decodable {
    var history: [String] = []
    var closed: [String] = []
  }

  func visitHosts() -> VisitHosts {
    let json = Bridge.string { artery_visit_hosts(session.handle, $0, $1) }
    return (try? JSONDecoder().decode(VisitHosts.self, from: Data(json.utf8))) ?? VisitHosts()
  }

  func clearVisits(_ hosts: Set<String>) -> Bool {
    guard !hosts.isEmpty, let data = try? JSONEncoder().encode(hosts.sorted()) else { return false }
    return data.withUnsafeBytes { bytes in
      let input = bytes.bindMemory(to: UInt8.self)
      // Commit to disk before removing undo entries or changing live history.
      // A private window has an undo list without a library file.
      if available, let file {
        let candidate = Bridge.string {
          artery_library_without_hosts(session.handle, input.baseAddress, input.count, $0, $1)
        }
        do {
          try Session.persist(Data(candidate.utf8), to: file)
        } catch {
          onFailure?("Couldn’t save history and bookmarks.")
          return false
        }
        pending?.cancel()
        pending = nil
        changed = false
      }
      return artery_clear_hosts(session.handle, input.baseAddress, input.count)
    }
  }

  func clearHistory() -> Bool {
    guard available else { return false }
    artery_clear_history(session.handle)
    changed = true
    return flush()
  }
  private func schedule() {
    changed = true
    pending?.cancel()
    let work = DispatchWorkItem { [weak self] in self?.flush() }
    pending = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
  }
  func archive() -> Data {
    Data(Bridge.string { artery_save_library(session.handle, $0, $1) }.utf8)
  }
  @discardableResult
  func flush() -> Bool {
    guard available, let file else { return false }
    guard changed else { return true }
    pending?.cancel()
    pending = nil
    do {
      try Session.persist(archive(), to: file)
      changed = false
      return true
    } catch {
      onFailure?("Couldn’t save history and bookmarks.")
      return false
    }
  }
}
