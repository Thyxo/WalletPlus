// Billettens udseende, som det rettes i editoren. Teksterne kan have fletteord ({by}, {dato} …), der udfyldes med
// det, tilskueren har valgt. Alle felter har en standard ved læsning, så gamle gemte billetter altid kan åbnes.
import Foundation

struct PassDesign: Codable, Equatable, Identifiable {
    var id = UUID().uuidString
    var name = "Fly"
    var event = false                   // koncertbillet: én stor linje og hak foroven
    var title = "{selskab} Boardingkort" // navnet på listen under Udløbet
    var place = "Boardingkort, {fra}"
    var logo = "Nordfly"
    var logoIcon = "airplane.circle.fill"
    var logoImage = ""                  // billedfil i stedet for ikon og tekst
    var bg = "#12305C", fg = "#FFFFFF", label = "#A9C4EC"
    var header = [Field(label: "DATO", value: "{dato}")]
    var left = Field(label: "{FRA}", value: "{frakode}")
    var right = Field(label: "{BY}", value: "{kode}")
    var symbol = "airplane"
    var thumb = ""                      // billede til højre (koncert)
    var aux = [Field(label: "FLY", value: "{fly}"), Field(label: "GATE", value: "{gate}"),
               Field(label: "AFGANG", value: "{afgang}"), Field(label: "SÆDE", value: "{sæde}")]
    var secondary = [Field(label: "PASSAGER", value: "{navn}"), Field(label: "KLASSE", value: "Economy")]
    var code = CodeStyle.qr
    var codeText = PassDesign.standardCode
    var caption = ""
    var note = "Tak, fordi du rejser med os.\n- Vær ved gaten senest 20 minutter før afgang.\n\n- Husk gyldigt pas eller andet billed-ID."

    enum CodeStyle: String, Codable, CaseIterable { case qr, pdf417, aztec, line, none }

    static let standardCode = "BOARDINGKORT\n{fra} ({frakode}) - {by} ({kode})\n{langdato}\nSæde {sæde}\nPassager: {navn}\nKøbt {købt}"

    init() {}

    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func get<T: Decodable>(_ k: CodingKeys, _ into: inout T) { if let v = try? c.decodeIfPresent(T.self, forKey: k) { into = v } }
        get(.id, &id); get(.name, &name); get(.event, &event); get(.title, &title); get(.place, &place)
        get(.logo, &logo); get(.logoIcon, &logoIcon); get(.logoImage, &logoImage)
        get(.bg, &bg); get(.fg, &fg); get(.label, &label)
        get(.header, &header); get(.left, &left); get(.right, &right); get(.symbol, &symbol); get(.thumb, &thumb)
        get(.aux, &aux); get(.secondary, &secondary)
        get(.code, &code); get(.codeText, &codeText); get(.caption, &caption); get(.note, &note)
    }

    // MARK: Felterne

    /// Et sted på billetten, der kan trykkes på i editoren
    enum Slot: Hashable {
        case logo, symbol, thumb, code
        case left, right
        case header(Int), aux(Int), secondary(Int)

        var row: Row? {
            switch self {
            case .header: return .header
            case .aux: return .aux
            case .secondary: return .secondary
            default: return nil
            }
        }
        var index: Int {
            switch self { case .header(let i), .aux(let i), .secondary(let i): return i; default: return 0 }
        }
        var isField: Bool { row != nil || self == .left || self == .right }
    }

    enum Row: String, CaseIterable {
        case header, aux, secondary
        var most: Int { self == .header ? 2 : 4 }
        func slot(_ i: Int) -> Slot {
            switch self { case .header: return .header(i); case .aux: return .aux(i); case .secondary: return .secondary(i) }
        }
    }

    subscript(row: Row) -> [Field] {
        get { switch row { case .header: return header; case .aux: return aux; case .secondary: return secondary } }
        set { switch row { case .header: header = newValue; case .aux: aux = newValue; case .secondary: secondary = newValue } }
    }

    func field(_ s: Slot) -> Field? {
        if let r = s.row { return self[r].indices.contains(s.index) ? self[r][s.index] : nil }
        return s == .left ? left : s == .right ? right : nil
    }

    mutating func set(_ s: Slot, _ f: Field) {
        if let r = s.row { if self[r].indices.contains(s.index) { self[r][s.index] = f } }
        else if s == .left { left = f } else if s == .right { right = f }
    }

    /// Nyt felt sidst i rækken. nil, når rækken er fuld.
    mutating func add(_ r: Row) -> Slot? {
        guard self[r].count < r.most else { return nil }
        self[r].append(Field(label: "FELT", value: "Tekst"))
        return r.slot(self[r].count - 1)
    }

    mutating func remove(_ s: Slot) {
        if let r = s.row, self[r].indices.contains(s.index) { self[r].remove(at: s.index) }
    }

    /// Flyt feltet én plads. Er det yderst, går det ikke længere.
    mutating func move(_ s: Slot, by n: Int) -> Slot {
        guard let r = s.row, self[r].indices.contains(s.index), self[r].indices.contains(s.index + n) else { return s }
        self[r].swapAt(s.index, s.index + n)
        return r.slot(s.index + n)
    }

    // MARK: Fletteord

    static let words: [(key: String, name: String)] = [
        ("by", "By"), ("kode", "Bykode"), ("dato", "Dato"), ("langdato", "Lang dato"), ("dag", "Ugedag"), ("sæde", "Sæde"), ("række", "Række"),
        ("navn", "Navn"), ("fra", "Fra"), ("frakode", "Frakode"), ("fly", "Rutenr."), ("gate", "Gate"), ("boarding", "Boarding"),
        ("afgang", "Afgang"), ("ankomst", "Ankomst"), ("booking", "Booking"), ("købt", "Købt"), ("selskab", "Selskab"),
    ]

    /// {by} → Rom, {BY} → ROM. Ukendte ord bliver stående.
    static func fill(_ t: String, _ v: [String: String]) -> String {
        guard t.contains("{") else { return t }
        var out = "", rest = Substring(t)
        while let a = rest.firstIndex(of: "{"), let b = rest[a...].firstIndex(of: "}") {
            let key = String(rest[rest.index(after: a)..<b])
            out += rest[..<a]
            if let x = v[key.lowercased()] { out += key.count > 1 && key == key.uppercased() ? x.uppercased() : x }
            else { out += rest[a...b] }
            rest = rest[rest.index(after: b)...]
        }
        return out + rest
    }

    // MARK: Skabeloner

    static var templates: [PassDesign] {
        let fly = PassDesign()

        var board = PassDesign()
        board.name = "Fly med stribekode"
        board.logo = "ALTAN"; board.logoIcon = "line.3.horizontal"
        board.bg = "#1C3850"; board.label = "#8FC4DE"
        board.header = [Field(label: "GATE", value: "{gate}"), Field(label: "FLY", value: "{fly}")]
        board.aux = [Field(label: "DATO", value: "{dato}"), Field(label: "BOARDING", value: "{boarding}"), Field(label: "SÆDE", value: "{sæde}")]
        board.code = .pdf417
        board.caption = "{fly} SÆDE {sæde}"

        var train = PassDesign()
        train.name = "Tog"
        train.title = "{selskab} billet"; train.place = "Billet, {fra}"
        train.logo = "Skinnen"; train.logoIcon = "tram.fill"; train.symbol = "train.side.front.car"
        train.bg = "#7A1626"; train.label = "#F1B9C0"
        train.aux = [Field(label: "TOG", value: "{fly}"), Field(label: "AFGANG", value: "{afgang}"),
                     Field(label: "VOGN", value: "{række}"), Field(label: "PLADS", value: "{sæde}")]
        train.secondary = [Field(label: "REJSENDE", value: "{navn}"), Field(label: "TYPE", value: "Standard")]
        train.code = .aztec
        train.codeText = "TOGBILLET\n{fra} - {by}\n{langdato}\nPlads {sæde}\n{navn}\nKøbt {købt}"
        train.note = "Tak, fordi du rejser med os.\n- Vis billetten til personalet i toget."

        var show = PassDesign()
        show.name = "Koncert"
        show.event = true
        show.title = "Koncert i {by}"; show.place = "Billet til begivenhed, {by}"
        show.logo = "Aftenscenen"; show.logoIcon = "music.note"; show.symbol = ""
        show.bg = "#2A1740"; show.label = "#E59BD0"
        show.left = Field(label: "KONCERT", value: "Live i {by}"); show.right = Field(label: "", value: "")
        show.aux = [Field(label: "DØRE", value: "19.00"), Field(label: "START", value: "20.00")]
        show.secondary = [Field(label: "NAVN", value: "{navn}"), Field(label: "RÆKKE", value: "{række}"), Field(label: "PLADS", value: "{sæde}")]
        show.codeText = "KONCERTBILLET\n{by}\n{langdato}\nPlads {sæde}\n{navn}\nKøbt {købt}"
        show.note = "Vis billetten ved indgangen."

        return [fly, board, train, show].map { var d = $0; d.id = "skabelon-" + d.name; return d }
    }
}
