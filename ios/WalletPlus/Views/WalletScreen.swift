// Forsiden: titlen, knapperne (iOS' egne glasknapper og menu), betalingskortet og billetten under det.
import SwiftUI

/// Første symbol, der findes på telefonens iOS
func sym(_ names: String...) -> String { names.first { UIImage(systemName: $0) != nil } ?? "circle" }

enum Sym {
    static let preauth = sym("danishkronesign.arrow.trianglehead.counterclockwise.rotate.90", "norwegiankronesign.arrow.trianglehead.counterclockwise.rotate.90",
                             "dollarsign.arrow.trianglehead.counterclockwise.rotate.90", "clock.arrow.circlepath")
    static let discover = sym("rectangle.badge.sparkles", "sparkles.rectangle.stack", "sparkles")
    static let autofill = sym("rectangle.and.pencil.and.ellipsis", "character.cursor.ibeam")
}

struct WalletScreen: View {
    @Environment(AppModel.self) private var app
    @State private var spinning = false

    var body: some View {
        NavigationStack {
            GeometryReader { g in
                let w = g.size.width
                ScrollView {
                    ZStack(alignment: .top) {
                        CardFace(width: w - 40)
                            .onTapGesture { open(.card) }
                            .offset(y: app.opened == .pass ? g.size.height + 200 : 0)
                        if let p = app.frontPass {
                            let up = app.opened == .pass
                            PassView(pass: p, width: up ? w - 32 : w - 40)
                                .onTapGesture { open(.pass) }
                                .offset(y: up ? 20 : (app.opened == .card ? g.size.height + 200 : (w - 40) * CardFace.ratio + 12))
                                .transition(.identity)
                        }
                        if app.opened == .card { transactions.padding(.top, (w - 40) * CardFace.ratio + 28).transition(.opacity) }
                    }
                    .frame(width: w)
                    .padding(.top, 12)
                    .padding(.bottom, app.opened == .none && app.frontPass != nil ? 40 : 20)
                }
                .scrollIndicators(app.opened == .card ? .automatic : .hidden)
                // hemmeligt: usynlige taster på den sorte flade under kortet
                .simultaneousGesture(SpatialTapGesture().onEnded { t in
                    guard app.padOn else { return }
                    let top = Self.padTop(w)
                    if let k = SecretPad.key(t.location.x / w, (t.location.y - top) / (g.size.height - top)) { app.pressPad(k) }
                })
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(app.opened == .none ? "Wallet" : "")
            .toolbarTitleDisplayMode(app.opened == .none ? .inlineLarge : .inline)
            .toolbar { bar }
        }
        // hemmeligt: hold 0,6 sek. på "Wallet"
        .overlay(alignment: .topLeading) {
            if app.opened == .none {
                Color.white.opacity(0.001).frame(width: 170, height: 50)
                    .onLongPressGesture(minimumDuration: 0.6) { app.sheet = .quick }
                    .accessibilityHidden(true)
            }
        }
    }

    /// Den sorte flade begynder lige under kortet
    static func padTop(_ w: CGFloat) -> CGFloat { 12 + (w - 40) * CardFace.ratio + 10 }

    private func open(_ o: Opened) {
        guard app.opened == .none else { return }
        withAnimation(.spring(duration: 0.45, bounce: 0.12)) { app.opened = o }
    }

    private func close() { withAnimation(.spring(duration: 0.45, bounce: 0.1)) { app.opened = .none } }

    @ToolbarContentBuilder private var bar: some ToolbarContent {
        switch app.opened {
        case .none:
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    spinning = true
                    Task { try? await Task.sleep(for: .milliseconds(450)); app.open(.add); spinning = false }
                } label: {
                    if spinning { ProgressView() } else { Label("Tilføj", systemImage: "plus") }
                }
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Søg", systemImage: "magnifyingglass") { app.openSearch() }
                Menu("Mere", systemImage: "ellipsis") { menu }
            }
        case .card:
            ToolbarItem(placement: .topBarLeading) { Button("Luk", systemImage: "xmark") { close() } }
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Mere", systemImage: "ellipsis") {
                    Button("Notifikationer", systemImage: "bell") { app.open(.notifications) }
                    Button("Forhåndsgodkendte betalinger", systemImage: Sym.preauth) { app.open(.preauth) }
                }
            }
        case .pass:
            ToolbarItem(placement: .topBarLeading) { Button("Luk", systemImage: "xmark") { close() } }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if let p = app.frontPass {
                    ShareLink(item: p.title)
                    Button("Info", systemImage: "info") { app.infoPass = p }
                }
            }
        }
    }

    @ViewBuilder private var menu: some View {
        Section {
            Button("Ordrer", systemImage: "shippingbox") { app.open(.orders) }
            Button("Forhåndsgodkendte betalinger", systemImage: Sym.preauth) { app.open(.preauth) }
        }
        Section {
            Button { FaceGate.run(app.s.faceID) { app.open(.autofill) } } label: {
                Text("Autoudfyld"); Text("2 kort"); Image(systemName: Sym.autofill)
            }
            Button { app.open(.expired) } label: {
                Text("Udløbet"); Text("\(app.expired.count) kort"); Image(systemName: "clock.badge.exclamationmark")
            }
        }
        Section { Button("Notifikationer", systemImage: "bell") { app.open(.notifications) } }
        Section { Button("Opdag", systemImage: Sym.discover) { app.open(.discover) } }
    }

    private var transactions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Seneste transaktioner").font(.system(size: 20, weight: .bold)).padding(.leading, 33)
            TransactionCard(shops: app.s.shops)
        }
    }
}
