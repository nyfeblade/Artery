import Foundation

@MainActor
enum Archive {
  static func run() throws {
    let fixture = URL(fileURLWithPath: "tests/fixtures/session-0.0.22.json")
    let data = try Data(contentsOf: fixture)
    let dir = URL(fileURLWithPath: ".build").appending(path: UUID().uuidString)
    let file = dir.appending(path: "session.json")
    defer { try? FileManager.default.removeItem(at: dir) }
    let previous = Session(file: file, initial: data)
    verify(previous.active == 2 && previous.tabs.count == 2)
    verify(previous.current.title == "A note — café" && previous.current.pinned)
    verify(previous.current.url == "https://example.invalid/read?item=7")
    let id = previous.open()
    verify(id == 3)
    verify(previous.flush())
    previous.finish()
    let current = Session(file: file)
    verify(current.active == id && current.tabs.count == 3)
    verify(current.tabs[0].pinned && current.tabs[0].id == 2)
    current.finish()
    print("PASS reading 0.0.22 session, next ID, atomic save and reopen")
  }
}
