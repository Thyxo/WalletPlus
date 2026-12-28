// Det hemmelige input: fri tekst ("rom 14/7 12a", "14. juli 1998", "1407") og swipes på den falske hjemmeskærm.
import Foundation

/// Det tilskueren har valgt indtil nu. Felterne samles fra flere kilder (hjemmeskærm = dato, relæ = by …)
struct Draft: Codable, Equatable {
    var city: String?
    var date: DayMonth?
    var seat: String?

    var isEmpty: Bool { city == nil && date == nil && seat == nil }

    mutating func merge(_ d: Draft) {
        if let c = d.city { city = c }
        if let x = d.date { date = x }
        if let s = d.seat { seat = s }
    }
}

enum TicketInput {
    /// `loose`: en ukendt by (højst 2 ord) godtages også
    static func parse(_ raw: String, today: Day, loose: Bool) -> Draft {
        var out = Draft()
        var text = " " + raw.lowercased() + " "

        func take(_ pattern: String) -> [String]? {
            guard let re = try? NSRegularExpression(pattern: pattern),
                  let m = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  let whole = Range(m.range, in: text) else { return nil }
            let groups = (0..<m.numberOfRanges).map { i in Range(m.range(at: i), in: text).map { String(text[$0]) } ?? "" }
            pending = whole
            return groups
        }
        var pending: Range<String.Index>?
        func drop() { if let r = pending { text.replaceSubrange(r, with: " ") }; pending = nil }

        func year(_ s: String) -> Int? {
            guard let v = Int(s) else { return nil }
            if s.count == 4 { return v }
            guard s.count == 2 else { return nil }
            return 2000 + v > today.y + 2 ? 1900 + v : 2000 + v
        }
        func set(_ d: String, _ m: Int?, _ y: String) -> Bool {
            guard out.date == nil, let d = Int(d), let m, (1...12).contains(m), d >= 1, d <= Day.length(m, 2024) else { return false }
            out.date = DayMonth(d: d, m: m, y: year(y))
            return true
        }

        // 14/7, 14.7.98, 14-07-1998
        if let g = take(#"(?<!\d)(\d{1,2})\s?[./-]\s?(\d{1,2})(?:\s?[./-]\s?(\d{4}|\d{2}))?(?!\d)"#), set(g[1], Int(g[2]), g[3]) { drop() }
        // 14. juli 1998, 14 jul
        if out.date == nil,
           let g = take(#"(?<!\d)(\d{1,2})\.?\s?(jan|feb|mar|apr|maj|jun|jul|aug|sep|okt|nov|dec)[a-z]*\.?(?:\s(\d{4}))?(?!\d)"#) {
            let i = ["jan", "feb", "mar", "apr", "maj", "jun", "jul", "aug", "sep", "okt", "nov", "dec"].firstIndex(of: g[2])
            if set(g[1], i.map { $0 + 1 }, g[3]) { drop() }
        }
        // 1407, 140798, 14071998
        if out.date == nil, let g = take(#"(?<!\d)(\d{2})(\d{2})(\d{4}|\d{2})?(?!\d)"#), set(g[1], Int(g[2]), g[3]) { drop() }
        // sæde: 12a, 12 A
        if let g = take(#"(?<![\d\p{L}])(\d{1,2})\s?([a-f])(?![\p{L}\d])"#), let r = Int(g[1]), (1...40).contains(r) {
            out.seat = "\(r)\(g[2].uppercased())"
            drop()
        }
        pending = nil
        if let c = City.find(in: text) { out.city = c.name }
        else if loose {
            let w = City.words(text)
            if (1...2).contains(w.count), w.allSatisfy({ $0.count >= 2 && $0.allSatisfy(\.isLetter) }) {
                out.city = City.unknown(text).name
            }
        }
        return out
    }
}

/// Swipes på den falske hjemmeskærm. Feltet, hvor et sideskift STARTER, tæller, uanset retning.
/// Værdierne ligger som i Stopwatch+/RePhoto: de 4 nederste rækker, kolonne 2-4 = 1…12, det tomme felt = 0.
/// Kolonne 1 er neutral: et swipe derfra bladrer bare.
enum HomeSwipes {
    /// Dato: måned (1-12) → dagens tier (rækken: 0, 1, 2, 3) → dagens ener (1-9, 10 eller tomt = 0)
    static func date(_ values: [Int]) -> DayMonth? {
        guard values.count >= 3, (1...12).contains(values[0]) else { return nil }
        guard let tens = tens(values[1]) else { return nil }
        let day = tens * 10 + ones(values[2])
        guard day >= 1, day <= Day.length(values[0], 2024) else { return nil }
        return DayMonth(d: day, m: values[0], y: nil)
    }

    /// Nummer på bylisten: tier → ener
    static func number(_ values: [Int]) -> Int? {
        guard values.count >= 2 else { return nil }
        let n = ones(values[0]) * 10 + ones(values[1])
        return n > 0 ? n : nil
    }

    private static func tens(_ v: Int) -> Int? { (1...12).contains(v) ? (v - 1) / 3 : nil }
    private static func ones(_ v: Int) -> Int { (1...9).contains(v) ? v : 0 }
}

/// Usynlige taster på forsidens sorte flade: 1-9, 0 i midten nederst, som telefonens blok. Ingen sider at bladre i.
struct SecretPad: Equatable {
    enum Result: Equatable { case digit, wrong, done(Draft), cleared, idle }
    private(set) var digits = ""
    private var last: Double = 0
    /// Så lang en pause nulstiller en halv indtastning
    static let pause: Double = 8

    static func length(_ mode: String) -> Int { ["date": 4, "city": 2, "both": 6][mode] ?? 0 }

    /// Feltet under fingeren. x og y er dele af fladen (0-1). 10 = slet, 11 = intet.
    static func key(_ x: Double, _ y: Double) -> Int? {
        guard (0..<1).contains(x), (0..<1).contains(y) else { return nil }
        let i = Int(y * 4) * 3 + Int(x * 3)
        return i < 9 ? i + 1 : [10, 0, 11][i - 9]
    }

    mutating func press(_ key: Int, mode: String, cities: [String], at now: Double) -> Result {
        if now - last > SecretPad.pause { digits = "" }
        last = now
        let need = SecretPad.length(mode)
        guard need > 0, key != 11 else { return .idle }
        if key == 10 { digits = ""; return .cleared }
        digits += String(key)
        // en forkert dato mærkes med det samme, ikke først til sidst
        guard SecretPad.possible(digits, mode: mode, cities: cities.count) else { digits = ""; return .wrong }
        guard digits.count == need else { return .digit }
        let n = digits.map { Int(String($0))! }
        digits = ""
        var out = Draft()
        if mode != "date" { out.city = City.named(cities[n[0] * 10 + n[1] - 1]).name }
        if mode != "city" { let k = need - 4; out.date = DayMonth(d: n[k] * 10 + n[k + 1], m: n[k + 2] * 10 + n[k + 3]) }
        return .done(out)
    }

    /// Kan cifrene stadig blive til noget?
    static func possible(_ t: String, mode: String, cities: Int) -> Bool {
        var n = t.map { Int(String($0))! }
        if mode != "date" {
            if n.count >= 2 {
                guard (1...max(1, cities)).contains(n[0] * 10 + n[1]), cities > 0 else { return false }
            } else if let a = n.first, a * 10 > cities { return false }
            n = Array(n.dropFirst(2))
        }
        if n.count >= 1, n[0] > 3 { return false }
        if n.count >= 2, !(1...31).contains(n[0] * 10 + n[1]) { return false }
        if n.count >= 3, n[2] > 1 { return false }
        if n.count >= 4 {
            let m = n[2] * 10 + n[3]
            guard (1...12).contains(m), n[0] * 10 + n[1] <= Day.length(m, 2024) else { return false }
        }
        return true
    }
}
