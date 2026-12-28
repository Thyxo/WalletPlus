// WalletPlus – falsk Wallet. Billetten til tilskuerens drømmeby ligger der allerede.
import SwiftUI

@main
struct WalletApp: App {
    @State private var app = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .preferredColorScheme(.dark)
                .task { app.start() }
                .onChange(of: phase) { _, p in
                    if p == .active { app.resumeRelay() }
                    else if p == .background { app.commit(); app.pauseRelay() }
                }
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var app = app
        let home = app.home
        ZStack {
            ZStack {
                WalletScreen()
                if app.searching { SearchView().transition(.opacity).zIndex(5) }
            }
            .animation(.easeOut(duration: 0.22), value: app.searching)
            .modifier(LaunchEffect(p: home.launchP, active: home.launching, icon: home.iconRect, image: home.icon))
            .zIndex(home.launching ? 30 : 0)

            if home.performing, let geo = home.geo {
                FakeHomeScreen(geo: geo, pages: home.pages, bottoms: home.bottoms,
                               onLaunch: { r, v in app.homeLaunch(r, v) }, onSecret: { app.homeSecret() })
                    .ignoresSafeArea()
                    .scaleEffect(home.launching ? 1 + 0.12 * home.launchP : 1)
                    .opacity(home.launching ? 1 - 0.6 * Double(home.launchP) : 1)
                    .allowsHitTesting(!home.launching)
                    .zIndex(20)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .sheet(item: $app.sheet) { x in
            switch x {
            case .add: AddSheet()
            case .orders: OrdersSheet()
            case .preauth: PreauthSheet()
            case .autofill: AutofillSheet()
            case .expired: ExpiredSheet()
            case .notifications: NotificationsSheet()
            case .discover: DiscoverSheet()
            case .quick: QuickSheet()
            }
        }
        .sheet(item: $app.infoPass) { p in PassInfoSheet(pass: p) }
    }
}
