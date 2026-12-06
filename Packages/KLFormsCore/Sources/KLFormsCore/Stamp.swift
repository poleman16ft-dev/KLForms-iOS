import Foundation

/// The text stamped on each photo (Android stLines / stDt / stGps).
public enum Stamp {
    private static let months = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]

    public static func dateText(_ d: Date) -> String {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = Clock.timeZone
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: d)
        var h = c.hour! % 12; if h == 0 { h = 12 }
        return "\(months[c.month! - 1]) \(c.day!), \(c.year!) \(h):" + String(format: "%02d:%02d", c.minute!, c.second!) + " " + (c.hour! >= 12 ? "PM" : "AM")
    }
    public static func gpsText(lat: Double, lon: Double) -> String {
        String(format: "%.7f", abs(lat)) + (lat >= 0 ? "N" : "S") + " " + String(format: "%.7f", abs(lon)) + (lon >= 0 ? "E" : "W")
    }
    static func info(_ f: Form?, _ pattern: String) -> String {
        guard let f = f, let re = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return "" }
        for (i, x) in f.tpl.info.enumerated() {
            let k = x.k.trimmingCharacters(in: .whitespaces)
            if re.firstMatch(in: k, range: NSRange(k.startIndex..., in: k)) != nil {
                let v = (i < f.info.count ? f.info[i] : "").trimmingCharacters(in: .whitespaces)
                if !v.isEmpty { return v }
            }
        }
        return ""
    }
    static func formDay(_ v: String) -> String {
        if let re = try? NSRegularExpression(pattern: "^(\\d{4})-(\\d{1,2})-(\\d{1,2})"), let m = re.firstMatch(in: v, range: NSRange(v.startIndex..., in: v)) {
            func g(_ i: Int) -> Int { Int(v[Range(m.range(at: i), in: v)!])! }
            if (1...12).contains(g(2)) { return "\(months[g(2) - 1]) \(g(3)), \(g(1))" }
        }
        if let re = try? NSRegularExpression(pattern: "^(\\d{1,2})/(\\d{1,2})/(\\d{2,4})"), let m = re.firstMatch(in: v, range: NSRange(v.startIndex..., in: v)) {
            func g(_ i: Int) -> Int { Int(v[Range(m.range(at: i), in: v)!])! }
            var y = g(3); if y < 100 { y += 2000 }
            if (1...12).contains(g(1)) { return "\(months[g(1) - 1]) \(g(2)), \(y)" }
        }
        return v
    }
    public static func dt(_ c: StampConfig, _ d: Date, _ form: Form?) -> String {
        let fd = c.dsrc == "form" ? info(form, "^(form date|date)$") : ""
        let full = dateText(d)
        if fd.isEmpty { return full }
        let time = full.replacingOccurrences(of: "^[A-Za-z]+ \\d+, \\d+ ", with: "", options: .regularExpression)
        return formDay(fd) + " " + time
    }
    public static func lines(_ c: StampConfig, _ d: Date, fix: (lat: Double, lon: Double)?, form: Form?, by: String) -> [String] {
        var L: [String] = []
        if c.dt { L.append(dt(c, d, form)) }
        if c.gps, let f = fix { L.append(gpsText(lat: f.lat, lon: f.lon)) }
        if c.proj, let f = form, !f.project.isEmpty { L.append(f.project) }
        if c.loc { let lv = info(form, "^location$"); if !lv.isEmpty { L.append(lv) } }
        if c.form, let f = form, !f.title.isEmpty { L.append(f.title) }
        if c.by && !by.isEmpty { L.append(by) }
        for x in c.custom.components(separatedBy: "\n") { let t = x.trimmingCharacters(in: .whitespaces); if !t.isEmpty { L.append(t) } }
        return L
    }
}
