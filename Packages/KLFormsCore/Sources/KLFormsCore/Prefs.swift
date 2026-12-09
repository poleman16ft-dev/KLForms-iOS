import Foundation

/// Preferences use the same key names as the Android app (localStorage there), so backups line up across both.
public protocol PrefStore: AnyObject {
    func get(_ key: String) -> String?
    func set(_ key: String, _ value: String?)
}
public final class MemoryPrefs: PrefStore {
    public var d: [String: String] = [:]
    public init() {}
    public func get(_ key: String) -> String? { d[key] }
    public func set(_ key: String, _ value: String?) { d[key] = value }
}

public enum Keys {
    public static let name = "kl_name", dev = "kl_dev", gemail = "kl_gemail", gfolder = "kl_gfolder", stamp = "kl_stamp", wm = "kl_wm", cam = "kl_cam"
    public static let locTitle = "kl_loctitle", tplPol = "kl_tplpol", refresh = "kl_refresh", margins = "kl_margins", prof = "kl_prof", tdraft = "kl_tdraft"
    public static func gss(_ fid: String) -> String { "kl_gss_" + fid }
    public static func pf(_ fid: String) -> String { "kl_pf_" + fid }
    public static func pfold(_ fid: String) -> String { "kl_pfold_" + fid }
    public static func viewId(_ fid: String) -> String { "kl_viewid_" + fid }
}

/// "Text on photos" settings (kl_stamp).
public struct StampConfig: Codable, Equatable {
    public var on = true, dt = true, gps = true, proj = true, loc = true, form = false, by = false
    public var dsrc = "now", custom = "", size = "M", pos = "br"
    public init() {}
    enum CodingKeys: String, CodingKey { case on, dt, dsrc, gps, proj, loc, form, by, custom, size, pos }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        func b(_ k: CodingKeys, _ def: Bool) -> Bool { (try? c.decode(Bool.self, forKey: k)) ?? def }
        func s(_ k: CodingKeys, _ def: String) -> String { (try? c.decode(String.self, forKey: k)) ?? def }
        on = b(.on, true); dt = b(.dt, true); gps = b(.gps, true); proj = b(.proj, true); loc = b(.loc, true); form = b(.form, false); by = b(.by, false)
        dsrc = s(.dsrc, "now"); custom = s(.custom, ""); size = s(.size, "M"); pos = s(.pos, "br")
    }
    public static func load(_ p: PrefStore) -> StampConfig {
        guard let s = p.get(Keys.stamp), let d = s.data(using: .utf8), var c = try? JSONDecoder().decode(StampConfig.self, from: d) else {
            p.set("kl_stmig", "2"); return StampConfig() }
        // v4.19.2: the photo text uses today's date by default; a saved "form date" choice is switched once.
        if p.get("kl_stmig") != "2" { if c.dsrc == "form" { c.dsrc = "now"; c.save(p) }; p.set("kl_stmig", "2") }
        return c
    }
    public func save(_ p: PrefStore) { p.set(Keys.stamp, jsonString(self)) }
}

/// Watermark settings (kl_wm).
public struct WatermarkConfig: Codable, Equatable {
    public var data = "", on = true, op = 50, size = 20, pos = "tr"
    public init() {}
    enum CodingKeys: String, CodingKey { case data, on, op, size, pos }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        data = (try? c.decode(String.self, forKey: .data)) ?? ""
        on = (try? c.decode(Bool.self, forKey: .on)) ?? true
        op = (try? c.decode(Int.self, forKey: .op)) ?? 50
        size = (try? c.decode(Int.self, forKey: .size)) ?? 20
        pos = (try? c.decode(String.self, forKey: .pos)) ?? "tr"
    }
    public static func load(_ p: PrefStore) -> WatermarkConfig {
        guard let s = p.get(Keys.wm), let d = s.data(using: .utf8), let c = try? JSONDecoder().decode(WatermarkConfig.self, from: d) else { return WatermarkConfig() }
        return c
    }
    public func save(_ p: PrefStore) { p.set(Keys.wm, jsonString(self)) }
}

/// Name, email, phone, company, role shown as "Prepared by" (kl_prof).
public struct Profile: Codable, Equatable {
    public var role = "", company = "", email = "", phone = ""
    public init() {}
    enum CodingKeys: String, CodingKey { case role, company, email, phone }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        role = (try? c.decode(String.self, forKey: .role)) ?? ""; company = (try? c.decode(String.self, forKey: .company)) ?? ""
        email = (try? c.decode(String.self, forKey: .email)) ?? ""; phone = (try? c.decode(String.self, forKey: .phone)) ?? ""
    }
    public static func load(_ p: PrefStore) -> Profile {
        guard let s = p.get(Keys.prof), let d = s.data(using: .utf8), let c = try? JSONDecoder().decode(Profile.self, from: d) else { return Profile() }
        return c
    }
    public func save(_ p: PrefStore) { p.set(Keys.prof, jsonString(self)) }
}
