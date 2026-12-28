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
