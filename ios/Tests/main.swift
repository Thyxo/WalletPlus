// Hurtig test af Model/ (swiftc ios/WalletPlus/Model/*.swift ios/Tests/main.swift -o /tmp/t && /tmp/t)
import Foundation

var failed = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { failed += 1; print("FEJL (\(line)): \(what)") } }

let today = Day(y: 2026, m: 12, d: 28)
func p(_ s: String, loose: Bool = true) -> Draft { TicketInput.parse(s, today: today, loose: loose) }

// datoer
check(today.adding(4) == Day(y: 2027, m: 1, d: 1), "årsskifte")
check(today.adding(-55).long == "3. november 2026", "købt: \(today.adding(-55).long)")
check(Day(y: 2027, m: 7, d: 14).text == "14. jul. 2027", "kort dato")
check(DayMonth(d: 14, m: 7).resolve(today: today, past: false) == Day(y: 2027, m: 7, d: 14), "næste")
check(DayMonth(d: 14, m: 7).resolve(today: today, past: true) == Day(y: 2026, m: 7, d: 14), "sidste")
check(DayMonth(d: 28, m: 12).resolve(today: today, past: false) == Day(y: 2027, m: 12, d: 28), "i dag → næste år")
check(DayMonth(d: 29, m: 2).resolve(today: today, past: false) == Day(y: 2028, m: 2, d: 29), "skuddag")
check(DayMonth(d: 29, m: 2).resolve(today: today, past: true) == Day(y: 2024, m: 2, d: 29), "skuddag bagud")

// tekst
check(p("rom 14/7 12a") == Draft(city: "Rom", date: DayMonth(d: 14, m: 7), seat: "12A"), "rom \(p("rom 14/7 12a"))")
check(p("New York 1407") == Draft(city: "New York", date: DayMonth(d: 14, m: 7)), "ny")
check(p("14. juli 1998") == Draft(date: DayMonth(d: 14, m: 7, y: 1998)), "lang dato")
check(p("3 maj paris 7 F") == Draft(city: "Paris", date: DayMonth(d: 3, m: 5), seat: "7F"), "maj")
check(p("140798").date == DayMonth(d: 14, m: 7, y: 1998), "ddmmåå")
check(p("14-07-1998").date == DayMonth(d: 14, m: 7, y: 1998), "streger")
check(p("flybilletter til lissabon").city == "Lissabon", "by i en sætning")
check(p("Tromsø").city == "Tromsø" && p("tromso").city == "Tromsø", "ø")
check(p("romantisk middag for to").city == nil, "rom inde i et ord")
check(p("skagen").city == "Skagen" && p("skagen", loose: false).city == nil, "ukendt by")
check(p("hvad er klokken nu").isEmpty, "en sætning er ikke en by")
check(p("").isEmpty, "tom")
check(p("9999").date == nil, "ugyldig dato")
check(City.unknown("Skagen").code == "SKA" && City.unknown("Ø").code.count == 3, "kode")
check(Set(City.all.map(\.code)).count == City.all.count && City.all.count > 120, "bylisten: \(City.all.count)")

// samling fra flere kilder
var d = Draft(date: DayMonth(d: 1, m: 2))
d.merge(p("rom"))
check(d == Draft(city: "Rom", date: DayMonth(d: 1, m: 2)), "by oven i dato")

// swipes: juli = 7, tier 1 = række 2 (4-6), ener 4
check(HomeSwipes.date([7, 5, 4]) == DayMonth(d: 14, m: 7), "14/7")
check(HomeSwipes.date([12, 1, 10]) == nil, "dag 00")
check(HomeSwipes.date([12, 11, 13]) == DayMonth(d: 30, m: 12), "30/12")
check(HomeSwipes.date([2, 10, 1]) == nil, "31/2")
check(HomeSwipes.date([13, 1, 1]) == nil && HomeSwipes.date([7, 5]) == nil, "ufuldstændig")
for m in 1...12 { for x in 1...Day.length(m, 2024) {
    check(HomeSwipes.date([m, x / 10 * 3 + 2, x % 10 == 0 ? 10 : x % 10]) == DayMonth(d: x, m: m), "alle datoer \(x)/\(m)")
} }
check(HomeSwipes.number([10, 7]) == 7 && HomeSwipes.number([1, 13]) == 10 && HomeSwipes.number([13, 13]) == nil, "nummer")

// billetten
var s = Settings()
let t = Tickets.trick(p("rom 14/7 12a"), s, today: today)!
check(t == Tickets.trick(p("rom 14/7 12a"), s, today: today)!, "deterministisk")
check(t.right == Field(label: "ROM", value: "FCO") && t.left.value == "CPH", "byer")
check(t.aux.last == Field(label: "SÆDE", value: "12A"), "sæde")
check(t.day == Day(y: 2027, m: 7, d: 14) && t.qr.contains("14. juli 2027") && t.qr.contains("Købt 3. november 2026"), "QR: \(t.qr)")
check(Tickets.trick(Draft(), s, today: today) == nil, "intet valgt")
let decoys = Tickets.decoys(s, anchor: today)
check(Tickets.expired(decoys, trick: t, today: today).count == 24, "kommende billet er ikke udløbet")
s.past = true
let old = Tickets.trick(p("rom 14/7"), s, today: today)!
let list = Tickets.expired(decoys, trick: old, today: today)
check(list.count == 25, "25 kort")
check(zip(list, list.dropFirst()).allSatisfy { $0.day >= $1.day }, "nyeste først")
check(list.first?.id != "trick" && list.contains { $0.id == "trick" }, "billetten ligger mellem de andre")
check(old.info.contains { $0.label == "Købt" && $0.value == "20. maj 2026" }, "købt før rejsen \(old.info)")
check(Tickets.clock(1445) == "00.05" && Tickets.clock(-60) == "23.00", "klokken")

// fletteord og design
check(PassDesign.fill("Til {by} ({BY}) {ukendt} {", ["by": "Århus"]) == "Til Århus (ÅRHUS) {ukendt} {", "fletteord")
check(Day(y: 2026, m: 12, d: 28).weekday == 0 && Day(y: 1965, m: 8, d: 15).weekday == 6, "ugedag")
s = Settings()
for x in PassDesign.templates {
    let q = Tickets.trick(p("rom 14/7 12a"), s, design: x, today: today)!
    let all = [q.title, q.place, q.logo, q.qr, q.caption, q.note, q.header.value, q.header2?.value ?? "", q.left.label, q.left.value, q.right.value]
        + (q.aux + q.secondary).flatMap { [$0.label, $0.value] }
    check(!all.contains { $0.contains("{") }, "\(x.name): fletteord uden værdi \(all)")
    check(q.qr.contains("Rom") && q.qr.contains("14. juli 2027") && q.city == "Rom" && q.seat == "12A", "\(x.name): koden")
    for r in PassDesign.Row.allCases { check(x[r].count <= r.most, "\(x.name): for mange felter") }
}
check(Set(PassDesign.templates.map(\.id)).count == PassDesign.templates.count, "skabelon-id")
let every = PassDesign.words.map { "{\($0.key)}" }.joined(separator: " ")
var x = PassDesign(); x.note = every
check(!Tickets.trick(p("rom"), s, design: x, today: today)!.note.contains("{"), "alle fletteord har en værdi")
check(x.add(.aux) == nil && x.add(.header) == .header(1) && x.add(.header) == nil, "fuld række")
check(x.move(.aux(0), by: 1) == .aux(1) && x.aux[1].label == "FLY" && x.move(.aux(3), by: 1) == .aux(3), "flyt")
x.remove(.aux(1)); check(x.aux.map(\.label) == ["GATE", "AFGANG", "SÆDE"], "slet")
x.set(.left, Field(label: "A", value: "B")); check(x.field(.left)?.value == "B" && x.field(.aux(9)) == nil, "ret felt")
s.airline = "Gammel"; s.color = "#010203"
check(s.design.logo == "Gammel" && s.design.bg == "#010203", "gamle indstillinger bliver til billetten")
s.keep(x); s.keep(PassDesign()); s.keep(x)
check(s.designs.count == 2 && s.design == x, "gem")
check(Settings.decode(try! JSONEncoder().encode(s)) == s, "gemt og læst")
let thin = Settings.decode(Data(#"{"designs":[{"id":"a","logo":"Hej","code":"fremtid"}],"designID":"a"}"#.utf8))
check(thin.design.logo == "Hej" && thin.design.code == .qr && thin.design.aux.count == 4, "delvis billet")
s = Settings()

// usynlige taster
func tap(_ t: String, _ mode: String, _ gap: Double = 0.4) -> SecretPad.Result {
    var pad = SecretPad(), r = SecretPad.Result.idle
    for (i, c) in t.enumerated() { r = pad.press(Int(String(c))!, mode: mode, cities: s.cities, at: 100 + Double(i) * gap) }
    return r
}
for m in 1...12 { for d in 1...Day.length(m, 2024) {
    check(tap(String(format: "%02d%02d", d, m), "date") == .done(Draft(date: DayMonth(d: d, m: m))), "taster \(d)/\(m)")
} }
check(tap("4", "date") == .wrong && tap("32", "date") == .wrong && tap("3102", "date") == .wrong && tap("1413", "date") == .wrong, "umulig dato")
check(tap("02", "city") == .done(Draft(city: "Rom")) && tap("10", "city") == .done(Draft(city: "Reykjavik")) && tap("11", "city") == .wrong, "by")
check(tap("021407", "both") == .done(Draft(city: "Rom", date: DayMonth(d: 14, m: 7))), "by og dato")
check(tap("1407", "date", 9) != .done(Draft(date: DayMonth(d: 14, m: 7))) && tap("1", "off") == .idle, "pause og fra")
check(SecretPad.key(0.1, 0.1) == 1 && SecretPad.key(0.9, 0.6) == 9 && SecretPad.key(0.5, 0.9) == 0 && SecretPad.key(0.1, 0.9) == 10, "felter")

// indstillinger: manglende og ukendte felter
let partial = Settings.decode(Data(#"{"room":"test","ukendt":1}"#.utf8))
check(partial.room == "test" && partial.airline == Settings().airline, "delvis JSON")
check(Settings.decode(Data("x".utf8)).room == "keys", "ødelagt JSON")

// kort-udklip: et syntetisk screenshot, 393 × 852, kortet 353 × 221 ved (20, 125)
var img = RGBA8(w: 393, h: 852, px: [UInt8](repeating: 0, count: 393 * 852 * 4))
func fill(_ x0: Int, _ y0: Int, _ w: Int, _ h: Int, _ v: UInt8) {
    for y in y0..<(y0 + h) { for x in x0..<(x0 + w) { for c in 0..<3 { img.px[(y * 393 + x) * 4 + c] = v } } }
}
fill(20, 60, 100, 40, 255)
check(CardCrop.find(img) == nil, "intet kort")
fill(20, 125, 353, 221, 210)
fill(42, 145, 280, 30, 0)   // sort tekst på kortet
check(CardCrop.find(img) == CardCrop.Rect(x: 20, y: 125, w: 353, h: 221), "kortet \(String(describing: CardCrop.find(img)))")

print(failed == 0 ? "Alt OK" : "\(failed) fejl")
exit(failed == 0 ? 0 : 1)
