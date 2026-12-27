import Darwin
import Foundation

/// One writer owns the regular profile. A nonempty lock file means the
/// preceding writer did not complete a clean shutdown. Never unlink the lock
/// while another process might have a descriptor for it.
/// The session sets recovery flags before the first save. After that handoff
/// only the serial writer touches file state. Shutdown joins it before closing.
final class SessionFiles: @unchecked Sendable {
  private let writer = DispatchQueue(label: "dev.artery.browser.session", qos: .utility)
  enum Issue: Error { case busy, unavailable, changed }
  private static let limit = 16_777_216
  private var lock: Int32 = -1
  private let primary: URL
  private let mirror: URL
  private let pending: URL
  private(set) var interrupted = false
  private(set) var saved: Data?
  private(set) var backup: Data?
  private(set) var staged: Data?
  private(set) var readOnly = false
  var promotePending = false
  var keepPending = false
  var keepPrimary = false
  var keepBackup = false
  #if TESTING
    var checkpoint: ((String) throws -> Void)?
  #endif

  init(_ file: URL) throws {
    primary = file
    mirror = file.appendingPathExtension("recovery")
    pending = file.appendingPathExtension("pending")
    try FileManager.default.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true,
      attributes: [.posixPermissions: 0o700])
    let path = file.appendingPathExtension("open").path
    let fd = Darwin.open(path, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK, 0o600)
    guard fd >= 0 else { throw Issue.unavailable }
    lock = fd
    var info = stat()
    guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG,
      info.st_nlink == 1, info.st_size <= 1
    else { throw Issue.unavailable }
    guard flock(fd, LOCK_EX | LOCK_NB) == 0 else { throw Issue.busy }
    guard fstat(fd, &info) == 0 else { throw Issue.unavailable }
    interrupted = info.st_size != 0
    saved = candidate(primary)
    backup = candidate(mirror)
    staged = candidate(pending)
    if !readOnly && ftruncate(fd, 1) != 0 { throw Issue.unavailable }
  }

  private func candidate(_ url: URL) -> Data? {
    do { return try Self.read(url) } catch {
      // Still allow the other copy to be opened without touching this one.
      readOnly = true
      return nil
    }
  }

  deinit { if lock >= 0 { Darwin.close(lock) } }

  func finish(clean: Bool) {
    writer.sync {
      guard lock >= 0 else { return }
      if clean { _ = ftruncate(lock, 0) }
      Darwin.close(lock)
      lock = -1
    }
  }

  /// A missing file is the only case that can silently become a new file.
  static func read(_ url: URL) throws -> Data? {
    let fd = Darwin.open(url.path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK)
    if fd < 0 && errno == ENOENT { return nil }
    guard fd >= 0 else { throw Issue.unavailable }
    let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    defer { try? handle.close() }
    var info = stat()
    guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_nlink == 1,
      info.st_size >= 0, info.st_size <= limit
    else { throw Issue.unavailable }
    let data = try handle.read(upToCount: Int(info.st_size) + 1) ?? Data()
    guard data.count == info.st_size else { throw Issue.changed }
    return data
  }

  /// Write a sibling first, so a short write never truncates a committed file.
  private static func stage(_ data: Data, at path: URL) throws {
    guard data.count <= limit else { throw Issue.unavailable }
    let fd = Darwin.open(path.path, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC | O_NOFOLLOW, 0o600)
    guard fd >= 0 else { throw Issue.unavailable }
    let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    do {
      try handle.write(contentsOf: data)
      try handle.close()
    } catch {
      try? handle.close()
      try? FileManager.default.removeItem(at: path)
      throw error
    }
  }

  private func preserve(_ data: Data?, at file: URL) throws {
    guard let data else { return }
    let copy = file.appendingPathExtension("unreadable-" + UUID().uuidString)
    try Self.stage(data, at: copy)
  }

  func saveLater(_ bytes: Data, then done: @escaping @MainActor @Sendable (Bool) -> Void) {
    writer.async { [self] in
      let ok = (try? commit(bytes)) != nil
      DispatchQueue.main.async { done(ok) }
    }
  }

  func saveNow(_ bytes: Data) -> Bool {
    writer.sync { (try? commit(bytes)) != nil }
  }

  private func commit(_ bytes: Data) throws {
    guard lock >= 0, !readOnly, !bytes.isEmpty, bytes.count <= Self.limit else {
      throw Issue.unavailable
    }
    // Do not silently clobber a replacement by another program while open.
    guard try Self.read(primary) == saved, try Self.read(mirror) == backup,
      try Self.read(pending) == staged
    else { throw Issue.changed }
    if keepPrimary {
      try preserve(saved, at: primary)
      keepPrimary = false
    }
    if keepBackup {
      try preserve(backup, at: mirror)
      keepBackup = false
    }
    if let stage = staged {
      if promotePending {
        // Never unlink the only good copy, even if the next write fails.
        guard Darwin.rename(pending.path, primary.path) == 0 else { throw Issue.unavailable }
        saved = stage
        promotePending = false
      } else {
        if keepPending { try preserve(stage, at: pending) }
        try FileManager.default.removeItem(at: pending)
        keepPending = false
      }
      staged = nil
    }
    // Recovery is a second copy of the latest state. Do not accumulate
    // generations of closed tabs in a browsing history outside the library.
    if saved != bytes {
      try replace(primary, with: bytes)
      saved = bytes
      #if TESTING
        try checkpoint?("primary")
      #endif
    }
    if backup != bytes {
      try replace(mirror, with: bytes)
      backup = bytes
    }
  }

  private func replace(_ url: URL, with bytes: Data) throws {
    try Self.stage(bytes, at: pending)
    staged = bytes
    #if TESTING
      try checkpoint?(url == primary ? "staged" : "mirroring")
    #endif
    guard Darwin.rename(pending.path, url.path) == 0 else { throw Issue.unavailable }
    staged = nil
  }
}
