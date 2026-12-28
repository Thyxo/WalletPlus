// Appens tilstand: hvad tilskueren har valgt (draft), hvad der vises (shown), arket der er åbent, og relæet.
//
// Grundregel: intet må skifte, mens det ses. Et nyt valg venter i `draft`, til forsiden er dækket (et ark, søgning,
// den falske hjemmeskærm) eller appen er i baggrunden. Først da kaldes `commit()`.
import CoreMotion
import SwiftUI
import UIKit

enum Sheet: String, Identifiable {
    case add, orders, preauth, autofill, expired, notifications, discover, quick
    var id: String { rawValue }
}

/// Det der er åbnet på forsiden
enum Opened: Equatable { case none, card, pass }

@MainActor @Observable
final class AppModel {
    var s: Settings { didSet { if s != oldValue { save() } } }
    private(set) var draft: Draft
    /// Billetten som den vises nu (forsiden eller Udløbet)
    private(set) var shown: Pass?
    private(set) var decoys: [Pass] = []
    /// Kort tilskueren har fjernet (kommer igen ved nulstilling og ny start)
    var removed: Set<String> = []

    var sheet: Sheet?
    var searching = false
    var opened: Opened = .none
    var infoPass: Pass?
    var cardImage: UIImage?
    var relayStatus = "off"
    var lastInput = ""

    let home = FakeHome()
    @ObservationIgnored private var pad = SecretPad()
    @ObservationIgnored private let motion = CMMotionManager()
    @ObservationIgnored private var relay: RelayClient?
    @ObservationIgnored private var seen: [String: Double]
    @ObservationIgnored private var armedAt: Double
    @ObservationIgnored private var started = false
    @ObservationIgnored private let store: UserDefaults

    init() {
        let store = UserDefaults.standard
        self.store = store
        s = store.data(forKey: Settings.key).map(Settings.decode) ?? Settings()
        draft = store.data(forKey: "walletplus.draft").flatMap { try? JSONDecoder().decode(Draft.self, from: $0) } ?? Draft()
        seen = store.dictionary(forKey: "walletplus.seen") as? [String: Double] ?? [:]
        armedAt = store.double(forKey: "walletplus.armedAt")
        if armedAt == 0 { armedAt = Self.now; store.set(armedAt, forKey: "walletplus.armedAt") }
        cardImage = UIImage(contentsOfFile: Self.cardFile.path)
        rebuild()
        commit()
    }

    static var now: Double { Date().timeIntervalSince1970 * 1000 }
    var today: Day { Day(Date()) }

    private func save() {
        if let d = try? JSONEncoder().encode(s) { store.set(d, forKey: Settings.key) }
        rebuild()
    }

    /// De almindelige udløbne kort. Datoerne ligger fast i 60 dage, så en gammel billet ikke flytter sig fra dag til dag.
    private func rebuild() {
        let n = Int(Date().timeIntervalSince1970 / 86400)
        var anchor = store.integer(forKey: "walletplus.anchor")
        if anchor == 0 || n - anchor > 60 { anchor = n; store.set(n, forKey: "walletplus.anchor") }
        decoys = Tickets.decoys(s, anchor: today.adding(anchor - n))
    }

    func start() {
        guard !started else { return }
        started = true
        if s.homeOnStart, home.ready { perform() }
        connectRelay()
    }

    // MARK: Billetten

    /// Kommende billet på forsiden
    var frontPass: Pass? { shown.flatMap { $0.day >= today && !removed.contains($0.id) ? $0 : nil } }
    var expired: [Pass] { Tickets.expired(decoys, trick: shown, today: today).filter { !removed.contains($0.id) } }
    /// Sådan bliver billetten med det, der er valgt nu
    var preview: Pass? { Tickets.trick(draft, s, today: today) }

    func parse(_ t: String, loose: Bool) -> Draft { TicketInput.parse(t, today: today, loose: loose) }

    /// Nyt valg fra en af kilderne. Lægges oven i det, der allerede er valgt.
    func choose(_ d: Draft, from source: String, feel: Bool = true) {
        guard !d.isEmpty else { return }
        draft.merge(d)
        keepDraft()
        lastInput = source
        if feel, s.haptics { UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.6) }
        if covered { commit() }
        report()
    }

    private func keepDraft() {
        if let d = try? JSONEncoder().encode(draft) { store.set(d, forKey: "walletplus.draft") }
    }

    /// Forsiden kan ikke ses
    private var covered: Bool {
        (home.performing && !home.launching) || sheet == .quick || UIApplication.shared.applicationState == .background
    }

    /// Vis det valgte. Må kun kaldes, når det ikke ses.
    func commit() {
        let p = preview
        if p != shown { shown = p }
    }

    func reset() {
        draft = Draft()
        keepDraft()
        armedAt = Self.now
        store.set(armedAt, forKey: "walletplus.armedAt")
        pad = SecretPad()
        motion.stopDeviceMotionUpdates()
        removed = []
        opened = .none
        lastInput = ""
        commit()
        report()
    }

    /// Åbn et ark fra forsiden. En udløbet billet skal ligge i listen, før den ses; en kommende lægges på forsiden bag arket.
    func open(_ x: Sheet) {
        if let p = preview, p.day < today, shown.map({ $0.day < today }) ?? true { commit() }
        sheet = x
        commitBehind()
    }

    private func commitBehind() {
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            if sheet != nil || searching { commit() }
        }
    }

    func openSearch() {
        searching = true
        commitBehind()
    }

    /// Søgefeltet lukkes: stod der en by, en dato eller et sæde, er det tilskuerens valg
    func closeSearch(_ text: String) {
        if s.searchInput {
            let d = parse(text, loose: false)
            if !d.isEmpty { choose(d, from: "Søgefeltet", feel: false); commit() }
        }
        searching = false
    }

    // MARK: Usynlige taster på forsiden

    /// Tasterne findes kun, når der ikke ligger en billet på den sorte flade
    var padOn: Bool { SecretPad.length(s.padInput) > 0 && opened == .none && frontPass == nil && sheet == nil && !searching && !home.performing }

    func pressPad(_ key: Int) {
        let r = pad.press(key, mode: s.padInput, cities: s.cities, at: Date().timeIntervalSince1970)
        padFeel(r)
        guard case .done(let d) = r else { return }
        choose(d, from: "Tasterne på forsiden", feel: false)
        if s.padShow == "down" { waitForFaceDown() } else { commit() }
    }

    /// Ciffer = let prik, færdig = tydelig, forkert = to hårde
    func padFeel(_ r: SecretPad.Result) {
        guard s.haptics else { return }
        switch r {
        case .digit: UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.5)
        case .done: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .wrong: UINotificationFeedbackGenerator().notificationOccurred(.error)
        case .cleared: UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.7)
        case .idle: break
        }
    }

    /// Billetten lægges på plads, når skærmen vender mod bordet
    private func waitForFaceDown() {
        guard motion.isDeviceMotionAvailable else { commit(); return }
        guard !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 0.1
        motion.startDeviceMotionUpdates(to: .main) { [weak self] m, _ in
            guard let z = m?.gravity.z, z > 0.75 else { return }
            MainActor.assumeIsolated {
                self?.motion.stopDeviceMotionUpdates()
                self?.commit()
            }
        }
    }

    // MARK: Billetternes udseende

    func keepDesign(_ d: PassDesign) {
        s.keep(d)
        commit()
    }

    func useDesign(_ id: String) {
        s.designID = id
        commit()
    }

    func deleteDesign(_ id: String) {
        s.designs.removeAll { $0.id == id }
        if s.designID == id { s.designID = s.designs.first?.id ?? "" }
        PassImages.clean(keep: Set(s.designs.flatMap { [$0.logoImage, $0.thumb] }))
        commit()
    }

    // MARK: Falsk hjemmeskærm

    func perform() {
        guard home.ready else { return }
        sheet = nil
        searching = false
        opened = .none
        home.perform()
    }

    func homeLaunch(_ rect: CGRect, _ values: [Int]) {
        var d = Draft()
        if s.homeInput == "off" {
            // swipes bladrer bare
        } else if s.homeInput == "city" {
            if let n = HomeSwipes.number(values), n <= s.cities.count { d.city = City.named(s.cities[n - 1]).name }
        } else {
            d.date = HomeSwipes.date(values)
        }
        choose(d, from: "Hjemmeskærmen", feel: false)
        commit()
        home.launch(from: rect)
    }

    func homeSecret() {
        home.exit()
        sheet = .quick
    }

    // MARK: Kortets billede

    nonisolated static var cardFile: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("kort.png")
    }

    /// Klip kortet ud af et screenshot af den ægte Wallet. Bliver kun på telefonen.
    func importCard(_ data: Data) async -> Bool {
        let png: Data? = await Task.detached(priority: .userInitiated) {
            guard let raw = UIImage(data: data) else { return nil }
            let img = FakeHome.normalized(raw)
            guard let cg = img.cgImage, let px = FakeHome.pixels(cg), let r = CardCrop.find(px) else { return nil }
            return FakeHome.crop(img, CGRect(x: r.x, y: r.y, width: r.w, height: r.h))
        }.value
        guard let png, let img = UIImage(data: png) else { return false }
        let dir = Self.cardFile.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? png.write(to: Self.cardFile)
        cardImage = img
        return true
    }

    func removeCard() {
        try? FileManager.default.removeItem(at: Self.cardFile)
        cardImage = nil
    }

    // MARK: Relæ

    func connectRelay() {
        relay?.stop()
        relay = nil
        guard RelayClient.clean(s.room).count >= 3 else { relayStatus = "off"; return }
        let r = RelayClient(room: s.room, onState: { [weak self] st in self?.relayState(st) },
                            onStatus: { [weak self] st in self?.relayStatus = st })
        relay = r
        r.start()
    }

    /// Efter opsætningen: nyt rum?
    func connectIfNeeded() { if relay?.room != RelayClient.clean(s.room) { connectRelay() } }

    func pauseRelay() { relay?.stop() }
    func resumeRelay() { if let r = relay { r.start() } else { connectRelay() } }

    /// Felter: `wallet` {q | city, date, seat, at}, `google` {q, at}, `lock` {digits, done, at}
    private func relayState(_ st: [String: Any]) {
        func fresh(_ key: String) -> [String: Any]? {
            guard let f = st[key] as? [String: Any], let at = (f["at"] as? NSNumber)?.doubleValue,
                  at > armedAt, at > seen[key] ?? 0 else { return nil }
            seen[key] = at
            store.set(seen, forKey: "walletplus.seen")
            return f
        }
        if s.listenGoogle, let g = fresh("google"), let q = g["q"] as? String { choose(parse(q, loose: true), from: "Relæet") }
        if s.listenLock, let l = st["lock"] as? [String: Any], l["done"] as? Bool == true, l["own"] as? Bool != true,
           let f = fresh("lock"), let q = f["digits"] as? String {
            choose(Draft(date: parse(q, loose: false).date), from: "Låseskærmen")
        }
        if let w = fresh("wallet") {
            if w["reset"] as? Bool == true { if covered { reset() }; return }
            let q = (w["q"] as? String) ?? ["city", "date", "seat"].compactMap { w[$0] as? String }.joined(separator: " ")
            choose(parse(q, loose: true), from: "Relæet")
        }
    }

    /// Fortæl de andre apps, hvad billetten viser
    private func report() {
        guard let r = relay else { return }
        let p = preview
        let now = Int(Self.now)
        Task {
            await r.publish(["walletStatus": ["city": p?.city.uppercased() ?? "", "date": p?.day.text ?? "", "at": now] as [String: Any]])
        }
    }
}
