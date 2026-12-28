// Arkene fra + og menuen. Lister, kontakter, titler og glasknapper er iOS' egne, så de ligner uden efterligning.
import LocalAuthentication
import SwiftUI

/// Ark med titel og rund luk-knap
struct SheetFrame<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    var title: String
    @ViewBuilder var content: Content

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Luk", systemImage: "xmark") { dismiss() } } }
        }
    }
}

struct Chevron: View {
    var body: some View { Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(.tertiary) }
}

/// Ægte Face ID foran Autoudfyld, som i den ægte app
enum FaceGate {
    @MainActor static func run(_ on: Bool, _ then: @escaping @MainActor () -> Void) {
        let c = LAContext()
        c.localizedFallbackTitle = ""
        guard on, Bundle.main.object(forInfoDictionaryKey: "NSFaceIDUsageDescription") != nil,
              c.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { then(); return }
        c.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Se dine kort til Autoudfyld") { ok, _ in
            if ok { DispatchQueue.main.async { MainActor.assumeIsolated { then() } } }
        }
    }
}

// MARK: Føj til Wallet

struct AddSheet: View {
    var body: some View {
        SheetFrame(title: "") {
            List {
                Section {
                    HStack(spacing: 15) {
                        icon("wallet.bifold.fill", .white, [.black, .black])
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Kort fundet til dig").fontWeight(.semibold)
                            Text("Fra andre enheder").font(.system(size: 13)).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("Ingen").foregroundStyle(.secondary)
                    }
                } header: {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Føj til Wallet").font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                        Text("Opbevar alle de kort og nøgler,\ndu bruger hver dag, på et sted.").font(.system(size: 20)).foregroundStyle(.secondary)
                    }
                    .textCase(nil).padding(.bottom, 24)
                }
                Section {
                    link("Debet- eller kreditkort", "creditcard.fill", .white, [Color(hex: "#5CC4F5"), Color(hex: "#1E93DC")])
                    link("Rejsekort", "tram.fill", .white, [Color(hex: "#6BE36B"), Color(hex: "#2BC23F")])
                }
                Section { link("Tilføj Apple-konto", "applelogo", Color(hex: "#5B7CF0"), [.white, .white]) }
            }
        }
    }

    private func icon(_ n: String, _ c: Color, _ bg: [Color]) -> some View {
        Image(systemName: n).font(.system(size: 16, weight: .medium)).foregroundStyle(c)
            .frame(width: 30, height: 30)
            .background(LinearGradient(colors: bg, startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }

    private func link(_ t: String, _ n: String, _ c: Color, _ bg: [Color]) -> some View {
        NavigationLink {
            // ingen felter: appen må aldrig bede om kortoplysninger
            ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity)
        } label: {
            HStack(spacing: 17) { icon(n, c, bg); Text(t).fontWeight(.semibold) }.frame(height: 40)
        }
    }
}

// MARK: Ordrer

struct OrdersSheet: View {
    @Environment(AppModel.self) private var app
    @State private var query = ""

    var body: some View {
        let day = app.today.adding(-5)
        let month = Day.months[day.m - 1]
        SheetFrame(title: "Bestillinger") {
            List {
                Section {
                    NavigationLink { orders(day).navigationTitle("\(month) \(String(day.y))").navigationBarTitleDisplayMode(.inline) } label: {
                        HStack(spacing: 12) {
                            tile { Image(systemName: "cube.fill").font(.system(size: 19)).foregroundStyle(.black) }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(month).fontWeight(.semibold)
                                Text("1 bestilling").font(.system(size: 15)).foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: { Text(String(day.y)).font(.system(size: 22, weight: .semibold)).foregroundStyle(.secondary) }
            }
            .searchable(text: $query, prompt: "Søg")
        }
    }

    private func tile<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        v().frame(width: 44, height: 44).background(.white, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    private func orders(_ day: Day) -> some View {
        List {
            NavigationLink { orderDetail(day) } label: {
                HStack(spacing: 12) {
                    tile { Text(app.s.orderShop.uppercased()).font(.system(size: 9, weight: .black)).foregroundStyle(.black)
                        .multilineTextAlignment(.center).minimumScaleFactor(0.5).padding(2) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.s.orderShop).fontWeight(.semibold)
                        Text(app.s.orderText).font(.system(size: 15)).foregroundStyle(.secondary)
                        Text("Leveret for 5 dage siden").font(.system(size: 15)).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func orderDetail(_ day: Day) -> some View {
        List {
            Section { LabeledContent("Status", value: "Leveret"); LabeledContent("Dato", value: day.text) }
            Section { Text(app.s.orderText) }
        }
        .navigationTitle(app.s.orderShop).navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: Forhåndsgodkendte betalinger

struct PreauthSheet: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        SheetFrame(title: "Forhåndsgodkendte betalinger") {
            List {
                HStack {
                    Text("\(app.s.cardName) (•••• \(app.s.last4))").fontWeight(.semibold).lineLimit(1)
                    Spacer()
                    CardFace(width: 40)
                }
                NavigationLink {
                    List {
                        LabeledContent("Forhandler", value: app.s.preauth)
                        LabeledContent("Kort", value: "•••• \(app.s.last4)")
                        Section { Text("Betalinger trækkes, når du rejser.").foregroundStyle(.secondary) }
                    }
                    .navigationTitle(app.s.preauth).navigationBarTitleDisplayMode(.inline)
                } label: {
                    HStack(spacing: 9) {
                        Text(app.s.preauth.prefix(1).uppercased()).font(.system(size: 19, weight: .medium))
                            .frame(width: 28, height: 28).background(Color(white: 0.35), in: RoundedRectangle(cornerRadius: 6))
                        Text(app.s.preauth)
                    }
                }
            }
            .contentMargins(.top, 10, for: .scrollContent)
        }
    }
}

// MARK: Autoudfyld

struct AutofillSheet: View {
    @Environment(AppModel.self) private var app
    @AppStorage("autofill.compat") private var compat = true

    var body: some View {
        SheetFrame(title: "Autoudfyld") {
            List {
                Section {
                    card("\(app.s.passenger) – \(app.s.cardName)", app.s.last4, pay: true)
                    card(app.s.cardName, String(app.s.last4.reversed()), pay: false)
                    NavigationLink { ProgressView().controlSize(.large) } label: { Text("Tilføj kort").foregroundStyle(.blue) }
                        .navigationLinkIndicatorVisibility(.hidden)
                }
                Section { Toggle("Kompatibilitet med Apple Pay", isOn: $compat) } footer: {
                    Text("Kontrollerer hos betalingsnetværk for at afgøre, om dine kort til Autoudfyld kan bruges til kontaktløse betalinger med Apple Pay.")
                }
            }
        }
    }

    private func card(_ name: String, _ nr: String, pay: Bool) -> some View {
        NavigationLink {
            List {
                LabeledContent("Kortnavn", value: name)
                LabeledContent("Kortnummer", value: "•••• \(nr)")
                LabeledContent("Udløbsdato", value: "••/••")
            }
            .navigationTitle("Kort").navigationBarTitleDisplayMode(.inline)
        } label: {
            HStack(spacing: 22) {
                CardFace(width: 30).frame(width: 30, height: 30).background(.white, in: RoundedRectangle(cornerRadius: 4)).padding(.leading, 10)
                VStack(alignment: .leading, spacing: 4) {
                    Text(name).lineLimit(1)
                    Text("•••• \(nr)").font(.system(size: 13)).foregroundStyle(.secondary)
                }
                if pay {
                    Spacer(minLength: 0)
                    HStack(spacing: 0) { Image(systemName: "applelogo").font(.system(size: 9)); Text("Pay").font(.system(size: 11, weight: .medium)) }
                        .foregroundStyle(.black).padding(.horizontal, 3).frame(height: 17).background(.white, in: RoundedRectangle(cornerRadius: 2))
                }
            }
            .frame(height: 52)
        }
    }
}

// MARK: Notifikationer

struct NotificationsSheet: View {
    @Environment(AppModel.self) private var app
    @AppStorage("notif.orders") private var orders = true
    @AppStorage("notif.pre") private var pre = true
    @AppStorage("notif.news") private var news = true
    @AppStorage("notif.offers") private var offers = true
    @AppStorage("notif.card") private var card = true

    var body: some View {
        SheetFrame(title: "Notifikationer") {
            List {
                Section {
                    NavigationLink("Transaktioner") {
                        List { Toggle(app.s.cardName, isOn: $card) }.navigationTitle("Transaktioner").navigationBarTitleDisplayMode(.inline)
                    }
                }
                Section { Toggle("Ordrer", isOn: $orders) }
                Section { Toggle("Forhåndsgodkendte betalinger", isOn: $pre) } footer: {
                    Text("Modtag notifikationer, der er relateret til kommende betalinger.")
                }
                Section { Toggle("Nye funktioner og opdateringer", isOn: $news) }
                Section { Toggle("Tilbud og reklamekampagner", isOn: $offers) }
            }
        }
    }
}
