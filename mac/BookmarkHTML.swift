import Darwin
import Foundation
import libxml2

// Only the file the user chose crosses this boundary. Parse a bookmark
// document as data. Never open it as a webpage, execute a script or ask
// WebKit to fetch a preview, favicon or link.
enum BookmarkHTML {
  struct Entry: Codable {
    let title, url, folder: String
  }
  struct Batch: Encodable {
    var links: [Entry] = []
    var skipped = 0
  }
  enum Issue: Error { case invalid, tooLarge, destination }
  static let maxBytes = 16 * 1024 * 1024

  static func read(_ file: URL) throws -> Data {
    guard file.isFileURL else { throw Issue.invalid }
    let access = file.startAccessingSecurityScopedResource()
    defer { if access { file.stopAccessingSecurityScopedResource() } }
    let descriptor = open(file.path, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC)
    guard descriptor >= 0 else { throw Issue.invalid }
    let input = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
    defer { try? input.close() }
    var info = stat()
    guard fstat(descriptor, &info) == 0, info.st_mode & S_IFMT == S_IFREG else {
      throw Issue.invalid
    }
    guard info.st_size <= maxBytes else { throw Issue.tooLarge }
    var bytes = Data()
    while let part = try input.read(upToCount: 64 * 1024), !part.isEmpty {
      bytes.append(part)
      if bytes.count > maxBytes { throw Issue.tooLarge }
    }
    let batch = try parse(bytes)
    let output = try JSONEncoder().encode(batch)
    guard output.count <= maxBytes else { throw Issue.tooLarge }
    return output
  }

  static func parse(_ data: Data) throws -> Batch {
    guard !data.isEmpty, data.count <= maxBytes, !data.contains(0),
      String(data: data, encoding: .utf8) != nil
    else { throw Issue.invalid }
    var tags = 0
    for byte in data where byte == 60 {
      tags += 1
      if tags > 160_000 { throw Issue.tooLarge }
    }
    let flags =
      HTML_PARSE_NONET.rawValue | HTML_PARSE_NOERROR.rawValue
      | HTML_PARSE_NOWARNING.rawValue | HTML_PARSE_IGNORE_ENC.rawValue
      | HTML_PARSE_NODEFDTD.rawValue
    guard
      let doc = data.withUnsafeBytes({ buffer in
        htmlReadMemory(
          buffer.bindMemory(to: CChar.self).baseAddress, Int32(buffer.count),
          nil, "UTF-8", Int32(flags))
      })
    else { throw Issue.invalid }
    defer { xmlFreeDoc(doc) }
    var batch = Batch()
    var bytes = 0
    var pendingFolder: String?
    var directories = [String]()
    func clean(_ node: xmlNodePtr) -> String {
      guard let content = xmlNodeGetContent(node) else { return "" }
      defer { xmlFree(content) }
      let raw = String(cString: content)
      // A newline separates path components in the archive. Control and
      // directional formatting characters from HTML cannot act as delimiters.
      let label = raw.unicodeScalars.map {
        CharacterSet.controlCharacters.contains($0) || $0.properties.isBidiControl
          ? Unicode.Scalar(" ") : $0
      }
      return String(String.UnicodeScalarView(label)).split(whereSeparator: \.isWhitespace).joined(
        separator: " ")
    }
    func link(_ node: xmlNodePtr) throws -> Entry? {
      guard let value = xmlGetProp(node, "href") else { return nil }
      defer { xmlFree(value) }
      let raw = String(cString: value).trimmingCharacters(in: .whitespacesAndNewlines)
      guard raw.utf8.count <= 4096, !raw.contains("\\"),
        raw.rangeOfCharacter(from: .controlCharacters) == nil,
        let url = Bridge.safe(URL(string: raw)), url.absoluteString.utf8.count <= 4096,
        url.port.map({ (1...65535).contains($0) }) ?? true
      else { return nil }
      let title = clean(node)
      let folder = directories.joined(separator: "\n")
      guard title.utf8.count <= 512, folder.utf8.count <= 1024 else { return nil }
      bytes += title.utf8.count + folder.utf8.count + url.absoluteString.utf8.count
      if bytes > maxBytes { throw Issue.tooLarge }
      return Entry(title: title, url: url.absoluteString, folder: folder)
    }
    // Netscape exports have H3 headings followed by DL lists. The HTML
    // parser may end DT before the nested list, so retain its heading until
    // the next list and restore the previous path when that list ends.
    func walk(_ start: xmlNodePtr?, depth: Int, list: Bool, term: Bool) throws {
      guard depth < 128 else { throw Issue.tooLarge }
      var cursor = start
      while let node = cursor {
        cursor = node.pointee.next
        guard node.pointee.type == XML_ELEMENT_NODE else { continue }
        let tag = String(cString: node.pointee.name)
        switch tag {
        case "dl":
          let folder = pendingFolder
          pendingFolder = nil
          if let folder {
            guard directories.count < 32, folder.utf8.count <= 1024 else { throw Issue.tooLarge }
            directories.append(folder)
          }
          try walk(node.pointee.children, depth: depth + 1, list: true, term: false)
          if folder != nil { directories.removeLast() }
          pendingFolder = nil
        case "h3" where list && term:
          pendingFolder = clean(node).nonempty
        case "a" where list && term:
          pendingFolder = nil
          guard batch.links.count + batch.skipped < 20000 else { throw Issue.tooLarge }
          if let entry = try link(node) { batch.links.append(entry) } else { batch.skipped += 1 }
        case "dt":
          pendingFolder = nil
          try walk(node.pointee.children, depth: depth + 1, list: list, term: true)
        case "html", "body", "p", "div":
          try walk(node.pointee.children, depth: depth + 1, list: list, term: term)
        default: continue
        }
      }
    }
    try walk(xmlDocGetRootElement(doc), depth: 0, list: false, term: false)
    guard !batch.links.isEmpty || batch.skipped > 0 else { throw Issue.invalid }
    return batch
  }

  static func render(_ archive: Data) throws -> Data {
    let links = try JSONDecoder().decode([Entry].self, from: archive)
    guard !links.isEmpty else { throw Issue.invalid }
    func escaped(_ value: String) -> String {
      value.replacingOccurrences(of: "&", with: "&amp;")
        .replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: ">", with: "&gt;")
        .replacingOccurrences(of: "\"", with: "&quot;")
        .replacingOccurrences(of: "'", with: "&#39;")
    }
    var html = """
      <!DOCTYPE NETSCAPE-Bookmark-file-1>
      <META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=UTF-8">
      <TITLE>Bookmarks</TITLE>
      <H1>Bookmarks</H1>
      <DL><p>
      """
    var path = [String]()
    for entry in links {
      guard Bridge.safe(URL(string: entry.url, encodingInvalidCharacters: false)) != nil else {
        throw Issue.invalid
      }
      let next = entry.folder.components(separatedBy: "\n").filter { !$0.isEmpty }
      let shared = zip(path, next).prefix { $0 == $1 }.count
      for _ in path.dropFirst(shared) { html += "\n</DL><p>" }
      for folder in next.dropFirst(shared) {
        html += "\n<DT><H3>\(escaped(folder))</H3>\n<DL><p>"
      }
      path = next
      html += "\n<DT><A HREF=\"\(escaped(entry.url))\">\(escaped(entry.title))</A>"
    }
    for _ in path { html += "\n</DL><p>" }
    html += "\n</DL><p>\n"
    guard html.utf8.count <= maxBytes else { throw Issue.tooLarge }
    return Data(html.utf8)
  }

  // Stage on the target volume and publish only to a fresh filename.
  static func write(_ archive: Data, to file: URL) throws {
    guard file.isFileURL else { throw Issue.destination }
    let payload = try render(archive)
    let access = file.startAccessingSecurityScopedResource()
    defer { if access { file.stopAccessingSecurityScopedResource() } }
    let staging = try FileManager.default.url(
      for: .itemReplacementDirectory, in: .userDomainMask,
      appropriateFor: file, create: true)
    defer { try? FileManager.default.removeItem(at: staging) }
    let draft = staging.appending(path: "Bookmarks.html")
    try payload.write(to: draft, options: .withoutOverwriting)
    guard chmod(draft.path, 0o600) == 0, renamex_np(draft.path, file.path, UInt32(RENAME_EXCL)) == 0
    else {
      throw Issue.destination
    }
  }
}
