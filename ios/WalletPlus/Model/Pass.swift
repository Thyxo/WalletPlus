// Et kort i Wallet (færge, bus, fly, begivenhed), billetten fra tricket og de almindelige udløbne kort.
import Foundation

struct Field: Codable, Equatable { var label: String, value: String }

struct Pass: Equatable, Identifiable {
    enum Kind { case ferry, bus, plane, event }
    var id: String
    var kind: Kind
    var title: String               // navnet på listen
    var place: String               // "Boardingkort, Aalborg, Region Nordjylland"
    var logo: String
    var bg: String, fg: String, label: String   // farver
    var header: Field
    var left: Field, right: Field
    var aux: [Field]
    var secondary: [Field]
    var qr: String
    var day: Day
    var info: [Field]
    var note: String
    // kun billetten fra tricket (resten bruger det faste udseende til deres slags)
    var header2: Field? = nil           // til venstre for det første
    var logoIcon: String? = nil
    var logoImage = ""
    var symbol: String? = nil
    var thumb = ""
    var code = PassDesign.CodeStyle.qr
    var caption = ""
    var city = ""
    var seat = ""
}

/// Deterministisk tilfældighed: samme by og dato giver altid samme billet
struct Seeded {
    private var x: UInt64
    init(_ s: String) {
        x = 14695981039346656037
        for b in s.utf8 { x = (x ^ UInt64(b)) &* 1099511628211 }
        if x == 0 { x = 1 }
        for _ in 0..<4 { _ = next(2) }
    }
    mutating func next(_ n: Int) -> Int {
        x ^= x << 13; x ^= x >> 7; x ^= x << 17
        return Int((x >> 16) % UInt64(max(1, n)))
    }
}

enum Tickets {
    static func clock(_ minutes: Int) -> String {
        let m = ((minutes % 1440) + 1440) % 1440
        return String(format: "%02d.%02d", m / 60, m % 60)
    }

    static let weekdays = ["mandag", "tirsdag", "onsdag", "torsdag", "fredag", "lørdag", "søndag"]

    /// Billetten fra tricket. nil, hvis intet er valgt. `design` er kun sat, mens der redigeres.
    static func trick(_ d: Draft, _ s: Settings, design: PassDesign? = nil, today: Day) -> Pass? {
        guard !d.isEmpty else { return nil }
        let look = design ?? s.design
        let day = d.date.flatMap { $0.resolve(today: today, past: s.past) } ?? today.adding(s.past ? -s.defaultDays : s.defaultDays)
        let to = City.named(d.city ?? s.defaultCity), from = City.named(s.homeCity)
        var r = Seeded("\(to.code)|\(day.text)|\(s.airlineCode)")
        let dep = 390 + r.next(144) * 5
        let gate = "\(["A", "B", "C"][r.next(3)])\(2 + r.next(28))"
        let flight = "\(s.airlineCode) \(400 + r.next(2500))"
        let seat = d.seat ?? "\(4 + r.next(26))\(["A", "C", "D", "F"][r.next(4)])"
        let letters = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        let booking = String((0..<6).map { _ in letters[r.next(letters.count)] })
        // købt: før i dag, og før rejsen
        let bought = min(day, today).adding(-s.boughtDays)
        let arrive = clock(dep + to.minutes + to.zone * 60)
        let v = ["by": to.name, "kode": to.code, "dato": day.text, "langdato": day.long, "dag": weekdays[day.weekday], "sæde": seat,
                 "række": String(seat.prefix { $0.isNumber }), "navn": s.passenger, "fra": from.name, "frakode": from.code, "fly": flight, "gate": gate,
                 "boarding": clock(dep - 40), "afgang": clock(dep), "ankomst": arrive, "booking": booking, "købt": bought.long, "selskab": look.logo]
        func t(_ x: String) -> String { PassDesign.fill(x, v) }
        func f(_ x: Field) -> Field { Field(label: t(x.label), value: t(x.value)) }
        var info = [Field(label: "Bookingnummer", value: booking), Field(label: "Købt", value: bought.long)]
        if !look.event {
            info += [Field(label: "Rejse", value: "\(from.name) – \(to.name)"), Field(label: "Ankomst", value: arrive)]
            if look.symbol == "airplane" { info.append(Field(label: "Bagage", value: "1 × 8 kg håndbagage")) }
        }
        var p = Pass(id: "trick", kind: look.event ? .event : .plane, title: t(look.title), place: t(look.place),
                     logo: t(look.logo), bg: look.bg, fg: look.fg, label: look.label,
                     header: look.header.last.map(f) ?? Field(label: "", value: ""),
                     left: f(look.left), right: f(look.right), aux: look.aux.map(f), secondary: look.secondary.map(f),
                     qr: t(look.codeText), day: day, info: info, note: t(look.note))
        p.header2 = look.header.count > 1 ? f(look.header[0]) : nil
        p.logoIcon = look.logoIcon
        p.logoImage = look.logoImage
        p.symbol = look.symbol
        p.thumb = look.thumb
        p.code = look.code
        p.caption = t(look.caption)
        p.city = to.name
        p.seat = seat
        return p
    }

    /// 24 almindelige udløbne kort. `anchor` = dagen appen blev åbnet første gang.
    static func decoys(_ s: Settings, anchor: Day) -> [Pass] {
        // (dage siden, slags, variant)
        let plan: [(Int, Pass.Kind, Int)] = [
            (3, .ferry, 0), (15, .bus, 0), (17, .bus, 1), (73, .event, 0), (73, .event, 1), (75, .bus, 0), (81, .bus, 1), (96, .ferry, 1),
            (99, .ferry, 0), (128, .plane, 0), (135, .plane, 1), (152, .bus, 0), (154, .bus, 1), (171, .ferry, 1), (174, .ferry, 0), (203, .event, 2),
            (226, .bus, 0), (229, .bus, 1), (262, .plane, 2), (266, .plane, 3), (301, .bus, 0), (303, .bus, 1), (340, .ferry, 1), (343, .ferry, 0),
        ]
        return plan.enumerated().map { i, p in decoy(i, day: anchor.adding(-p.0), kind: p.1, v: p.2, s) }
    }

    private static func decoy(_ i: Int, day: Day, kind: Pass.Kind, v: Int, _ s: Settings) -> Pass {
        var r = Seeded("lokke\(i)\(day.text)")
        let id = "lokke\(i)"
        let booking = String(3_000_000_000 + r.next(900_000_000))
        let book = Field(label: "Bookingnummer", value: booking)
        switch kind {
        case .ferry:
            let out = v == 0
            let dep = [540, 660, 1020, 1140][r.next(4)]
            let a = Field(label: "BALLEN", value: "BAL"), b = Field(label: "KALUNDBORG", value: "KAL")
            return Pass(id: id, kind: .ferry, title: "\(s.ferryName) billet", place: "Boardingkort", logo: s.ferryName.uppercased(),
                        bg: "#1B43E0", fg: "#FFFFFF", label: "#FFFFFF", header: Field(label: "AFREJSE", value: day.text),
                        left: out ? a : b, right: out ? b : a,
                        aux: [Field(label: "AFGANG", value: clock(dep)), Field(label: "ANKOMST", value: clock(dep + 80))], secondary: [],
                        qr: "Udløbet billet \(booking)", day: day, info: [book],
                        note: "Tak, fordi du sejler med os.\n- Vær på havnen senest 15 minutter før afgang.")
        case .bus:
            let up = v == 0
            let dep = [500, 690, 930, 1005][r.next(4)]
            let aal = Field(label: "AALBORG (BUSTERMINAL)", value: ""), kbh = Field(label: "KØBENHAVN (BUSTERMINAL)", value: "")
            return Pass(id: id, kind: .bus, title: "\(s.busName) Billet",
                        place: up ? "Boardingkort, Aalborg, Region Nordjylland" : "Boardingkort, København V, Region Hovedstaden", logo: s.busName,
                        bg: "#FFFFFF", fg: "#222222", label: "#1E8800", header: Field(label: "DATO", value: day.text),
                        left: Field(label: (up ? aal : kbh).label, value: clock(dep)), right: Field(label: (up ? kbh : aal).label, value: clock(dep + 310)),
                        aux: [Field(label: "BUS", value: "\(600 + r.next(60))"), Field(label: "SÆDE", value: "\(2 + r.next(18))\(["A", "B", "C", "D"][r.next(4)])")],
                        secondary: [Field(label: "PASSAGER", value: s.passenger)],
                        qr: "Udløbet billet \(booking) \(s.busName) \(day.long)", day: day, info: [book],
                        note: "Tak, fordi du har valgt at rejse med os.\n- Ankom i god tid til boarding – gerne 15 minutter før afgang\n\n- Sørg for, at din bagage opfylder kravene.")
        case .plane:
            let trip = [("København", "Rom"), ("Rom", "København"), ("København", "London"), ("London", "København")][v % 4]
            let a = City.named(trip.0), b = City.named(trip.1)
            let dep = 420 + r.next(120) * 5
            return Pass(id: id, kind: .plane, title: "\(s.airline) Boardingkort", place: "Boardingkort, \(a.name)", logo: s.airline,
                        bg: s.color, fg: "#FFFFFF", label: "#A9C4EC", header: Field(label: "DATO", value: day.text),
                        left: Field(label: a.name.uppercased(), value: a.code), right: Field(label: b.name.uppercased(), value: b.code),
                        aux: [Field(label: "FLY", value: "\(s.airlineCode) \(400 + r.next(2500))"), Field(label: "GATE", value: "B\(2 + r.next(20))"),
                              Field(label: "AFGANG", value: clock(dep)), Field(label: "SÆDE", value: "\(5 + r.next(24))\(["A", "C", "D", "F"][r.next(4)])")],
                        secondary: [Field(label: "PASSAGER", value: s.passenger), Field(label: "KLASSE", value: "Economy")],
                        qr: "Udløbet billet \(booking)", day: day, info: [book], note: "Tak, fordi du rejser med os.")
        case .event:
            return Pass(id: id, kind: .event, title: v == 2 ? "Sommerkoncert" : s.eventName,
                        place: "Billet til begivenhed, København V, Region Hovedstaden", logo: v == 2 ? "Sommerkoncert" : s.eventName,
                        bg: v == 2 ? "#5B2333" : "#1B2340", fg: "#FFFFFF", label: "#E8677A", header: Field(label: "DATO", value: day.text),
                        left: Field(label: "BEGIVENHED", value: v == 2 ? "Sommerkoncert" : s.eventName), right: Field(label: "", value: ""),
                        aux: [Field(label: "DØRE", value: "19.00"), Field(label: "START", value: "20.00")],
                        secondary: [Field(label: "RÆKKE", value: "\(3 + r.next(9))"), Field(label: "PLADS", value: "\(11 + r.next(9) + v)")],
                        qr: "Udløbet billet \(booking)", day: day, info: [book], note: "Vis billetten ved indgangen.")
        }
    }

    /// Udløbne kort, nyeste først. Billetten ligger mellem de andre på sin dato.
    static func expired(_ decoys: [Pass], trick: Pass?, today: Day) -> [Pass] {
        var l = decoys
        if let t = trick, t.day < today { l.append(t) }
        return l.enumerated().sorted { ($1.element.day, $0.offset) < ($0.element.day, $1.offset) }.map(\.element)
    }
}

/// Finder betalingskortet på et screenshot af den ægte Wallet (sort baggrund, bredt kort under titlen)
enum CardCrop {
    struct Rect: Equatable { var x: Int, y: Int, w: Int, h: Int }

    static func find(_ img: RGBA8) -> Rect? {
        let w = img.w, h = img.h
        guard w > 100, h > w else { return nil }
        func lit(_ x: Int, _ y: Int) -> Bool {
            let k = (y * w + x) * 4
            return Int(img.px[k]) + Int(img.px[k + 1]) + Int(img.px[k + 2]) > 45
        }
        // en række tilhører kortet, når begge kanter er lyse (teksten på kortet kan være sort)
        let edges = [65, 72, 80, 925, 932, 938].map { w * $0 / 1000 }
        func row(_ y: Int) -> Bool { edges.allSatisfy { lit($0, y) } }
        var y = h * 10 / 100
        while y < h * 60 / 100 {
            guard row(y) else { y += 1; continue }
            var e = y
            while e + 1 < h, row(e + 1) { e += 1 }
            let hh = e - y + 1
            // betalingskort: 1,586 : 1
            let mid = (y + e) / 2
            var a = w / 2, b = w / 2
            while a > 0, lit(a - 1, mid) { a -= 1 }
            while b < w - 1, lit(b + 1, mid) { b += 1 }
            let ww = b - a + 1
            let ratio = Double(ww) / Double(hh)
            if ww > w * 80 / 100, ratio > 1.45, ratio < 1.75 {
                // de afrundede hjørner skjuler de yderste rækker: brug kortets faste mål om midten
                let full = Int((Double(ww) * 221 / 353).rounded())
                return Rect(x: a, y: max(0, y - (full - hh) / 2), w: ww, h: full)
            }
            y = e + 1
        }
        return nil
    }
}

struct RGBA8 {
    var w: Int
    var h: Int
    var px: [UInt8]
}
