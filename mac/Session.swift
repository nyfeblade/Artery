import Foundation

struct Tab: Decodable {
    let id: UInt64
    var url: String
    var title: String
    let pinned: Bool
    var caption: String {
        title.nonempty ?? URL(string: url)?.host() ?? "New tab"
    }
}

@MainActor
final class Session {
    private struct Snapshot: Decodable {
        var tabs: [Tab]
        var active: UInt64
    }
    let handle: UInt64
    private(set) var tabs: [Tab] = []
    private(set) var active: UInt64 = 0
    private let file: URL?
    private var pending: DispatchWorkItem?
    var onFailure: ((String) -> Void)?

    init(file: URL?, initial: Data? = nil) {
        self.file = file
        var data = initial ?? Data()
        if let file, let info = try? file.resourceValues(forKeys: [.fileSizeKey]),
           (info.fileSize ?? 0) <= 16_777_216 {
            data = (try? Data(contentsOf: file)) ?? Data()
        }
        handle = data.withUnsafeBytes { artery_create($0.bindMemory(to: UInt8.self).baseAddress, $0.count) }
        precondition(handle > 0)
        sync()
    }
    deinit { artery_destroy(handle) }
    var current: Tab { tabs.first { $0.id == active }! }

    func archive() -> Data {
        Data(Bridge.string { artery_save(handle, $0, $1) }.utf8)
    }
    private func sync() {
        guard let snapshot = try? JSONDecoder().decode(Snapshot.self, from: archive()) else {
            preconditionFailure("The engine returned an invalid window")
        }
        active = snapshot.active
        tabs = snapshot.tabs
    }
    private func schedule() {
        guard file != nil else { return }
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.flush() }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }
    func flush() {
        guard let file else { return }
        pending?.cancel()
        pending = nil
        do {
            let dir = file.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
            let data = archive()
            guard !data.isEmpty else { throw CocoaError(.fileWriteUnknown) }
            try data.write(to: file, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        } catch {
            onFailure?("Couldn’t save the window. Check available disk space.")
        }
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
        _ = artery_close(handle,id)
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
        artery_pin(handle,id)
        sync()
        schedule()
    }
    func select(_ id: UInt64) {
        let chosen = artery_select(handle,id)
        if chosen != 0 { active = chosen }
        schedule()
    }
    func step(forward: Bool) {
        active = artery_step(handle,forward)
        schedule()
    }
    @discardableResult
    func update(_ id: UInt64, url: URL, title: String) -> Bool {
        guard let index = tabs.firstIndex(where: { $0.id == id }), Bridge.safe(url) != nil else { return false }
        let link = url.absoluteString
        let label = String(decoding: title.utf8.prefix(1024),as: UTF8.self)
            .components(separatedBy: .controlCharacters).joined(separator: " ")
        guard link != tabs[index].url || label != tabs[index].title else { return false }
        let changed = Array(link.utf8).withUnsafeBufferPointer { input in
            Array(label.utf8).withUnsafeBufferPointer { text in
                artery_update(handle,id,input.baseAddress,input.count,text.baseAddress,text.count)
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
