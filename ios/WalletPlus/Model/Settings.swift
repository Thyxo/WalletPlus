// Performerens valg. Gemmes som JSON; nye felter får deres standard ved læsning.
import Foundation

struct Shop: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String
    var place: String
    var amount: String
    var hours: Int
    var transport = false
}

struct Settings: Codable, Equatable {
    // tricket
    var past = false                    // en dato uden år: false = næste gang (forsiden), true = sidste gang (Udløbet)
    var defaultCity = "Barcelona"
    var defaultDays = 45
    var boughtDays = 55
    var homeInput = "date"              // "date" | "city" | "off"
    var padInput = "date"               // usynlige taster på forsiden: "date" | "city" | "both" | "off"
    var padShow = "now"                 // hvornår billetten kommer: "now" | "down" (når skærmen har vendt nedad)
    var cityList = "Paris\nRom\nLondon\nNew York\nBarcelona\nLissabon\nBerlin\nAthen\nTokyo\nReykjavik"
    var searchInput = true
    var homeOnStart = false
    var haptics = true
    // relæ
    var room = "keys"
    var listenGoogle = true
    var listenLock = false
    // billetten
    var designs: [PassDesign] = []      // tom = standardbilletten
    var designID = ""
    var homeCity = "København"
    var airline = "Nordfly"
    var airlineCode = "NF"
    var color = "#12305C"
    var passenger = "Alex Holm"
    // indholdet
    var bank = "Nordbanken"
    var last4 = "4021"
    var cardName = "Debetkort"
    var busName = "Grønbus"
    var ferryName = "Kystfærgen"
    var eventName = "Magiens Aften"
    var orderShop = "Papir & Pap"
    var orderText = "Notesbog A5 - Lærred - Sort + 2 emner"
    var preauth = "Togbilletten"
    var faceID = false
    var shops = [
        Shop(name: "Togbilletten", place: "", amount: "62,00 kr.", hours: 1, transport: true),
        Shop(name: "Torvets Bageri", place: "København V, Region Hovedstaden", amount: "48,00 kr.", hours: 2),
        Shop(name: "Købmanden", place: "København V, Region Hovedstaden", amount: "131,95 kr.", hours: 3),
        Shop(name: "Kystfærgen", place: "", amount: "307,00 kr.", hours: 26, transport: true),
        Shop(name: "Papir & Pap", place: "", amount: "249,00 kr.", hours: 125),
    ]

    static let key = "walletplus.settings"

    /// Gemt JSON lægges oven på standarden
    static func decode(_ data: Data) -> Settings {
        let enc = JSONEncoder(), dec = JSONDecoder()
        guard let base = try? enc.encode(Settings()),
              var dict = (try? JSONSerialization.jsonObject(with: base)) as? [String: Any],
              let saved = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return Settings() }
        for (k, v) in saved where dict[k] != nil { dict[k] = v }
        guard let merged = try? JSONSerialization.data(withJSONObject: dict),
              let s = try? dec.decode(Settings.self, from: merged) else { return Settings() }
        return s
    }

    /// Den valgte billet. Er der ingen gemt, er det flybilletten i de gamle farver.
    var design: PassDesign {
        if let d = designs.first(where: { $0.id == designID }) ?? designs.first { return d }
        var d = PassDesign()
        d.id = "standard"
        d.logo = airline
        d.bg = color
        return d
    }

    /// Gem en redigeret billet og brug den
    mutating func keep(_ d: PassDesign) {
        if let i = designs.firstIndex(where: { $0.id == d.id }) { designs[i] = d } else { designs.append(d) }
        designID = d.id
    }

    var cities: [String] {
        cityList.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
}
