// En dato uden klokkeslæt, og de danske tekster som iOS skriver dem ("14. jul. 2027").
import Foundation

struct Day: Codable, Hashable, Comparable {
    var y: Int, m: Int, d: Int

    init(y: Int, m: Int, d: Int) { self.y = y; self.m = m; self.d = d }

    init(_ date: Date, zone: TimeZone = .current) {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        let p = c.dateComponents([.year, .month, .day], from: date)
        self.init(y: p.year ?? 2000, m: p.month ?? 1, d: p.day ?? 1)
    }

    static func < (a: Day, b: Day) -> Bool { (a.y, a.m, a.d) < (b.y, b.m, b.d) }

    static func length(_ m: Int, _ y: Int) -> Int {
        switch m {
        case 2: return (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }

    var valid: Bool { (1...12).contains(m) && (1900...2199).contains(y) && d >= 1 && d <= Day.length(m, y) }

    /// Dage siden 1970 (regnes i UTC, så sommertid ikke spiller ind)
    private static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c
    }()

    func adding(_ days: Int) -> Day {
        let base = Day.utc.date(from: DateComponents(year: y, month: m, day: d))!
        return Day(base.addingTimeInterval(Double(days) * 86400), zone: Day.utc.timeZone)
    }

    /// 0 = mandag (1. januar 1970 var en torsdag)
    var weekday: Int {
        let n = Int((Day.utc.date(from: DateComponents(year: y, month: m, day: d))!.timeIntervalSince1970 / 86400).rounded(.down))
        return ((n + 3) % 7 + 7) % 7
    }

    static let months = ["januar", "februar", "marts", "april", "maj", "juni", "juli", "august",
                         "september", "oktober", "november", "december"]
    static let short = ["jan.", "feb.", "mar.", "apr.", "maj", "jun.", "jul.", "aug.", "sep.", "okt.", "nov.", "dec."]

    var text: String { "\(d). \(Day.short[m - 1]) \(y)" }
    var long: String { "\(d). \(Day.months[m - 1]) \(y)" }
}

/// En dato som tilskueren siger den: året kan mangle
struct DayMonth: Codable, Hashable {
    var d: Int
    var m: Int
    var y: Int? = nil

    /// "next" = næste gang datoen kommer, "past" = sidste gang den var
    func resolve(today: Day, past: Bool) -> Day? {
        if let y { let v = Day(y: y, m: m, d: d); return v.valid ? v : nil }
        // 29. februar findes ikke hvert år: led op til 8 år
        for i in 0...8 {
            let v = Day(y: past ? today.y - i : today.y + i, m: m, d: d)
            guard v.valid else { continue }
            if past ? v < today : v > today { return v }
        }
        return nil
    }
}
