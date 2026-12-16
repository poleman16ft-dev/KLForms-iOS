import Foundation

public struct Stats: Equatable {
    public var yes = 0, no = 0, na = 0, skipped = 0, unanswered = 0, notes = 0, photos = 0
}

public enum Report {
    public static func stats(_ f: Form) -> Stats {
        var s = Stats()
        let hid = hiddenFor(f.tpl, f.items)
        for it in allItems(f.tpl) {
            let d = f.items[it.id] ?? ItemData()
            if hid[it.id] != nil { s.skipped += 1; continue }
            s.photos += d.photos.count
            if !d.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { s.notes += 1 }
            if it.type == "yn" {
                switch d.ans { case "Yes": s.yes += 1; case "No": s.no += 1; case "N/A": s.na += 1; default: s.unanswered += 1 }
            } else if it.type != "np" && d.ans.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { s.unanswered += 1 }
        }
        return s
    }

    public static func infoRows(_ f: Form) -> [(String, String)] {
        var rows = f.tpl.info.enumerated().map { i, x in (x.k, i < f.info.count ? f.info[i] : "") }
        rows += f.extra.filter { !$0.k.isEmpty || !$0.v.isEmpty }.map { ($0.k.isEmpty ? "-" : $0.k, $0.v) }
        return rows
    }

    public static func preparedBy(name: String, role: String, company: String, email: String, phone: String) -> String {
        [name, role, company, email, phone].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    public static func wxText(_ f: Form, _ b: WxBlock) -> String {
        let d = f.wxData(b.uid)
        let cells = d.wx.map { c -> String in
            let p = c + [String](repeating: "", count: max(0, 5 - c.count))
            return "\(p[0]) \(p[1]) \(p[2]), wind \(p[3]), humidity \(p[4])"
        }.joined(separator: " | ")
        return "\(b.title.isEmpty ? "Weather" : b.title) (rain \(d.rain) in): \(cells)"
    }

    /// Every note on the form, in item order (skipped items left out), for the Notes summary.
    public static func notesList(_ f: Form) -> [(num: String, t: String, note: String)] {
        let hid = hiddenFor(f.tpl, f.items)
        var o: [(num: String, t: String, note: String)] = []
        for s in numbered(f.tpl) { for it in s.items {
            guard hid[it.id] == nil, let d = f.items[it.id] else { continue }
            let n = d.note.trimmingCharacters(in: .whitespacesAndNewlines)
            if !n.isEmpty { o.append((it.num, it.t, n)) }
        } }
        return o
    }
    /// The form's Location field (shown first in the Notes summary), or "".
    public static func locVal(_ f: Form) -> String {
        infoRows(f).first { $0.0.trimmingCharacters(in: .whitespaces).lowercased() == "location" && !$0.1.trimmingCharacters(in: .whitespaces).isEmpty }?.1.trimmingCharacters(in: .whitespaces) ?? ""
    }
    public static func ntShort(_ t: String) -> String { t.count > 90 ? String(t.prefix(87)) + "..." : t }

    /// Plain text report, same layout as the Android copy-text version.
    public static func text(_ f: Form, version: String = KLVersion.name, preparedBy pb: String = "", folderURL: String = "", now: String = stamp()) -> String {
        let st = stats(f)
        let hid = hiddenFor(f.tpl, f.items)
        var L: [String] = [f.title.uppercased(),
                           "Generated \(now) (app v\(version))" + (pb.isEmpty ? "" : "\nPrepared by \(pb)"),
                           "Summary: \(st.yes) Yes, \(st.no) No, " + (st.na > 0 ? "\(st.na) N/A, " : "") + "\(st.unanswered) unanswered, \(st.notes) note(s), \(st.photos) photo(s)", ""]
        let nl = notesList(f)
        if !nl.isEmpty { L.append("NOTES SUMMARY (\(nl.count))"); if !locVal(f).isEmpty { L.append(locVal(f)) }; for n in nl { L.append("- \(n.note)") }; L.append("") }
        for r in infoRows(f) where r.0 != "Included references" { L.append("\(r.0): \(r.1.isEmpty ? "-" : r.1)") }
        for b in wxAt(f.tpl, 0) { L.append(wxText(f, b)) }
        L.append("")
        for (sk, s) in numbered(f.tpl).enumerated() {
            L.append("\(s.n). \(s.title.uppercased())")
            for it in s.items {
                let d = f.items[it.id] ?? ItemData()
                L.append("\(it.num) \(it.t)")
                if let by = hid[it.id] { L.append("   Skipped (because of the answer to \(by))"); continue }
                if it.type != "np" {
                    if it.type == "yn" {
                        L.append("   Answer: " + (d.ans.isEmpty ? "(unanswered)" : d.ans) + (d.ansAt.isEmpty ? "" : " [\(d.ansAt)" + (d.ansBy.isEmpty ? "" : " by \(d.ansBy)") + "]"))
                    } else {
                        let r = d.ans.trimmingCharacters(in: .whitespacesAndNewlines)
                        L.append("   Response: " + (r.isEmpty ? "(none)" : d.ans))
                    }
                }
                if !d.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { L.append("   Note: \(d.note)") }
                if !d.photos.isEmpty {
                    L.append("   Photos: " + d.photos.map { $0.ts + ($0.by.isEmpty ? "" : " by \($0.by)") + ($0.loc.isEmpty ? "" : " @ \($0.loc)") + ($0.desc.isEmpty ? "" : " - \($0.desc)") }.joined(separator: "; ") + " (see PDF)")
                }
            }
            L.append("")
            for b in wxAt(f.tpl, sk + 1) { L.append(wxText(f, b)); L.append("") }
        }
        if !folderURL.isEmpty && st.photos > 0 { L.append("All full-size photos: \(folderURL)"); L.append("") }
        if !f.log.isEmpty {
            L.append("CHANGE LOG")
            for e in f.log.reversed().prefix(300) { L.append("\(e.t)  \(e.by.isEmpty ? "Unnamed" : e.by)  \(e.d)") }
        }
        return L.joined(separator: "\n")
    }
}
