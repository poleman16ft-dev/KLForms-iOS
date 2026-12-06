import Foundation

// MARK: weather blocks (Android v4.15)

public func wxBlocks(_ t: Template) -> [WxBlock] {
    if let a = t.wxp { return a }
    return t.weather ? [WxBlock(uid: "wx", at: 0, title: "Weather")] : []
}
public func wxAt(_ t: Template, _ k: Int) -> [WxBlock] {
    let n = t.sections.count
    return wxBlocks(t).filter { max(0, min(n, $0.at)) == k }
}

public extension Form {
    func wxData(_ uid: String) -> WxData {
        if uid == "wx" { var d = WxData(); d.rain = rain; d.upd = wxUpd; d.wx = wx; return d }
        return wxs[uid] ?? WxData()
    }
    mutating func wxSetAll(_ uid: String, rain r: String, upd: String, wx cells: [[String]]) {
        if uid == "wx" { rain = r; wxUpd = upd; wx = cells }
        else { var o = wxs[uid] ?? WxData(); o.rain = r; o.upd = upd; o.wx = cells; wxs[uid] = o }
    }
    mutating func wxSetRain(_ uid: String, _ v: String) {
        if uid == "wx" { rain = v } else { var o = wxs[uid] ?? WxData(); o.rain = v; wxs[uid] = o }
    }
    mutating func wxSetCell(_ uid: String, _ i: Int, _ j: Int, _ v: String) {
        if uid == "wx" { if i < wx.count, j < wx[i].count { wx[i][j] = v } }
        else { var o = wxs[uid] ?? WxData(); if i < o.wx.count, j < o.wx[i].count { o.wx[i][j] = v }; wxs[uid] = o }
    }

    /// Android ensureForm: fill every missing piece so the UI can rely on it.
    mutating func ensure() {
        tpl.info.enumerated().forEach { i, x in if i >= info.count { info.append(x.v) } }
        for s in tpl.sections {
            for q in s.items {
                var d = items[q.uid] ?? ItemData()
                for (pi, p) in d.photos.enumerated() where p.id.isEmpty { d.photos[pi].id = "p" + rnd() }
                items[q.uid] = d
            }
        }
        if wx.isEmpty { wx = [["Now", "", "", "", ""]] }
        for b in wxBlocks(tpl) where b.uid != "wx" { if wxs[b.uid] == nil { wxs[b.uid] = WxData() } }
    }
}

public func newForm(_ tpl: Template) -> Form {
    var f = Form(id: "f" + rnd(), tplId: tpl.id, tpl: tpl)
    f.info = tpl.info.map { $0.k == "Form date" && $0.v.isEmpty ? today() : $0.v }
    f.created = stamp(); f.updated = f.created
    f.ensure()
    return f
}

// MARK: skip rules (Android v4.18: a skip follows the question, by id)

private func matches(_ s: String, _ pattern: String) -> [String]? {
    guard let re = try? NSRegularExpression(pattern: pattern) else { return nil }
    let r = NSRange(s.startIndex..., in: s)
    guard let m = re.firstMatch(in: s, range: r) else { return nil }
    return (0..<m.numberOfRanges).map { i in
        let rg = m.range(at: i)
        return rg.location == NSNotFound ? "" : String(s[Range(rg, in: s)!])
    }
}

public func skipUids(_ tpl: Template, _ si: Int, _ qi: Int, _ spec: SkipSpec) -> [String] {
    let secs = tpl.sections
    guard si < secs.count, qi < secs[si].items.count else { return [] }
    let me = secs[si].items[qi]
    if let su = me.skipU, !su.isEmpty {
        let ex = Set(secs.flatMap { $0.items.map { $0.uid } })
        return su.filter { ex.contains($0) && $0 != me.uid }
    }
    let s = spec.asString.trimmingCharacters(in: .whitespaces)
    var out: [String] = []
    if let n = Int(s), s.allSatisfy({ $0.isNumber }) {
        let items = secs[si].items
        let lo = qi + 1, hi = min(items.count, qi + 1 + n)
        if lo < hi { out = items[lo..<hi].map { $0.uid } }
        return out
    }
    let normalized = s.replacingOccurrences(of: "\\s*[-\u{2013}]\\s*", with: "-", options: .regularExpression)
    let tokens = normalized.components(separatedBy: CharacterSet(charactersIn: ",; \t\n")).filter { !$0.isEmpty }
    for tk in tokens {
        guard let m = matches(tk, "^(\\d+)\\.(\\d+)(?:-(?:(\\d+)\\.)?(\\d+))?$") else { continue }
        let a = Int(m[1])! - 1, b = Int(m[2])! - 1
        let c = m[3].isEmpty ? a : Int(m[3])! - 1
        let d = m[4].isEmpty ? b : Int(m[4])! - 1
        if a < 0 || a >= secs.count { continue }
        var x = a
        while x <= c && x < secs.count {
            let its = secs[x].items
            let from = (x == a) ? b : 0
            let to = (x == c) ? d : its.count - 1
            var y = max(0, from)
            while y <= to && y < its.count {
                if its[y].uid != me.uid && !out.contains(its[y].uid) { out.append(its[y].uid) }
                y += 1
            }
            x += 1
        }
    }
    return out
}

public func hiddenFor(_ tpl: Template, _ items: [String: ItemData]) -> [String: String] {
    var h: [String: String] = [:]
    for (si, sec) in tpl.sections.enumerated() {
        for (qi, q) in sec.items.enumerated() {
            if h[q.uid] != nil { continue }
            guard !q.skip.isNone, let d = items[q.uid], d.ans == "No" || d.ans == "N/A" else { continue }
            let by = "\(si + 1).\(qi + 1)"
            for u in skipUids(tpl, si, qi, q.skip) where h[u] == nil { h[u] = by }
        }
    }
    return h
}

public func cleanSkip(_ v: String) -> SkipSpec {
    let allowed = Set("0123456789.,;-\u{2013} \t")
    var s = String(v.filter { allowed.contains($0) }).trimmingCharacters(in: .whitespaces)
    s = String(s.prefix(40))
    if let n = Int(s), s.allSatisfy({ $0.isNumber }) { let m = min(50, n); return m > 0 ? .count(m) : .none }
    return s.isEmpty ? .none : .text(s)
}

public func skipNote(_ spec: SkipSpec, _ ans: String) -> String {
    let s = spec.asString.trimmingCharacters(in: .whitespaces)
    let a = ans.isEmpty ? "No" : ans
    if let n = Int(s), s.allSatisfy({ $0.isNumber }) {
        return "The next \(s) question\(n > 1 ? "s are" : " is") skipped because this is \(a)"
    }
    let t = s.replacingOccurrences(of: "\\s*[-\u{2013}]\\s*", with: "-", options: .regularExpression)
        .replacingOccurrences(of: "[,;\\s]+", with: ", ", options: .regularExpression)
    return "Question(s) \(t) skipped because this is \(a)"
}

private func skipSame(_ a: [String], _ b: [String]) -> Bool { a.count == b.count && Set(a) == Set(b) }

/// Android skipFixT: after the template is edited, make skip boxes follow the questions they point at.
public func skipFix(_ t: inout Template) {
    var pos: [String: (Int, Int)] = [:]
    for (si, s) in t.sections.enumerated() { for (qi, q) in s.items.enumerated() { pos[q.uid] = (si, qi) } }
    for si in t.sections.indices {
        for qi in t.sections[si].items.indices {
            var q = t.sections[si].items[qi]
            if q.skip.isNone && (q.skipU ?? []).isEmpty { q.skipU = nil; t.sections[si].items[qi] = q; continue }
            if (q.skipU ?? []).isEmpty {
                q.skipU = skipUids(t, si, qi, q.skip)
                if q.skipU!.isEmpty { q.skipU = nil; t.sections[si].items[qi] = q; continue }
            }
            let all = q.skipU!.count
            q.skipU = q.skipU!.filter { pos[$0] != nil && $0 != q.uid }
            if q.skipU!.isEmpty { q.skip = .none; q.skipU = nil; t.sections[si].items[qi] = q; continue }
            var tmp = t.sections[si].items[qi]; tmp.skipU = nil; tmp.skip = q.skip
            var t2 = t; t2.sections[si].items[qi] = tmp
            let cur = skipUids(t2, si, qi, q.skip)
            if skipSame(cur, q.skipU!) && all == q.skipU!.count { t.sections[si].items[qi] = q; continue }
            let arr = q.skipU!.compactMap { pos[$0] }.sorted { $0.0 != $1.0 ? $0.0 < $1.0 : $0.1 < $1.1 }
            var parts: [String] = []
            var i = 0
            while i < arr.count {
                var j = i
                while j + 1 < arr.count && arr[j + 1].0 == arr[i].0 && arr[j + 1].1 == arr[j].1 + 1 { j += 1 }
                let a = arr[i], b = arr[j]
                parts.append("\(a.0 + 1).\(a.1 + 1)" + (j > i ? "-\(b.0 + 1).\(b.1 + 1)" : ""))
                i = j + 1
            }
            q.skip = .text(parts.joined(separator: ", "))
            t.sections[si].items[qi] = q
        }
    }
}

// MARK: progress / stats

public struct Progress: Equatable { public var done: Int; public var total: Int }

public func progressOf(_ f: Form) -> Progress {
    var t = 0, d = 0
    let h = hiddenFor(f.tpl, f.items)
    for s in f.tpl.sections { for q in s.items {
        if h[q.uid] != nil { continue }
        t += 1
        guard let a = f.items[q.uid] else { continue }
        if q.type == "np" {
            if !a.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !a.photos.isEmpty { d += 1 }
        } else if !a.ans.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { d += 1 }
    } }
    return Progress(done: d, total: t)
}

public func metaOf(_ f: Form) -> Meta {
    let p = progressOf(f)
    return Meta(title: f.title, project: f.project, updated: f.updated, done: p.done, total: p.total, fin: f.fin)
}

public struct Numbered: Equatable {
    public var id: String
    public var num: String
    public var t: String
    public var type: String
    public var na: Bool
}
public struct NumberedSection: Equatable {
    public var n: String
    public var title: String
    public var sub: String
    public var warn: String
    public var items: [Numbered]
}
public func numbered(_ t: Template) -> [NumberedSection] {
    t.sections.enumerated().map { si, s in
        NumberedSection(n: String(si + 1), title: s.title, sub: s.sub, warn: s.warn,
                        items: s.items.enumerated().map { qi, q in Numbered(id: q.uid, num: "\(si + 1).\(qi + 1)", t: q.t, type: q.type, na: q.na) })
    }
}
public func allItems(_ t: Template) -> [Numbered] { numbered(t).flatMap { $0.items } }

// MARK: location added to the form title (Android v4.8, Settings > Form title)

public extension Form {
    func infoValue(_ pattern: String) -> String {
        guard let re = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return "" }
        for (i, x) in tpl.info.enumerated() {
            let k = x.k.trimmingCharacters(in: .whitespaces)
            if re.firstMatch(in: k, range: NSRange(k.startIndex..., in: k)) != nil { return (i < info.count ? info[i] : "").trimmingCharacters(in: .whitespaces) }
        }
        return ""
    }
    mutating func applyLocTitle(enabled: Bool = true) {
        if !enabled { return }
        let loc = infoValue("^location$")
        var base = title
        if let la = locApp, !la.isEmpty, base.hasSuffix(" " + la) { base = String(base.dropLast(la.count + 1)) }
        while base.last?.isWhitespace == true { base.removeLast() }
        if !loc.isEmpty && base.lowercased().hasSuffix(" " + loc.lowercased()) { title = base; locApp = "" }
        else { title = loc.isEmpty ? base : (base.isEmpty ? loc : base + " " + loc); locApp = loc }
    }
}
