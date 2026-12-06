import Foundation

/// Template changes -> offer to update forms already started (Android v4.13), incl. the shared-form policy (v4.14).
public enum TplUpdate {
    public static func sig(_ t: Template) -> String {
        var parts: [String] = []
        for s in t.sections {
            parts.append("S|\(s.title)|\(s.sub)|\(s.warn)")
            for q in s.items { parts.append("Q|\(q.uid)|\(q.t)|\(q.type)|\(q.na ? 1 : 0)|\(q.skip.asString)") }
        }
        for i in t.info { parts.append("I|\(i.k)|\(i.v)") }
        for b in wxBlocks(t) { parts.append("W|\(b.uid)|\(b.at)|\(b.title)") }
        var h: UInt32 = 5381
        for u in parts.joined(separator: "\n").utf16 { h = (h &* 33) ^ UInt32(u) }
        return String(h)
    }

    private static func qs(_ t: Template) -> [String: (t: String, n: String)] {
        var m: [String: (String, String)] = [:]
        for (si, s) in t.sections.enumerated() { for (qi, q) in s.items.enumerated() { m[q.uid] = (q.t, "\(si + 1).\(qi + 1)") } }
        return m
    }

    public static func diff(_ f: Form, _ nt: Template) -> String {
        let a = qs(f.tpl), b = qs(nt)
        var add = 0, rem = 0, chg = 0, mv = 0
        for (u, nb) in b { if let na = a[u] { if na.t != nb.t { chg += 1 } else if na.n != nb.n { mv += 1 } } else { add += 1 } }
        for u in a.keys where b[u] == nil { rem += 1 }
        let inf = f.tpl.info.map { $0.k } != nt.info.map { $0.k }
        var o: [String] = []
        if add > 0 { o.append("\(add) question\(add > 1 ? "s" : "") added") }
        if rem > 0 { o.append("\(rem) removed") }
        if chg > 0 { o.append("\(chg) reworded") }
        if mv > 0 { o.append("\(mv) renumbered") }
        if inf { o.append("form detail fields changed") }
        if wxBlocks(f.tpl) != wxBlocks(nt) { o.append("weather placement changed") }
        return o.isEmpty ? "settings or layout changed" : o.joined(separator: ", ")
    }

    /// The library template for this form if it differs from the form's copy and the user did not already say "Not now".
    public static func pending(_ f: Form, library: [Template]) -> (template: Template, sig: String)? {
        guard let nt = library.first(where: { $0.id == f.tplId }) else { return nil }
        let sg = sig(nt)
        if sg == sig(f.tpl) || f.tplSkip == sg { return nil }
        return (nt, sg)
    }

    /// Keep answers, notes, photos, and the details already typed; take the new questions.
    public static func apply(_ f: inout Form, _ nt: Template) {
        let old = f.tpl
        var vals: [String: String] = [:]
        for (i, x) in old.info.enumerated() where i < f.info.count { vals[x.k] = f.info[i] }
        var t = nt
        t.title = old.title; t.project = old.project
        f.info = t.info.map { x in vals[x.k] ?? (x.k == "Form date" && x.v.isEmpty ? today() : x.v) }
        f.tpl = t
        f.ensure()
        f.tplSkip = nil
    }

    public static func canForce(shared: Bool, sheetMode: Bool, primary: Bool, policy: String) -> Bool {
        !shared || !sheetMode || primary || policy == "anyone"
    }
}
