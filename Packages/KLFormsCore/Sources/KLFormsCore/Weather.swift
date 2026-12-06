import Foundation

public enum Weather {
    public static let codes: [Int: String] = [0: "Clear", 1: "Mostly clear", 2: "Partly cloudy", 3: "Overcast", 45: "Fog", 48: "Fog", 51: "Drizzle", 53: "Drizzle", 55: "Drizzle",
        56: "Freezing drizzle", 57: "Freezing drizzle", 61: "Rain", 63: "Rain", 65: "Heavy rain", 66: "Freezing rain", 67: "Freezing rain", 71: "Snow", 73: "Snow",
        75: "Heavy snow", 77: "Snow grains", 80: "Showers", 81: "Showers", 82: "Heavy showers", 85: "Snow showers", 86: "Snow showers", 95: "Thunderstorm", 96: "Thunderstorm", 99: "Thunderstorm"]

    public static func url(lat: Double, lon: Double) -> URL {
        URL(string: "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code,precipitation&hourly=precipitation&temperature_unit=fahrenheit&wind_speed_unit=mph&precipitation_unit=inch&timezone=auto&forecast_days=1")!
    }

    public struct Result: Equatable { public var rain: String; public var upd: String; public var cells: [[String]] }

    /// Parse an Open-Meteo reply into the single "Now" column the form shows.
    public static func parse(_ data: Data, now: Date = Clock.now()) throws -> Result {
        guard let j = try JSONSerialization.jsonObject(with: data) as? [String: Any], let c = j["current"] as? [String: Any] else {
            throw TemplateError("No weather in the reply")
        }
        let h = j["hourly"] as? [String: Any] ?? [:]
        let times = h["time"] as? [String] ?? []
        let prec = (h["precipitation"] as? [Any] ?? []).map { ($0 as? NSNumber)?.doubleValue ?? 0 }
        let hourKey = String(((c["time"] as? String) ?? "").prefix(13))
        var rain = 0.0
        for (i, t) in times.enumerated() where String(t.prefix(13)) <= hourKey && i < prec.count { rain += prec[i] }
        func num(_ k: String) -> Double { (c[k] as? NSNumber)?.doubleValue ?? 0 }
        let code = Int(num("weather_code"))
        let cell = ["Now \(timeShort(now))", codes[code] ?? "Unknown", "\(Int(num("temperature_2m").rounded()))°F", "\(Int(num("wind_speed_10m").rounded()))mph", "\(Int(num("relative_humidity_2m").rounded()))%"]
        return Result(rain: String(format: "%.2f", rain), upd: "\(today(now)) at \(timeShort(now))", cells: [cell])
    }
}
