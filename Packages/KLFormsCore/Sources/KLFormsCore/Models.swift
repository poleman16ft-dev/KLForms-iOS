import Foundation

/// The version both apps share. Bump with the Android app.
public enum KLVersion {
    public static let name = "4.20.1"
    public static let code = 419000
}

/// A skip rule is either a plain number ("skip the next N") or text such as "1.4-1.6". Android stores either in JSON.
public enum SkipSpec: Codable, Equatable {
    case none
    case count(Int)
    case text(String)

    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .none; return }
        if let i = try? c.decode(Int.self) { self = i > 0 ? .count(i) : .none; return }
        if let d = try? c.decode(Double.self) { self = Int(d) > 0 ? .count(Int(d)) : .none; return }
        if let s = try? c.decode(String.self) {
            let t = s.trimmingCharacters(in: .whitespaces)
            self = t.isEmpty || t == "0" ? .none : .text(t); return
        }
        if let b = try? c.decode(Bool.self) { _ = b; self = .none; return }
        self = .none
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .none: try c.encode(0)
        case .count(let n): try c.encode(n)
        case .text(let s): try c.encode(s)
        }
    }
    public var isNone: Bool { if case .none = self { return true }; return false }
    public var asString: String {
        switch self { case .none: return ""; case .count(let n): return String(n); case .text(let s): return s }
    }
}

public struct Question: Codable, Equatable, Identifiable {
    public var uid: String
    public var t: String
    public var type: String          // "yn" | "text" | "np"
    public var na: Bool
    public var skip: SkipSpec
    public var skipU: [String]?
    public var id: String { uid }
    public init(uid: String = newUid(), t: String, type: String = "yn", na: Bool = false, skip: SkipSpec = .none, skipU: [String]? = nil) {
        self.uid = uid; self.t = t; self.type = type; self.na = na; self.skip = skip; self.skipU = skipU
    }
    enum CodingKeys: String, CodingKey { case uid, t, type, na, skip, skipU }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        uid = (try? c.decode(String.self, forKey: .uid)) ?? newUid()
        t = (try? c.decode(String.self, forKey: .t)) ?? ""
        type = (try? c.decode(String.self, forKey: .type)) ?? "yn"
        na = Self.flex(c, .na)
        skip = (try? c.decode(SkipSpec.self, forKey: .skip)) ?? .none
        skipU = try? c.decode([String].self, forKey: .skipU)
    }
    static func flex(_ c: KeyedDecodingContainer<CodingKeys>, _ k: CodingKeys) -> Bool {
        if let b = try? c.decode(Bool.self, forKey: k) { return b }
        if let i = try? c.decode(Int.self, forKey: k) { return i != 0 }
        return false
    }
    public func encode(to e: Encoder) throws {
        var c = e.container(keyedBy: CodingKeys.self)
        try c.encode(uid, forKey: .uid); try c.encode(t, forKey: .t); try c.encode(type, forKey: .type)
        if na { try c.encode(true, forKey: .na) }
        if !skip.isNone { try c.encode(skip, forKey: .skip) }
        if let s = skipU, !s.isEmpty { try c.encode(s, forKey: .skipU) }
    }
}

public struct Section: Codable, Equatable {
    public var title: String
    public var sub: String
    public var warn: String
    public var items: [Question]
    public init(title: String, sub: String = "", warn: String = "", items: [Question] = []) {
        self.title = title; self.sub = sub; self.warn = warn; self.items = items
    }
    enum CodingKeys: String, CodingKey { case title, sub, warn, items }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        title = (try? c.decode(String.self, forKey: .title)) ?? ""
        sub = (try? c.decode(String.self, forKey: .sub)) ?? ""
        warn = (try? c.decode(String.self, forKey: .warn)) ?? ""
        items = (try? c.decode([Question].self, forKey: .items)) ?? []
    }
}

public struct InfoField: Codable, Equatable {
    public var k: String
    public var v: String
    public init(k: String, v: String = "") { self.k = k; self.v = v }
    enum CodingKeys: String, CodingKey { case k, v }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        k = (try? c.decode(String.self, forKey: .k)) ?? ""
        v = (try? c.decode(String.self, forKey: .v)) ?? ""
    }
}

public struct WxBlock: Codable, Equatable {
    public var uid: String
    public var at: Int
    public var title: String
    public init(uid: String, at: Int, title: String = "Weather") { self.uid = uid; self.at = at; self.title = title }
    enum CodingKeys: String, CodingKey { case uid, at, title }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        uid = (try? c.decode(String.self, forKey: .uid)) ?? "wx"
        if let i = try? c.decode(Int.self, forKey: .at) { at = i } else if let dv = try? c.decode(Double.self, forKey: .at) { at = Int(dv) } else { at = 0 }
        title = (try? c.decode(String.self, forKey: .title)) ?? "Weather"
    }
}

public struct Template: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var project: String
    public var title: String
    public var weather: Bool
    public var wxp: [WxBlock]?
    public var info: [InfoField]
    public var sections: [Section]
    public init(id: String = "t" + rnd(), name: String, project: String = "", title: String = "", weather: Bool = true,
                wxp: [WxBlock]? = nil, info: [InfoField] = [], sections: [Section] = []) {
        self.id = id; self.name = name; self.project = project; self.title = title.isEmpty ? name : title
        self.weather = weather; self.wxp = wxp; self.info = info; self.sections = sections
    }
    enum CodingKeys: String, CodingKey { case id, name, project, title, weather, wxp, info, sections }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? "t" + rnd()
        name = (try? c.decode(String.self, forKey: .name)) ?? ""
        project = (try? c.decode(String.self, forKey: .project)) ?? ""
        title = (try? c.decode(String.self, forKey: .title)) ?? name
        weather = (try? c.decode(Bool.self, forKey: .weather)) ?? true
        wxp = try? c.decode([WxBlock].self, forKey: .wxp)
        info = (try? c.decode([InfoField].self, forKey: .info)) ?? []
        sections = (try? c.decode([Section].self, forKey: .sections)) ?? []
    }
    public func encode(to e: Encoder) throws {
        var c = e.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id); try c.encode(name, forKey: .name); try c.encode(project, forKey: .project)
        try c.encode(title, forKey: .title); try c.encode(weather, forKey: .weather)
        if let w = wxp { try c.encode(w, forKey: .wxp) }
        try c.encode(info, forKey: .info); try c.encode(sections, forKey: .sections)
    }
}

public struct Photo: Codable, Equatable, Identifiable {
    public var id: String
    public var data: String          // data:image/jpeg;base64,...
    public var w: Int
    public var h: Int
    public var ts: String
    public var by: String
    public var loc: String
    public var desc: String = ""     // description shown under the picture
    public var dnote: String = ""    // the line this description added to the item's note
    public init(id: String = "p" + rnd(), data: String, w: Int = 0, h: Int = 0, ts: String = "", by: String = "", loc: String = "") {
        self.id = id; self.data = data; self.w = w; self.h = h; self.ts = ts; self.by = by; self.loc = loc
    }
    enum CodingKeys: String, CodingKey { case id, data, w, h, ts, by, loc, desc, dnote }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? "p" + rnd()
        data = (try? c.decode(String.self, forKey: .data)) ?? ""
        w = (try? c.decode(Int.self, forKey: .w)) ?? 0
        h = (try? c.decode(Int.self, forKey: .h)) ?? 0
        ts = (try? c.decode(String.self, forKey: .ts)) ?? ""
        by = (try? c.decode(String.self, forKey: .by)) ?? ""
        loc = (try? c.decode(String.self, forKey: .loc)) ?? ""
        desc = (try? c.decode(String.self, forKey: .desc)) ?? ""
        dnote = (try? c.decode(String.self, forKey: .dnote)) ?? ""
    }
}

public struct ItemData: Codable, Equatable {
    public var ans: String = ""
    public var ansAt: String = ""
    public var ansBy: String = ""
    public var note: String = ""
    public var noteAt: String = ""
    public var noteBy: String = ""
    public var photos: [Photo] = []
    public init() {}
    public static let descMax = 600
    static func descLine(_ v: String) -> String {
        let t = v.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        return t.isEmpty ? "" : "\u{1F4F7} " + t
    }
    /// Set a photo's description and mirror it as one line at the end of the note.
    public mutating func setPhotoDesc(_ photoId: String, _ value: String) {
        guard let i = photos.firstIndex(where: { $0.id == photoId }) else { return }
        let old = photos[i].dnote, nw = ItemData.descLine(value)
        var L = note.components(separatedBy: "\n")
        if !old.isEmpty, let k = L.firstIndex(of: old) {
            if nw.isEmpty { L.remove(at: k) } else { L[k] = nw }
        } else if !nw.isEmpty {
            while let last = L.last, last.trimmingCharacters(in: .whitespaces).isEmpty { L.removeLast() }
            L.append(nw)
        }
        note = L.joined(separator: "\n")
        photos[i].dnote = nw
        photos[i].desc = String(value.trimmingCharacters(in: .whitespacesAndNewlines).prefix(ItemData.descMax))
    }
    /// Remove a photo and the note line its description added.
    public mutating func removePhoto(_ photoId: String) {
        if let p = photos.first(where: { $0.id == photoId }), !p.dnote.isEmpty {
            var L = note.components(separatedBy: "\n")
            if let k = L.firstIndex(of: p.dnote) { L.remove(at: k); note = L.joined(separator: "\n") }
        }
        photos.removeAll { $0.id == photoId }
    }
    enum CodingKeys: String, CodingKey { case ans, ansAt, ansBy, note, noteAt, noteBy, photos }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        ans = (try? c.decode(String.self, forKey: .ans)) ?? ""
        ansAt = (try? c.decode(String.self, forKey: .ansAt)) ?? ""
        ansBy = (try? c.decode(String.self, forKey: .ansBy)) ?? ""
        note = (try? c.decode(String.self, forKey: .note)) ?? ""
        noteAt = (try? c.decode(String.self, forKey: .noteAt)) ?? ""
        noteBy = (try? c.decode(String.self, forKey: .noteBy)) ?? ""
        photos = (try? c.decode([Photo].self, forKey: .photos)) ?? []
    }
}

public struct ExtraField: Codable, Equatable {
    public var k: String
    public var v: String
    public init(k: String = "", v: String = "") { self.k = k; self.v = v }
}

public struct WxData: Codable, Equatable {
    public var rain: String = ""
    public var upd: String = ""
    public var wx: [[String]] = [["Now", "", "", "", ""]]
    public init() {}
    enum CodingKeys: String, CodingKey { case rain, upd, wx }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        rain = (try? c.decode(String.self, forKey: .rain)) ?? ""
        upd = (try? c.decode(String.self, forKey: .upd)) ?? ""
        wx = (try? c.decode([[String]].self, forKey: .wx)) ?? [["Now", "", "", "", ""]]
        if wx.isEmpty { wx = [["Now", "", "", "", ""]] }
    }
}

public struct LogEntry: Codable, Equatable {
    public var id: String
    public var t: String
    public var ms: Double
    public var by: String
    public var k: String
    public var d: String
    public init(id: String = rnd(), t: String, ms: Double, by: String, k: String, d: String) {
        self.id = id; self.t = t; self.ms = ms; self.by = by; self.k = k; self.d = d
    }
    enum CodingKeys: String, CodingKey { case id, t, ms, by, k, d }
    public init(from dec: Decoder) throws {
        let c = try dec.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? rnd()
        t = (try? c.decode(String.self, forKey: .t)) ?? ""
        ms = (try? c.decode(Double.self, forKey: .ms)) ?? 0
        by = (try? c.decode(String.self, forKey: .by)) ?? ""
        k = (try? c.decode(String.self, forKey: .k)) ?? ""
        d = (try? c.decode(String.self, forKey: .d)) ?? ""
    }
}

public struct Form: Codable, Equatable, Identifiable {
    public var id: String
    public var tplId: String
    public var tpl: Template
    public var title: String
    public var project: String
    public var info: [String]
    public var extra: [ExtraField]
    public var rain: String
    public var wxUpd: String
    public var wx: [[String]]
    public var wxs: [String: WxData]
    public var items: [String: ItemData]
    public var openNote: [String: Bool]
    public var openPh: [String: Bool]
    public var created: String
    public var updated: String
    public var fin: Bool
    public var log: [LogEntry]
    public var mt: [String: Double]
    public var dph: [String: Double]
    public var tplSkip: String?
    public var tplPol: String?
    public var locApp: String?

    enum CodingKeys: String, CodingKey {
        case id, tplId, tpl, title, project, info, extra, rain, wxUpd, wx, wxs, items, openNote, openPh, created, updated, fin, log, mt, dph, tplSkip, tplPol, locApp
    }
    public init(id: String, tplId: String, tpl: Template) {
        self.id = id; self.tplId = tplId; self.tpl = tpl; title = tpl.title; project = tpl.project
        info = []; extra = []; rain = ""; wxUpd = ""; wx = [["Now", "", "", "", ""]]; wxs = [:]; items = [:]
        openNote = [:]; openPh = [:]; created = ""; updated = ""; fin = false; log = []; mt = [:]; dph = [:]
    }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? "f" + rnd()
        tplId = (try? c.decode(String.self, forKey: .tplId)) ?? "builtin-bv"
        tpl = (try? c.decode(Template.self, forKey: .tpl)) ?? Builtin.template()
        title = (try? c.decode(String.self, forKey: .title)) ?? tpl.title
        project = (try? c.decode(String.self, forKey: .project)) ?? tpl.project
        info = (try? c.decode([String].self, forKey: .info)) ?? []
        extra = (try? c.decode([ExtraField].self, forKey: .extra)) ?? []
        rain = (try? c.decode(String.self, forKey: .rain)) ?? ""
        wxUpd = (try? c.decode(String.self, forKey: .wxUpd)) ?? ""
        wx = (try? c.decode([[String]].self, forKey: .wx)) ?? [["Now", "", "", "", ""]]
        wxs = (try? c.decode([String: WxData].self, forKey: .wxs)) ?? [:]
        items = (try? c.decode([String: ItemData].self, forKey: .items)) ?? [:]
        openNote = (try? c.decode([String: Bool].self, forKey: .openNote)) ?? [:]
        openPh = (try? c.decode([String: Bool].self, forKey: .openPh)) ?? [:]
        created = (try? c.decode(String.self, forKey: .created)) ?? ""
        updated = (try? c.decode(String.self, forKey: .updated)) ?? ""
        fin = (try? c.decode(Bool.self, forKey: .fin)) ?? false
        log = (try? c.decode([LogEntry].self, forKey: .log)) ?? []
        mt = (try? c.decode([String: Double].self, forKey: .mt)) ?? [:]
        dph = (try? c.decode([String: Double].self, forKey: .dph)) ?? [:]
        tplSkip = try? c.decode(String.self, forKey: .tplSkip)
        tplPol = try? c.decode(String.self, forKey: .tplPol)
        locApp = try? c.decode(String.self, forKey: .locApp)
        ensure()
    }
    public func encode(to e: Encoder) throws {
        var c = e.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id); try c.encode(tplId, forKey: .tplId); try c.encode(tpl, forKey: .tpl)
        try c.encode(title, forKey: .title); try c.encode(project, forKey: .project); try c.encode(info, forKey: .info)
        try c.encode(extra, forKey: .extra); try c.encode(rain, forKey: .rain); try c.encode(wxUpd, forKey: .wxUpd)
        try c.encode(wx, forKey: .wx); try c.encode(wxs, forKey: .wxs); try c.encode(items, forKey: .items)
        try c.encode(openNote, forKey: .openNote); try c.encode(openPh, forKey: .openPh)
        try c.encode(created, forKey: .created); try c.encode(updated, forKey: .updated)
        if fin { try c.encode(true, forKey: .fin) }
        try c.encode(log, forKey: .log); try c.encode(mt, forKey: .mt); try c.encode(dph, forKey: .dph)
        if let s = tplSkip { try c.encode(s, forKey: .tplSkip) }
        if let s = tplPol { try c.encode(s, forKey: .tplPol) }
        if let s = locApp { try c.encode(s, forKey: .locApp) }
    }
}

/// Per-form line in the home screen index.
public struct Meta: Codable, Equatable {
    public var title: String
    public var project: String
    public var updated: String
    public var done: Int
    public var total: Int
    public var fin: Bool
    public init(title: String, project: String, updated: String, done: Int, total: Int, fin: Bool) {
        self.title = title; self.project = project; self.updated = updated; self.done = done; self.total = total; self.fin = fin
    }
    enum CodingKeys: String, CodingKey { case title, project, updated, done, total, fin }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        title = (try? c.decode(String.self, forKey: .title)) ?? ""
        project = (try? c.decode(String.self, forKey: .project)) ?? ""
        updated = (try? c.decode(String.self, forKey: .updated)) ?? ""
        done = (try? c.decode(Int.self, forKey: .done)) ?? 0
        total = (try? c.decode(Int.self, forKey: .total)) ?? 0
        fin = (try? c.decode(Bool.self, forKey: .fin)) ?? false
    }
}

public struct Index: Codable, Equatable {
    public var v: Int = 3
    public var order: [String] = []
    public var last: String?
    public var meta: [String: Meta] = [:]
    public var templates: [Template] = [Builtin.template()]
    public init() {}
    enum CodingKeys: String, CodingKey { case v, order, last, meta, templates }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        v = (try? c.decode(Int.self, forKey: .v)) ?? 3
        order = (try? c.decode([String].self, forKey: .order)) ?? []
        last = try? c.decode(String.self, forKey: .last)
        meta = (try? c.decode([String: Meta].self, forKey: .meta)) ?? [:]
        templates = (try? c.decode([Template].self, forKey: .templates)) ?? [Builtin.template()]
        if templates.isEmpty { templates = [Builtin.template()] }
        if !templates.contains(where: { $0.id == "builtin-bv" }) { templates.insert(Builtin.template(), at: 0) }
    }
    public func encode(to e: Encoder) throws {
        var c = e.container(keyedBy: CodingKeys.self)
        try c.encode(v, forKey: .v); try c.encode(order, forKey: .order)
        if let l = last { try c.encode(l, forKey: .last) }
        try c.encode(meta, forKey: .meta); try c.encode(templates, forKey: .templates)
    }
}
