import Foundation

nonisolated(unsafe) private var uidCounter = 0

private func base36(_ n: UInt64) -> String { String(n, radix: 36) }

/// Same shape as the Android rnd(): time + counter + random, base 36.
public func rnd() -> String {
    uidCounter += 1
    let ms = UInt64(Date().timeIntervalSince1970 * 1000)
    let r = (0..<3).map { _ in String("0123456789abcdefghijklmnopqrstuvwxyz".randomElement()!) }.joined()
    return base36(ms) + base36(UInt64(uidCounter)) + r
}
public func newUid() -> String { "q" + rnd() }

public enum Clock {
    /// Overridable in tests.
    nonisolated(unsafe) public static var now: () -> Date = { Date() }
    nonisolated(unsafe) public static var timeZone: TimeZone = .current
}

private func fmt(_ pattern: String, _ d: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = Clock.timeZone
    f.dateFormat = pattern
    return f.string(from: d)
}

/// "2026-12-06 15:36"
public func stamp(_ d: Date = Clock.now()) -> String { fmt("yyyy-MM-dd HH:mm", d) }
/// "2026-12-06 15:36:07"
public func stampS(_ d: Date = Clock.now()) -> String { fmt("yyyy-MM-dd HH:mm:ss", d) }
/// "Dec 6, 2026"
public func today(_ d: Date = Clock.now()) -> String { fmt("MMM d, yyyy", d) }
public func timeShort(_ d: Date = Clock.now()) -> String { fmt("h:mm a", d) }
public func nowMs() -> Double { (Clock.now().timeIntervalSince1970 * 1000).rounded() }

public func slug(_ s: String) -> String {
    var out = ""
    var lastUnderscore = false
    for ch in s {
        if ch.isASCII && (ch.isLetter || ch.isNumber) { out.append(ch); lastUnderscore = false }
        else if !lastUnderscore { out.append("_"); lastUnderscore = true }
    }
    let trimmed = out.trimmingCharacters(in: CharacterSet(charactersIn: "_"))
    let r = trimmed.isEmpty ? "file" : trimmed
    return String(r.prefix(60))
}

public func clip(_ s: String?, _ n: Int) -> String { String((s ?? "").prefix(n)) }

public func jsonString<T: Encodable>(_ v: T, pretty: Bool = false) -> String {
    let e = JSONEncoder()
    e.outputFormatting = pretty ? [.prettyPrinted, .sortedKeys] : [.sortedKeys]
    guard let d = try? e.encode(v), let s = String(data: d, encoding: .utf8) else { return "" }
    return s
}
