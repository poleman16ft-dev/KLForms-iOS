import Foundation

public struct TemplateError: Error, LocalizedError {
    public var message: String
    public init(_ m: String) { message = m }
    public var errorDescription: String? { message }
}

public enum TemplateIO {
    // MARK: export / import JSON (format "bv-form-template")
    public static func exportJson(_ t: Template) -> String {
        var wxp: [[String: Any]] = []
        for b in wxBlocks(t) { wxp.append(["id": b.uid, "at": b.at, "title": b.title]) }
        let secs: [[String: Any]] = t.sections.map { s in
            ["title": s.title, "sub": s.sub, "warn": s.warn, "items": s.items.map { q -> [String: Any] in
                var o: [String: Any] = ["t": q.t, "type": q.type]
                if q.na { o["na"] = 1 }
                switch q.skip { case .none: break; case .count(let n): o["skip"] = n; case .text(let s): o["skip"] = s }
                return o
            }]
        }
        let tpl: [String: Any] = [
            "name": t.name, "project": t.project, "title": t.title, "weather": !wxBlocks(t).isEmpty, "wxp": wxp,
            "info": t.info.map { ["k": $0.k, "v": $0.v] }, "sections": secs,
        ]
        let root: [String: Any] = ["format": "bv-form-template", "version": 1, "template": tpl]
        let d = try? JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])
        return String(data: d ?? Data(), encoding: .utf8) ?? ""
    }

    public static func parse(_ text: String) throws -> Template {
        guard let a = text.firstIndex(of: "{"), let b = text.lastIndex(of: "}"), a < b,
              let data = String(text[a...b]).data(using: .utf8),
              var obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw TemplateError("That is not a valid template") }
        if let inner = obj["template"] as? [String: Any] { obj = inner }
        guard let secsRaw = obj["sections"] as? [[String: Any]], !secsRaw.isEmpty else { throw TemplateError("That is not a valid template") }
        func str(_ x: Any?, _ n: Int) -> String { clip(x == nil || x is NSNull ? "" : "\(x!)", n) }
        let name = str(obj["name"], 100)
        var out = Template(id: "t" + rnd(), name: name.isEmpty ? "Imported template" : name, project: str(obj["project"], 100))
        let ttl = str(obj["title"], 150)
        out.title = ttl.isEmpty ? out.name : ttl
        out.weather = (obj["weather"] as? Bool) ?? true
        if let w = obj["wxp"] as? [[String: Any]] {
            out.wxp = w.prefix(10).enumerated().map { i, b in
                var u = String(((b["id"] ?? b["uid"]) as? String) ?? (i == 0 ? "wx" : "w" + rnd()))
                u = String(u.prefix(30)).filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }
                if u.isEmpty { u = "w" + rnd() }
                let at = max(0, min(60, (b["at"] as? Int) ?? Int((b["at"] as? Double) ?? 0)))
                let t = str(b["title"], 60)
                return WxBlock(uid: u, at: at, title: t.isEmpty ? "Weather" : t)
            }
        }
        out.info = ((obj["info"] as? [[String: Any]]) ?? []).prefix(60).map { InfoField(k: str($0["k"], 80), v: str($0["v"], 1000)) }
        var n = 0
        out.sections = secsRaw.prefix(40).map { s in
            let items = ((s["items"] as? [[String: Any]]) ?? []).prefix(300).map { q -> Question in
                let ty = (q["type"] as? String) == "text" ? "text" : (q["type"] as? String) == "np" ? "np" : "yn"
                let naRaw = (q["na"] as? Bool) ?? ((q["na"] as? Int ?? 0) != 0)
                var skip = SkipSpec.none
                if ty != "np" { if let i = q["skip"] as? Int { skip = cleanSkip(String(i)) } else if let sv = q["skip"] as? String { skip = cleanSkip(sv) } }
                return Question(uid: newUid(), t: str(q["t"], 600), type: ty, na: naRaw && ty != "np", skip: skip)
            }
            n += items.count
            return Section(title: str(s["title"], 150), sub: str(s["sub"], 300), warn: str(s["warn"], 600), items: Array(items))
        }
        if n == 0 { throw TemplateError("That template has no questions") }
        return out
    }

    // MARK: compact codes (KLT0 plain, KLT1 deflate) and QR deep links
    public static func code(_ t: Template) -> String {
        let u8 = Array(exportJson(t).utf8)
        return "KLT1:" + Data(Deflate.deflate(u8)).base64EncodedString()
    }
    public static func decodeText(_ text: String) throws -> String {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let re = try? NSRegularExpression(pattern: "^KLT([01]):([A-Za-z0-9+/=\\s]+)$"),
              let m = re.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)) else { return t }
        let kind = String(t[Range(m.range(at: 1), in: t)!])
        let b64 = String(t[Range(m.range(at: 2), in: t)!]).components(separatedBy: .whitespacesAndNewlines).joined()
        guard let d = Data(base64Encoded: b64) else { throw TemplateError("That code is damaged") }
        if kind == "0" { return String(decoding: d, as: UTF8.self) }
        return String(decoding: try Deflate.inflate([UInt8](d)), as: UTF8.self)
    }

    /// klforms://c/KLT1:<base64url> so the phone camera opens the app.
    public static func qrWrap(_ t: String) -> String {
        guard let re = try? NSRegularExpression(pattern: "^(KLT[01]|KLS2):([A-Za-z0-9+/=]+)$"),
              let m = re.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)) else { return t }
        let k = String(t[Range(m.range(at: 1), in: t)!]), b = String(t[Range(m.range(at: 2), in: t)!])
        let u = b.replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
        return "klforms://c/\(k):\(u)"
    }
    public static func qrUnwrap(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let re = try? NSRegularExpression(pattern: "^klforms://c/([A-Za-z0-9]+):([A-Za-z0-9_\\-]+)$", options: .caseInsensitive),
              let m = re.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)) else { return t }
        let k = String(t[Range(m.range(at: 1), in: t)!])
        var b = String(t[Range(m.range(at: 2), in: t)!]).replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b.count % 4 != 0 { b += "=" }
        return "\(k):\(b)"
    }

    // MARK: paste text -> template
    public static func parseTextForm(_ txt: String, existing: [Template] = []) throws -> Template {
        var lines = txt.replacingOccurrences(of: "\r", with: "").components(separatedBy: "\n")
            .map { $0.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ") }.filter { !$0.isEmpty }
        if lines.isEmpty { throw TemplateError("Paste some text first.") }
        let numRe = try NSRegularExpression(pattern: "^(?:\\(?\\d+(?:\\.\\d+)*[.):]?|[-•*–●▪])\\s+(\\S.*)$")
        func numMatch(_ l: String) -> String? {
            guard let m = numRe.firstMatch(in: l, range: NSRange(l.startIndex..., in: l)) else { return nil }
            return String(l[Range(m.range(at: 1), in: l)!])
        }
        var name = ""
        if numMatch(lines[0]) == nil { name = lines.removeFirst() }
        name = name.trimmingCharacters(in: CharacterSet(charactersIn: ": \t"))
        let anyNum = lines.contains { numMatch($0) != nil }
        var secs: [Section] = []; var n = 0
        for l in lines {
            let m = numMatch(l)
            if m != nil || !anyNum {
                if secs.isEmpty || secs.last!.items.isEmpty && false { }
                if secs.isEmpty { secs.append(Section(title: "Checklist")) }
                secs[secs.count - 1].items.append(Question(uid: newUid(), t: (m ?? l).trimmingCharacters(in: .whitespaces), type: "yn")); n += 1
            } else {
                secs.append(Section(title: l.trimmingCharacters(in: CharacterSet(charactersIn: ": \t"))))
            }
        }
        secs = secs.filter { !$0.items.isEmpty }
        if n == 0 { throw TemplateError("I couldn't find any numbered lines. Put each step on its own line starting with 1. 2. 3.") }
        if secs.count == 1 && secs[0].title == "Checklist" && !name.isEmpty { secs[0].title = name }
        let nm = name.isEmpty ? "Pasted form" : name
        var tpl = Template(id: "t" + rnd(), name: nm, project: "", title: nm, weather: true,
                           info: [InfoField(k: "Location"), InfoField(k: "Form date"), InfoField(k: "Status")], sections: secs)
        if existing.contains(where: { $0.name == tpl.name }) { tpl.name += " (pasted)" }
        return tpl
    }
    public static func summarize(_ t: Template) -> String {
        var q = 0, yn = 0
        for s in t.sections { for i in s.items { q += 1; if i.type == "yn" { yn += 1 } } }
        return "Found \(t.sections.count) section(s) and \(q) question(s): \(yn) Yes/No, \(q - yn) text. Check everything below, fix anything that looks off, then save."
    }
}
