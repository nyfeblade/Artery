import AppKit
import WebKit

/// A transfer belongs to its window, independent of the tab that started it.
/// The list lives in memory. Only a name and a display summary cross into UI.
@MainActor
final class Transfers: NSObject, WKDownloadDelegate {
  enum Status: String { case choosing, saving, stopping, cancelled, saved, failed }
  private final class Entry {
    let id: UInt64
    var task: WKDownload?
    var path: URL?
    var staging: URL?
    func discardStaging() {
      guard let staging else { return }
      self.staging = nil
      // The new directory belongs to this transfer alone. Avoid recursive
      // deletion and never delete the user's chosen destination.
      _ = unlink(staging.path)
      _ = rmdir(staging.deletingLastPathComponent().path)
    }
    var label = "Download"
    var status = Status.choosing
    var expected: Int64 = -1
    var detail = ""
    init(_ id: UInt64, _ task: WKDownload) {
      self.id = id
      self.task = task
    }
  }
  struct Row: Encodable {
    let id: UInt64
    let label: String
    let status: String
    let detail: String
    let percent: UInt64
  }
  private struct List: Encodable { let rows: [Row] }

  private var entries: [Entry] = []
  private var serial: UInt64 = 0
  private var refresh: Timer?
  private var lastProjection: Data?
  private var needsUpdate = false
  weak var browser: Browser?
  var reveal: (URL) -> Void = { NSWorkspace.shared.activateFileViewerSelecting([$0]) }
  var downloading: Bool { entries.contains { $0.status == .saving || $0.status == .stopping } }
  var activeCount: Int { entries.count { $0.task != nil } }
  var visible = false {
    didSet {
      lastProjection = nil
      scheduleRefresh()
    }
  }
  #if TESTING
    var fixtureDirectory: URL?
    var fixtureName: String? = "download.txt"
    private(set) var fixtureChoices = 0
    private(set) var fixtureStaging: [URL] = []
    var confirmFixture: ((Int, Bool, @escaping () -> Void) -> Void)?
  #endif

  private func scheduleRefresh() {
    refresh?.invalidate()
    refresh = nil
    guard visible else { return }
    needsUpdate = true
    guard entries.contains(where: { $0.status == .saving }) else { return }
    let timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated {
        self?.needsUpdate = true
        self?.browser?.dirty = true
      }
    }
    timer.tolerance = 0.04
    refresh = timer
  }

  func rows() -> [Row] {
    entries.compactMap { item in
      guard item.status != .choosing else { return nil }
      var detail = item.detail
      var percent: UInt64 = 101
      if item.status == .saving, let progress = item.task?.progress {
        let done = max(0, progress.completedUnitCount)
        let total = progress.totalUnitCount > 0 ? progress.totalUnitCount : item.expected
        let received = ByteCountFormatter.string(fromByteCount: done, countStyle: .file)
        if total > 0 {
          percent = UInt64(min(100, 100 * Double(done) / Double(total)))
          let size = ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
          detail = "\(percent)%  ·  \(received) of \(size)"
        } else {
          detail = "\(received) received"
        }
      }
      return Row(
        id: item.id, label: item.label, status: item.status.rawValue, detail: detail,
        percent: percent)
    }
  }

  // Called only outside the event poll, after Blood returns the window.
  func project(_ slot: UInt64) {
    guard visible, needsUpdate else { return }
    needsUpdate = false
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    guard let data = try? encoder.encode(List(rows: rows())), data != lastProjection else { return }
    if data.withUnsafeBytes({
      artery_downloads(slot, $0.bindMemory(to: UInt8.self).baseAddress, $0.count)
    }) {
      lastProjection = data
    }
  }

  private func changed() {
    scheduleRefresh()
    browser?.dirty = true
  }

  func begin(_ download: WKDownload) {
    guard let browser, let page = browser.page, browser.window != nil,
      download.webView === page.view,
      browser.window?.attachedSheet == nil, activeCount < 8
    else {
      download.cancel(nil)
      self.browser?.notify("Couldn’t start another download. Try again in a moment.")
      return
    }
    serial += 1
    entries.insert(Entry(serial, download), at: 0)
    download.delegate = self
  }

  /// A site can supply the suggestion. Drop paths, hidden-file prefixes,
  /// controls and bidirectional formatting before showing a native sheet.
  static func suggestion(_ raw: String) -> String {
    let leaf = (raw.replacingOccurrences(of: "\\", with: "/") as NSString).lastPathComponent
    var name = String(
      leaf.unicodeScalars.filter {
        !CharacterSet.controlCharacters.contains($0) && !CharacterSet.newlines.contains($0)
          && !$0.properties.isBidiControl && $0 != ":" && $0 != "/"
      }
    ).trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ".")))
    if name.utf8.count > 240 { name = "Download" }
    return name.nonempty ?? "Download"
  }

  func download(
    _ download: WKDownload, decideDestinationUsing response: URLResponse,
    suggestedFilename: String, completionHandler: @escaping (URL?) -> Void
  ) {
    guard let item = entries.first(where: { $0.task === download && $0.status == .choosing }) else {
      completionHandler(nil)
      return
    }
    item.label = Self.suggestion(suggestedFilename)
    item.expected = response.expectedContentLength
    guard let window = browser?.window, window.attachedSheet == nil,
      let page = browser?.page, download.webView === page.view
    else {
      entries.removeAll { $0 === item }
      completionHandler(nil)
      return
    }
    let selected = browser?.selectionRevision
    let choose: (URL?) -> Void = { [weak self] url in
      guard let self, self.entries.contains(where: { $0 === item }), item.status == .choosing,
        let url, url.isFileURL, self.browser?.window === window,
        self.browser?.selectionRevision == selected
      else {
        self?.entries.removeAll { $0 === item }
        completionHandler(nil)
        return
      }
      item.label = Self.suggestion(url.lastPathComponent)
      // WKDownload needs a new destination. Never unlink an existing file.
      guard !FileManager.default.fileExists(atPath: url.path) else {
        self.finish(item, .failed, "Name already in use. Choose a different name.")
        completionHandler(nil)
        return
      }
      // An interrupted WKDownload can leave a partial file behind. Stage
      // on the destination volume, then publish by exclusive rename.
      let staging: URL
      do {
        let directory = try FileManager.default.url(
          for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: url, create: true)
        staging = directory.appending(path: "payload")
      } catch {
        self.finish(item, .failed, "Can’t prepare this location. Choose another folder.")
        completionHandler(nil)
        return
      }
      item.staging = staging
      #if TESTING
        self.fixtureStaging.append(staging)
      #endif
      item.path = url
      item.status = .saving
      self.changed()
      self.browser?.notify("Downloading \(item.label)…")
      completionHandler(staging)
    }
    #if TESTING
      if let directory = fixtureDirectory, response.url?.host() == "127.0.0.1" {
        fixtureChoices += 1
        choose(fixtureName.map { directory.appending(path: $0) })
        return
      }
    #endif
    let panel = NSSavePanel()
    panel.canCreateDirectories = true
    panel.canSelectHiddenExtension = false
    panel.isExtensionHidden = false
    panel.nameFieldStringValue = item.label
    panel.message = "Save a download from \(response.url?.host() ?? "this page")"
    panel.beginSheetModal(for: window) { result in choose(result == .OK ? panel.url : nil) }
  }

  func perform(_ command: String, id: UInt64) {
    guard visible else { return }
    if command == "clearDownloads" {
      entries.removeAll { $0.task == nil }
      changed()
      return
    }
    guard let item = entries.first(where: { $0.id == id }) else { return }
    switch command {
    case "cancelDownload" where item.status == .saving:
      guard let task = item.task else { return }
      item.status = .stopping
      item.detail = "Cancelling…"
      changed()
      task.cancel { [weak self, weak item] _ in
        guard let self, let item, item.status == .stopping else { return }
        self.finish(item, .cancelled, "Cancelled")
      }
    case "forgetDownload" where item.task == nil:
      entries.removeAll { $0 === item }
      changed()
    case "revealDownload" where item.status == .saved:
      guard let path = item.path, FileManager.default.fileExists(atPath: path.path) else {
        item.status = .failed
        item.detail = "File moved or unavailable"
        changed()
        return
      }
      reveal(path)
    default: break
    }
  }

  private func finish(_ item: Entry, _ status: Status, _ detail: String) {
    guard item.task != nil else { return }
    item.discardStaging()
    item.status = status
    item.detail = detail
    item.task = nil
    if status != .saved { item.path = nil }
    var retained = 0
    entries.removeAll {
      guard $0.task == nil else { return false }
      retained += 1
      return retained > 32
    }
    changed()
    switch status {
    case .saved: browser?.notify("Saved \(item.label)")
    case .cancelled: browser?.notify("Download cancelled")
    case .failed: browser?.notify("Download failed. \(detail)")
    default: break
    }
  }

  func downloadDidFinish(_ download: WKDownload) {
    guard let item = entries.first(where: { $0.task === download }),
      let staging = item.staging, let path = item.path
    else { return }
    if item.status == .stopping {
      finish(item, .cancelled, "Cancelled")
      return
    }
    guard renamex_np(staging.path, path.path, UInt32(RENAME_EXCL)) == 0 else {
      let reason =
        errno == EEXIST
        ? "Name already in use. Choose a different name."
        : "Couldn’t save the file here. Choose another folder."
      finish(item, .failed, reason)
      return
    }
    let count = download.progress.completedUnitCount
    let detail =
      count > 0
      ? "Saved  ·  " + ByteCountFormatter.string(fromByteCount: count, countStyle: .file) : "Saved"
    finish(item, .saved, detail)
  }

  func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
    guard let item = entries.first(where: { $0.task === download }) else { return }
    if item.status == .stopping || (error as? URLError)?.code == .cancelled {
      finish(item, .cancelled, "Cancelled")
    } else {
      finish(item, .failed, "Download interrupted. Try again from the page.")
    }
  }

  var activeIDs: Set<ObjectIdentifier> {
    Set(entries.compactMap { $0.task.map(ObjectIdentifier.init) })
  }

  func confirmStop(_ count: Int, quit: Bool, stop: @escaping () -> Void) {
    guard let window = browser?.window, window.attachedSheet == nil else { return }
    #if TESTING
      if let confirmFixture {
        confirmFixture(count, quit, stop)
        return
      }
    #endif
    let alert = NSAlert()
    alert.messageText =
      quit ? "Quit and stop downloading?" : "Close this window and stop downloading?"
    alert.informativeText =
      count == 1
      ? "One download is still in progress. You’ll need to start it again."
      : "\(count) downloads are still in progress. You’ll need to start them again."
    alert.addButton(withTitle: "Keep Downloading")
    alert.addButton(withTitle: quit ? "Stop and Quit" : "Stop and Close").hasDestructiveAction =
      true
    alert.beginSheetModal(for: window) { result in
      if result == .alertSecondButtonReturn { stop() }
    }
  }

  func shutdown() {
    visible = false
    browser = nil
    let remaining = entries
    entries.removeAll()
    for item in remaining {
      item.task?.delegate = nil
      item.task?.cancel(nil)
      item.discardStaging()
    }
  }
}
