// Hemmeligt: hold 0,6 sek. på "Wallet". Skriv by, dato og sæde i ét felt, eller gå til opsætningen.
import PhotosUI
import SwiftUI

struct QuickSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focus: Bool
    @State private var editing: PassDesign?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("fx Rom 14/7 12A", text: $text)
                        .focused($focus).font(.system(size: 22)).autocorrectionDisabled().submitLabel(.done).onSubmit(done)
                        .accessibilityIdentifier("billet")
                    if let p = Tickets.trick(merged, app.s, today: app.today) {
                        LabeledContent(p.city, value: "\(p.day.text) · sæde \(p.seat)")
                        LabeledContent("Ligger", value: p.day < app.today ? "Under Udløbet" : "På forsiden")
                    } else {
                        Text("Ingen billet").foregroundStyle(.secondary)
                    }
                } footer: { Text("By, dato og sæde i vilkårlig rækkefølge. Det, du ikke skriver, udfyldes selv.") }
                Section {
                    Button("Klar", systemImage: "checkmark", action: done)
                    if app.home.ready {
                        Button("Vis hjemmeskærm", systemImage: "house") { dismiss(); app.perform() }
                    }
                    Button("Nulstil", systemImage: "arrow.counterclockwise", role: .destructive) { text = ""; app.reset() }
                }
                Section {
                    Button("Ret billetten", systemImage: "paintbrush") { focus = false; editing = app.s.design }
                    NavigationLink { TicketGallery() } label: { Label("Billetter", systemImage: "rectangle.stack") }
                }
                Section { NavigationLink { SetupView() } label: { Label("Opsætning", systemImage: "gearshape") } }
            }
            .navigationTitle("Billet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Klar", systemImage: "checkmark", action: done) } }
        }
        .fullScreenCover(item: $editing) { TicketEditor(design: $0) }
        .onAppear { focus = true }
        .onDisappear { app.connectIfNeeded() }
    }

    private var merged: Draft {
        var d = app.draft
        d.merge(app.parse(text, loose: true))
        return d
    }

    private func done() {
        app.choose(app.parse(text, loose: true), from: "Billet-arket")
        app.commit()
        dismiss()
    }
}

// MARK: Opsætning

struct SetupView: View {
    @Environment(AppModel.self) private var app
    @State private var pick: PhotosPickerItem?
    @State private var cardNote = ""

    var body: some View {
        @Bindable var app = app
        Form {
            Section {
                Picker("Dato uden år", selection: $app.s.past) {
                    Text("Kommende").tag(false)
                    Text("Overstået").tag(true)
                }
                DraftField("By, hvis kun datoen er valgt", $app.s.defaultCity)
                Stepper("Dage til rejsen: \(app.s.defaultDays)", value: $app.s.defaultDays, in: 1...330)
                Stepper("Købt \(app.s.boughtDays) dage før", value: $app.s.boughtDays, in: 1...300)
            } header: { Text("Tricket") } footer: {
                Text("Kommende: billetten ligger på forsiden under kortet. Overstået: den ligger under Udløbet på sin dato, mellem de andre. Med årstal passer det selv.")
            }

            Section {
                Picker("Tasterne vælger", selection: $app.s.padInput) {
                    Text("Dato (4 tryk)").tag("date")
                    Text("By fra listen (2 tryk)").tag("city")
                    Text("By og dato (6 tryk)").tag("both")
                    Text("Fra").tag("off")
                }
                Picker("Billetten kommer", selection: $app.s.padShow) {
                    Text("Med det samme").tag("now")
                    Text("Når skærmen har vendt nedad").tag("down")
                }
                NavigationLink("Øv tasterne") { PadPractice() }
            } header: { Text("Usynlige taster") } footer: {
                Text("Den sorte flade under kortet er en talblok. 14. juli = 1 4 0 7. Nederst til venstre sletter.")
            }

            Section {
                NavigationLink { HomeSetupView() } label: {
                    LabeledContent("Falsk hjemmeskærm", value: app.home.ready ? "Sat op" : "Ikke sat op")
                }
                Picker("Swipes vælger", selection: $app.s.homeInput) {
                    Text("Dato").tag("date")
                    Text("By fra listen").tag("city")
                    Text("Intet").tag("off")
                }
                NavigationLink("Bylisten (\(app.s.cities.count))") { CityList() }
                Toggle("Start i hjemmeskærmen", isOn: $app.s.homeOnStart).disabled(!app.home.ready)
                Toggle("Søgefeltet tæller", isOn: $app.s.searchInput)
                Toggle("Lille vibration ved valg", isOn: $app.s.haptics)
            } header: { Text("Input") } footer: {
                Text("Søgefeltet: skriv fx \"rom 14/7\" i Søg i Wallet, og luk med krydset.")
            }

            Section {
                DraftField("Rum", $app.s.room)
                LabeledContent("Status", value: ["online": "Forbundet", "connecting": "Forbinder …", "offline": "Offline"][app.relayStatus] ?? "Fra")
                Toggle("Google-søgning og tastatur", isOn: $app.s.listenGoogle)
                Toggle("Tal fra låseskærmen = dato", isOn: $app.s.listenLock)
                if !app.lastInput.isEmpty { LabeledContent("Sidste valg fra", value: app.lastInput) }
            } header: { Text("Relæ") } footer: { Text("Tilskueren søger på en by i Fake Google eller med SecretKeys, og billetten er til den by.") }

            Section("Billetten") {
                NavigationLink { TicketGallery() } label: { LabeledContent("Udseende", value: app.s.design.name) }
                DraftField("Navn", $app.s.passenger)
                DraftField("Rejser fra", $app.s.homeCity)
                DraftField("Bogstaver i rutenummer", $app.s.airlineCode)
            }

            Section {
                HStack { Spacer(); CardFace(width: 180); Spacer() }
                PhotosPicker(selection: $pick, matching: .screenshots) { Label("Hent mit kort fra et screenshot", systemImage: "photo") }
                if app.cardImage != nil { Button("Brug det opdigtede kort", role: .destructive) { app.removeCard() } }
                if !cardNote.isEmpty { Text(cardNote).foregroundStyle(.orange) }
                DraftField("Bank", $app.s.bank)
                DraftField("Kortets navn", $app.s.cardName)
                DraftField("Sidste 4 cifre", $app.s.last4)
            } header: { Text("Betalingskortet") } footer: {
                Text("Tag et screenshot af forsiden i den ægte Wallet. Kortet klippes selv ud og bliver på telefonen.")
            }

            Section {
                DraftField("Fly", $app.s.airline)
                ColorPicker("Farve på fly", selection: Binding(get: { Color(hex: app.s.color) }, set: { app.s.color = $0.hex }), supportsOpacity: false)
                DraftField("Bus", $app.s.busName)
                DraftField("Færge", $app.s.ferryName)
                DraftField("Begivenhed", $app.s.eventName)
                DraftField("Webshop", $app.s.orderShop)
                DraftField("Bestilling", $app.s.orderText)
                DraftField("Forhåndsgodkendt", $app.s.preauth)
                NavigationLink("Betalinger (\(app.s.shops.count))") { ShopList() }
                Toggle("Face ID ved Autoudfyld", isOn: $app.s.faceID)
            } header: { Text("Lokkeindhold") } footer: { Text("Navnene ses under Udløbet, Ordrer og søgning.") }
        }
        .navigationTitle("Opsætning")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: pick) { _, item in
            guard let item else { return }
            pick = nil
            Task {
                let data = try? await item.loadTransferable(type: Data.self)
                var ok = false
                if let data { ok = await app.importCard(data) }
                cardNote = ok ? "" : "Fandt ikke kortet. Tag screenshottet af Wallets forside, uden at et ark er åbent."
            }
        }
    }
}

/// Tekstfelt med egen kladde: gemmes, når man er færdig, så hvert tegn ikke tegner alt om
struct DraftField: View {
    var title: String
    @Binding var value: String
    @State private var text: String
    @FocusState private var focus: Bool

    init(_ title: String, _ value: Binding<String>) {
        self.title = title
        _value = value
        _text = State(initialValue: value.wrappedValue)
    }

    var body: some View {
        LabeledContent(title) {
            TextField(title, text: $text).multilineTextAlignment(.trailing).focused($focus).autocorrectionDisabled()
                .onSubmit(keep)
        }
        .onChange(of: focus) { _, on in if !on { keep() } }
        .onDisappear(perform: keep)
    }

    private func keep() { if text != value { value = text } }
}

private struct CityList: View {
    @Environment(AppModel.self) private var app
    @State private var text = ""

    var body: some View {
        Form {
            Section { TextEditor(text: $text).frame(minHeight: 320).autocorrectionDisabled() } footer: {
                Text("Én by pr. linje, højst 99. Den øverste er nr. 1.")
            }
        }
        .navigationTitle("Bylisten").navigationBarTitleDisplayMode(.inline)
        .onAppear { text = app.s.cityList }
        .onDisappear { app.s.cityList = text }
    }
}

private struct ShopList: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var app = app
        Form {
            ForEach($app.s.shops) { $x in
                Section {
                    DraftField("Navn", $x.name)
                    DraftField("Beløb", $x.amount)
                    DraftField("Sted", $x.place)
                    Stepper("For \(x.hours) timer siden", value: $x.hours, in: 0...720)
                    Toggle("Transport", isOn: $x.transport)
                }
            }
        }
        .navigationTitle("Betalinger").navigationBarTitleDisplayMode(.inline)
    }
}
