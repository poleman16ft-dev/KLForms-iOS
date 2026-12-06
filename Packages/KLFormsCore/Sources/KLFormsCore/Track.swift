import Foundation

/// Change tracking (Android flat / describe / track): every answer, note, title, info and photo change goes in the form's log.
public enum Track {
    public typealias Flat = [String: String]

    private static func jsonArr(_ a: [String]) -> String {
        let d = try? JSONSerialization.data(withJSONObject: a, options: [])
        return String(data: d ?? Data(), encoding: .utf8) ?? "[]"
    }
    private static func jsonAny(_ o: Any) -> String {
        let d = try? JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])
        return String(data: d ?? Data(), encoding: .utf8) ?? ""
    }

    public static func flat(_ f: Form) -> Flat {
        var o: Flat = ["title": f.title, "project": f.project, "rain": f.rain, "wxUpd": f.wxUpd,
                       "wx": jsonAny(f.wx), "extra": jsonAny(f.extra.map { ["k": $0.k, "v": $0.v] })]
        for (i, v) in f.info.enumerated() { o["info:\(i)"] = v }
        for (u, w) in f.wxs { o["wxb:\(u)"] = jsonAny(["rain": w.rain, "upd": w.upd, "wx": w.wx] as [String: Any]) }
        for (u, d) in f.items {
            o["ans:\(u)"] = jsonArr([d.ans, d.ansAt, d.ansBy])
            o["note:\(u)"] = jsonArr([d.note, d.noteAt, d.noteBy])
        }
        return o
    }
    public static func phMap(_ f: Form) -> [String: String] {
        var o: [String: String] = [:]
        for (u, d) in f.items { for p in d.photos { o[p.id] = u } }
        return o
    }
    static func short(_ v: String) -> String { v.count > 40 ? String(v.prefix(40)) + "..." : v }

    public static func describe(_ k: String, _ v: String, _ f: Form) -> String {
        if k == "title" { return "Title changed to \"\(short(v))\"" }
        if k == "project" { return "Project changed to \"\(short(v))\"" }
        if k == "rain" { return "Rain today set to \(short(v)) in" }
        if k == "wx" || k == "wxUpd" || k.hasPrefix("wxb:") { return "Weather updated" }
        if k == "extra" { return "Extra info fields changed" }
        if k.hasPrefix("info:"), let i = Int(k.dropFirst(5)) {
            let lb = i < f.tpl.info.count ? f.tpl.info[i].k : "field"
            return "Info \"\(lb)\" set to \"\(short(v))\""
        }
        let nums = Dictionary(uniqueKeysWithValues: allItems(f.tpl).map { ($0.id, $0) })
        if k.hasPrefix("ans:") {
            let u = String(k.dropFirst(4)); let n = nums[u]?.num ?? u
            let arr = (try? JSONSerialization.jsonObject(with: Data(v.utf8))) as? [String] ?? [""]
            let a = arr.first ?? ""
            if (nums[u]?.type ?? "yn") == "yn" { return a.isEmpty ? "Item \(n) answer cleared" : "Item \(n) answered \(a)" }
            return "Item \(n) response edited"
        }
        if k.hasPrefix("note:") { let u = String(k.dropFirst(5)); return "Item \(nums[u]?.num ?? u) note edited" }
        return k
    }

    public struct State { public var last: Flat; public var ph: [String: String]
        public init(_ f: Form) { last = Track.flat(f); ph = Track.phMap(f) } }

    /// Compare the form to the saved baseline, stamp who/when on changed answers and notes, append log entries.
    public static func apply(_ f: inout Form, _ st: inout State, me: String) {
        var cur = flat(f)
        for (k, v) in cur where st.last[k] != v {
            let parts = k.split(separator: ":", maxSplits: 1).map(String.init)
            if parts.count == 2, parts[0] == "ans" || parts[0] == "note", var d = f.items[parts[1]] {
                if parts[0] == "ans" { d.ansBy = me; if !d.ans.isEmpty && d.ansAt.isEmpty { d.ansAt = stampS() } }
                else { d.noteAt = stampS(); d.noteBy = me }
                f.items[parts[1]] = d
            }
        }
        cur = flat(f)
        let now = nowMs()
        func addLog(_ key: String, _ desc: String) {
            if let last = f.log.last, last.k == key, last.by == me, now - last.ms < 90000, !key.hasPrefix("photo:") {
                f.log[f.log.count - 1].d = desc; f.log[f.log.count - 1].t = stampS(); f.log[f.log.count - 1].ms = now; return
            }
            f.log.append(LogEntry(t: stampS(), ms: now, by: me, k: key, d: desc))
            if f.log.count > 600 { f.log.removeFirst(f.log.count - 600) }
        }
        for k in cur.keys.sorted() where st.last[k] != cur[k] {
            f.mt[k] = now
            addLog(k, describe(k, cur[k]!, f))
        }
        let nums = Dictionary(uniqueKeysWithValues: allItems(f.tpl).map { ($0.id, $0.num) })
        let ph = phMap(f)
        for (id, u) in ph where st.ph[id] == nil { addLog("photo:\(id)", "Photo added to item \(nums[u] ?? u)") }
        for (id, u) in st.ph where ph[id] == nil { f.dph[id] = now; addLog("photo:\(id):del", "Photo removed from item \(nums[u] ?? u)") }
        st.last = cur; st.ph = ph
    }
}
