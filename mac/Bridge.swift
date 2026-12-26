import Foundation

enum Bridge {
    static func string(_ call: (UnsafeMutablePointer<UInt8>?, Int) -> UInt64) -> String {
        var data = [UInt8](repeating: 0, count: 1024)
        while true {
            let size = data.withUnsafeMutableBufferPointer { Int(call($0.baseAddress, $0.count)) }
            guard blood_last_trap_code() == 0, size >= 0, size <= 16_777_216 else { return "" }
            if size <= data.count { return String(decoding: data.prefix(size), as: UTF8.self) }
            data = [UInt8](repeating: 0, count: size)
        }
    }

    static func safe(_ url: URL?) -> URL? {
        guard let url, let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme),
              let host = url.host(), !host.isEmpty, url.user == nil, url.password == nil,
              !host.contains("%"), !url.absoluteString.contains("\\") else { return nil }
        return url
    }

    static func destination(_ query: String, provider: UInt64 = 0) -> URL? {
        guard query.utf8.count <= 32768 else { return nil }
        let result = Array(query.utf8).withUnsafeBufferPointer { input in
            string { artery_destination(input.baseAddress, input.count, provider, $0, $1) }
        }
        return safe(URL(string: result))
    }
}
