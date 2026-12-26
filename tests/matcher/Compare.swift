import Foundation

// Both implementations consume normalized UTF-8 and write a score per row.
// This comparison deliberately excludes title preparation, ordering and UI.
func fuzzy(_ label: [UInt8], _ query: [UInt8]) -> UInt64 {
  if query.isEmpty { return 1 }
  if query.count > label.count { return 0 }
  return label.withUnsafeBufferPointer { text in
    query.withUnsafeBufferPointer { q in
      #if SHORT_LABELS || INLINE_COMPARE
        // For short labels, skip the general substring routine. If the first
        // byte never occurs, a noncontiguous match is also impossible.
        var seen = false
        for i in 0...(text.count - q.count) where text[i] == q[0] {
          seen = true
          #if INLINE_COMPARE
            var k = 1
            while k < q.count && text[i + k] == q[k] { k += 1 }
            let match = k == q.count
          #else
            let match = q.count == 1 || memcmp(text.baseAddress! + i, q.baseAddress!, q.count) == 0
          #endif
          if match {
            if i == 0 { return text.count == q.count ? 500 : 400 }
            return 300
          }
        }
        if !seen { return 0 }
      #else
        if memcmp(text.baseAddress!, q.baseAddress!, q.count) == 0 {
          return text.count == q.count ? 500 : 400
        }
        if memmem(text.baseAddress!, text.count, q.baseAddress!, q.count) != nil { return 300 }
      #endif
      if q.count > 64 { return 0 }
      var j = 0
      var bonus = 0
      var previous = 0
      var gap = 0
      var boundary = true
      for i in 0..<text.count {
        let b = text[i]
        if b == q[j] {
          if boundary { bonus += 12 }
          if j > 0 {
            gap += i - previous - 1
            if i == previous + 1 { bonus += 8 }
          }
          previous = i
          j += 1
          if j == q.count {
            if gap > 36 { return 0 }
            return UInt64(100 + min(90, bonus) - gap)
          }
        }
        boundary = b == 32 || b == 46 || b == 45 || b == 47 || b == 95
      }
      return 0
    }
  }
}

@inline(never)
func swiftScores(_ rows: [[UInt8]], _ q: [UInt8], _ out: inout [UInt64]) {
  for i in rows.indices { out[i] = fuzzy(rows[i], q) }
}

func run(_ count: Int) -> [String: Any] {
  let bases = [
    "pull request review", "workspace", "design notes — café", "password settings",
    "quarterly planning", "new tab", "swift build", "bookmarks", "music and video",
    "web standards", "rust compiler", "timeline", "documents", "my account",
  ]
  let labels = (0..<count).map { "\(bases[$0%bases.count]) \($0+1)" }
  let all = Array(labels.joined(separator: "\n").utf8)
  let rows = labels.map { Array($0.utf8) }
  let queries = [
    "", "w", "wo", "wor", "work", "42", "pln", "prr", "review", "video",
    "pull request review 1", "cat", "café", "book", "missing", "bkm", "new tab",
  ].map { Array($0.utf8) }
  let handle = all.withUnsafeBufferPointer { probe_create($0.baseAddress, $0.count) }
  precondition(handle != 0)
  defer { probe_free(handle) }
  var blood = Array(repeating: UInt64(0), count: count)
  var swift = blood
  func bloodScores(_ query: [UInt8]) {
    let n = query.withUnsafeBufferPointer { q in
      blood.withUnsafeMutableBufferPointer { out in
        probe_scores(handle, q.baseAddress, q.count, out.baseAddress, out.count)
      }
    }
    precondition(n == count)
  }
  for q in queries {
    bloodScores(q)
    swiftScores(rows, q, &swift)
    precondition(blood == swift, "Scorers disagree on \(String(decoding:q,as:UTF8.self))")
  }
  let repeats = 6
  var observed: UInt64 = 0
  func time(_ native: Bool) -> Double {
    let start = DispatchTime.now().uptimeNanoseconds
    for r in 0..<repeats {
      for (i, q) in queries.enumerated() {
        if native {
          swiftScores(rows, q, &swift)
          observed &+= swift[(i + r) % count]
        } else {
          bloodScores(q)
          observed &+= blood[(i + r) % count]
        }
      }
    }
    let dt = DispatchTime.now().uptimeNanoseconds - start
    return Double(dt) / Double(repeats * queries.count) / 1000
  }
  var native = [Double]()
  var embedded = [Double]()
  for i in 0..<46 {
    let a = time(i % 2 == 0)
    let b = time(i % 2 != 0)
    if i >= 6 {
      native.append(i % 2 == 0 ? a : b)
      embedded.append(i % 2 == 0 ? b : a)
    }
  }
  func median(_ v: [Double]) -> Double {
    let s = v.sorted()
    return (s[19] + s[20]) / 2
  }
  print(
    String(
      format:
        "%d matching scores verified. %d labels per query. Median batch average in µs. Blood %.2f, Swift %.2f.",
      count * queries.count, count, median(embedded), median(native)))
  return [
    "labels": count, "queries": queries.count, "repeatsPerBatch": repeats, "checksum": observed,
    "bloodUsPerQuery": embedded, "swiftUsPerQuery": native,
  ]
}

blood_thread_enter()
let result = [run(100), run(1000)]
blood_thread_leave()
try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys]).write(
  to: URL(fileURLWithPath: "comparison.json"))
