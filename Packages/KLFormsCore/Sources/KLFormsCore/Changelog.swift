import Foundation

public struct VersionEntry: Equatable { public var v: String; public var t: String; public var notes: [String] }

/// Reads CHANGELOG.md ("## v4.19.0 — 2026-12-03 20:20 CT" then "- note" lines) for the in-app version history.
public enum Changelog {
    public static func parse(_ md: String) -> [VersionEntry] {
        var out: [VersionEntry] = []
        for raw in md.replacingOccurrences(of: "\r", with: "").components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("## ") {
                let h = String(line.dropFirst(3))
                let parts = h.components(separatedBy: CharacterSet(charactersIn: "—–")).map { $0.trimmingCharacters(in: .whitespaces) }
                var v = parts.first ?? h
                var t = parts.count > 1 ? parts[1...].joined(separator: " ") : ""
                if v.contains(" - ") && t.isEmpty { let p = v.components(separatedBy: " - "); v = p[0]; t = p.dropFirst().joined(separator: " - ") }
                out.append(VersionEntry(v: v, t: t, notes: []))
            } else if line.hasPrefix("- "), !out.isEmpty {
                out[out.count - 1].notes.append(String(line.dropFirst(2)))
            }
        }
        return out
    }
}
