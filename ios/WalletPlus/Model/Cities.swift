// Byerne: dansk navn, lufthavnskode, flyvetid fra København (minutter), tidsforskel (timer) og andre stavemåder.
import Foundation

struct City: Equatable {
    var name: String, code: String, minutes: Int, zone: Int
    var aliases: [String] = []
    var known = true

    static let all: [City] = table.split(separator: "\n").compactMap { line in
        let p = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        guard p.count >= 4, let min = Int(p[2]), let z = Int(p[3]) else { return nil }
        return City(name: p[0], code: p[1], minutes: min, zone: z,
                    aliases: p.count > 4 ? p[4].split(separator: ",").map(String.init) : [])
    }

    static func fold(_ s: String) -> String {
        var t = s.lowercased()
        for (a, b) in [("æ", "ae"), ("ø", "oe"), ("å", "aa"), ("ö", "oe"), ("ä", "ae"), ("ü", "u"), ("é", "e"), ("è", "e"),
                       ("ã", "a"), ("á", "a"), ("ç", "c"), ("í", "i"), ("ó", "o"), ("ñ", "n")] {
            t = t.replacingOccurrences(of: a, with: b)
        }
        return t
    }

    private static let lookup: [(key: String, index: Int)] = all.enumerated()
        .flatMap { i, c in ([c.name] + c.aliases).map { (fold($0), i) } }
        .sorted { $0.0.count > $1.0.count }

    /// Længste bynavn, der står som hele ord i teksten
    static func find(in text: String) -> City? {
        let hay = " " + words(fold(text)).joined(separator: " ") + " "
        return lookup.first { hay.contains(" " + words($0.key).joined(separator: " ") + " ") }.map { all[$0.index] }
    }

    static func words(_ s: String) -> [String] {
        s.split { !($0.isLetter || $0.isNumber) }.map(String.init)
    }

    /// En by, der ikke er på listen: koden er de første tre bogstaver
    static func unknown(_ raw: String) -> City {
        let w = words(raw)
        let name = w.map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
        let letters = fold(w.joined()).uppercased().filter { $0 >= "A" && $0 <= "Z" }
        let code = String((letters + "XXX").prefix(3))
        return City(name: name, code: code, minutes: 130, zone: 0, known: false)
    }

    static func named(_ s: String) -> City { find(in: s) ?? unknown(s) }

    private static let table = """
    København|CPH|0|0|copenhagen,kbh
    Aalborg|AAL|45|0|ålborg
    Aarhus|AAR|40|0|århus
    Billund|BLL|45|0
    Bornholm|RNN|35|0|rønne
    Rom|FCO|155|0|rome,roma
    Paris|CDG|115|0
    London|LHR|115|-1
    New York|JFK|515|-6|ny,manhattan
    Barcelona|BCN|175|0
    Madrid|MAD|200|0
    Lissabon|LIS|230|-1|lisbon,lisboa
    Porto|OPO|215|-1|oporto
    Berlin|BER|60|0
    Hamborg|HAM|50|0|hamburg
    München|MUC|95|0|munich,munchen,muenchen
    Frankfurt|FRA|90|0
    Köln|CGN|85|0|cologne,koln
    Düsseldorf|DUS|80|0|dusseldorf
    Amsterdam|AMS|90|0
    Bruxelles|BRU|95|0|brussels,brussel
    Wien|VIE|100|0|vienna
    Prag|PRG|80|0|prague,praha
    Budapest|BUD|110|0
    Warszawa|WAW|85|0|warsaw
    Krakow|KRK|95|0|krakau
    Gdansk|GDN|60|0
    Oslo|OSL|70|0
    Bergen|BGO|80|0
    Tromsø|TOS|150|0|tromso
    Stockholm|ARN|70|0
    Göteborg|GOT|45|0|gothenburg,goteborg
    Helsinki|HEL|95|1|helsingfors
    Rovaniemi|RVN|150|1|lapland
    Reykjavik|KEF|195|-1|island,iceland
    Nuuk|GOH|285|-3|grønland,godthåb
    Torshavn|FAE|130|-1|tórshavn,færøerne
    Tallinn|TLL|95|1
    Riga|RIX|95|1
    Vilnius|VNO|95|1
    Dublin|DUB|135|-1
    Edinburgh|EDI|110|-1
    Manchester|MAN|115|-1
    Liverpool|LPL|115|-1
    Milano|MXP|115|0|milan
    Venedig|VCE|115|0|venice,venezia
    Firenze|FLR|130|0|florence
    Pisa|PSA|130|0
    Bologna|BLQ|120|0
    Napoli|NAP|165|0|naples
    Sicilien|PMO|185|0|palermo,sicily
    Sardinien|CAG|170|0|cagliari,sardinia
    Verona|VRN|110|0
    Nice|NCE|135|0
    Lyon|LYS|115|0
    Marseille|MRS|135|0
    Bordeaux|BOD|140|0
    Zürich|ZRH|105|0|zurich
    Genève|GVA|115|0|geneva,geneve
    Athen|ATH|205|1|athens
    Kreta|CHQ|230|1|crete,chania
    Santorini|JTR|225|1
    Rhodos|RHO|220|1|rhodes
    Mykonos|JMK|215|1
    Korfu|CFU|180|1|corfu
    Cypern|LCA|235|1|larnaca,cyprus
    Malta|MLA|200|0
    Split|SPU|130|0
    Dubrovnik|DBV|140|0
    Zagreb|ZAG|110|0
    Beograd|BEG|135|0|belgrade
    Sofia|SOF|160|1
    Bukarest|OTP|155|1|bucharest
    Istanbul|IST|195|2
    Antalya|AYT|225|2
    Malaga|AGP|225|0|málaga
    Sevilla|SVQ|220|0|seville
    Valencia|VLC|190|0
    Alicante|ALC|205|0
    Mallorca|PMI|175|0|palma,majorca
    Ibiza|IBZ|180|0
    Tenerife|TFS|325|-1
    Gran Canaria|LPA|320|-1|las palmas
    Lanzarote|ACE|305|-1
    Madeira|FNC|270|-1|funchal
    Marrakech|RAK|255|-1|marrakesh
    Casablanca|CMN|250|-1
    Kairo|CAI|270|1|cairo
    Hurghada|HRG|300|1
    Tel Aviv|TLV|255|1
    Dubai|DXB|380|3
    Abu Dhabi|AUH|385|3
    Doha|DOH|360|2
    Zanzibar|ZNZ|600|2
    Nairobi|NBO|530|2
    Cape Town|CPT|780|1|kapstaden
    Johannesburg|JNB|720|1
    Mumbai|BOM|510|4|bombay
    Delhi|DEL|470|4|new delhi
    Kathmandu|KTM|560|4|nepal
    Maldiverne|MLE|610|4|maldives,male
    Bangkok|BKK|640|6
    Phuket|HKT|680|6
    Singapore|SIN|750|7
    Bali|DPS|900|7|denpasar
    Hanoi|HAN|650|6
    Ho Chi Minh|SGN|700|6|saigon
    Hong Kong|HKG|700|7|hongkong
    Shanghai|PVG|660|7
    Beijing|PEK|580|7|peking
    Tokyo|HND|780|8|tokio
    Kyoto|KIX|800|8|osaka
    Seoul|ICN|680|8
    Sydney|SYD|1300|10
    Melbourne|MEL|1310|10
    Auckland|AKL|1500|12|new zealand
    Boston|BOS|485|-6
    Washington|IAD|530|-6
    Chicago|ORD|540|-7
    Miami|MIA|625|-6
    Orlando|MCO|620|-6
    Los Angeles|LAX|680|-9|la,hollywood
    San Francisco|SFO|670|-9
    Las Vegas|LAS|660|-9|vegas
    Seattle|SEA|610|-9
    Toronto|YYZ|525|-6
    Montreal|YUL|480|-6
    Vancouver|YVR|600|-9
    Havana|HAV|680|-6|cuba
    Cancun|CUN|690|-6
    Mexico City|MEX|720|-7|mexico
    Rio de Janeiro|GIG|780|-4|rio
    Sao Paulo|GRU|790|-4
    Buenos Aires|EZE|860|-4
    Lima|LIM|810|-6
    Hawaii|HNL|1080|-11|honolulu
    """
}
