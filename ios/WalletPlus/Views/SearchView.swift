// "Søg i Wallet". Hemmeligt: en by, en dato eller et sæde i feltet bliver til billetten, når søgningen lukkes.
import SwiftUI

extension Shop {
    /// "For 1 time siden" som Wallet skriver det
    var ago: String {
        switch hours {
        case ..<1: return "Lige nu"
        case 1: return "For 1 time siden"
        case 2..<24: return "For \(hours) timer siden"
        case 24..<48: return "I går"
        default:
            let d = Calendar.current.date(byAdding: .hour, value: -hours, to: Date()) ?? Date()
            return Day(d).text
        }
    }
}

let rowGray = Color(white: 0.11)      // #1C1C1E

/// Listen med betalinger (grå boks med afrundede hjørner)
struct TransactionCard: View {
    @Environment(AppModel.self) private var app
    var shops: [Shop]
    @State private var detail: Shop?

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(shops.enumerated()), id: \.element.id) { i, x in
                Button { detail = x } label: { row(x) }.buttonStyle(.plain)
                if i < shops.count - 1 { Divider().padding(.horizontal, 16) }
            }
        }
        .background(rowGray, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .padding(.horizontal, 16)
        .sheet(item: $detail) { TransactionSheet(shop: $0) }
    }

    private func row(_ x: Shop) -> some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 2.5) {
                Text(x.name).font(.system(size: 17, weight: .semibold))
                if !x.place.isEmpty { Text(x.place).font(.system(size: 15)).foregroundStyle(.secondary) }
                Text("\(x.ago) – \(app.s.cardName)").font(.system(size: 15)).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .frame(maxWidth: 240, alignment: .leading)
            Spacer(minLength: 8)
            Text(x.amount).font(.system(size: 15))
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(.tertiary)
                .padding(.leading, 11).padding(.top, 1.5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16.5)
        .contentShape(Rectangle())
    }
}

struct TransactionSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let shop: Shop

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 6) {
                        Text(shop.amount).font(.system(size: 40, weight: .bold))
                        Text(shop.name).font(.system(size: 17, weight: .semibold))
                        Text(shop.ago).font(.system(size: 15)).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }
                Section {
                    LabeledContent("Status", value: "Godkendt")
                    LabeledContent(app.s.cardName, value: "•••• \(app.s.last4)")
                    if !shop.place.isEmpty { LabeledContent("Sted", value: shop.place) }
                }
                Section { LabeledContent("I alt", value: shop.amount).fontWeight(.semibold) }
            }
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Luk", systemImage: "xmark") { dismiss() } } }
        }
    }
}

struct SearchView: View {
    @Environment(AppModel.self) private var app
    @State private var text = ""
    @State private var list: String?
    @FocusState private var focus: Bool

    var body: some View {
        ScrollView {
            if text.isEmpty { suggestions } else { results }
        }
        .scrollDismissesKeyboard(.immediately)
        .safeAreaInset(edge: .bottom, spacing: 0) { field }
        .background(Color.black.ignoresSafeArea())
        .onAppear { focus = true }
    }

    private var field: some View {
        GlassEffectContainer(spacing: 0) {
            HStack(spacing: 12) {
                HStack(spacing: 9) {
                    Image(systemName: "magnifyingglass").font(.system(size: 19, weight: .medium))
                    TextField("Søg i Wallet", text: $text)
                        .focused($focus).font(.system(size: 17)).submitLabel(.search).autocorrectionDisabled()
                    if text.isEmpty {
                        Image(systemName: "mic").font(.system(size: 19))
                    } else {
                        Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 19)
                .frame(height: 48)
                .glassEffect(.regular.interactive(), in: .capsule)
                Button { focus = false; app.closeSearch(text) } label: {
                    Image(systemName: "xmark").font(.system(size: 21, weight: .medium)).frame(width: 48, height: 48).contentShape(Circle())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .accessibilityLabel("Luk søgning")
            }
        }
        .padding(.horizontal, focus ? 12 : 28)
        .padding(.bottom, focus ? 12 : -4)
        .animation(.easeOut(duration: 0.25), value: focus)
    }

    private func header(_ t: String) -> some View { Text(t).font(.system(size: 20, weight: .bold)) }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 0) {
            header("Forslag").padding(.leading, 32).padding(.top, 11).padding(.bottom, 14)
            ForEach(["Betalingskort", "Transaktioner", "Ordrer"], id: \.self) { t in
                Button { if t == "Ordrer" { app.open(.orders) } else { text = t } } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").font(.system(size: 18, weight: .medium)).frame(width: 20)
                        Text(t).font(.system(size: 17))
                        Spacer()
                    }
                    .padding(.leading, 22).frame(height: 43.5).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider().padding(.leading, 20).padding(.trailing, 12)
            }
            HStack {
                header("Seneste")
                Spacer()
                Button("Se alle") { text = "Transaktioner" }.font(.system(size: 17)).tint(.blue)
            }
            .padding(.leading, 32).padding(.trailing, 34).padding(.top, 31).padding(.bottom, 20)
            TransactionCard(shops: Array(app.s.shops.prefix(3)))
            header("Kategorier").padding(.leading, 32).padding(.top, 29).padding(.bottom, 20)
            HStack(alignment: .top, spacing: 12) {
                tile("Shopping", "bag.fill", "#EDB120") { text = "Shopping" }
                tile("Transport", "car.fill", "#3D8EF5") { text = "Transport" }
            }
            .padding(.leading, 18)
            header("Butikker").padding(.leading, 32).padding(.top, 40).padding(.bottom, 20)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(app.s.shops) { x in
                        tile(x.name, x.transport ? "tram.fill" : "building.2.fill", x.transport ? "#3D8EF5" : "#A5BCE0") { text = x.name }
                    }
                }
                .padding(.horizontal, 18)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.bottom, 14)
    }

    private func tile(_ t: String, _ icon: String, _ color: String, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            VStack(spacing: 9) {
                Image(systemName: icon).font(.system(size: 31)).foregroundStyle(.white)
                    .frame(width: 73, height: 73)
                    .background(Color(hex: color), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                Text(t).font(.system(size: 13)).lineLimit(2).multilineTextAlignment(.center)
            }
            .frame(width: 73)
        }
        .buttonStyle(.plain)
    }

    private var hits: [Shop] {
        let q = City.fold(text.trimmingCharacters(in: .whitespaces))
        switch q {
        case "transaktioner", "betalingskort": return app.s.shops
        case "shopping": return app.s.shops.filter { !$0.transport }
        case "transport": return app.s.shops.filter(\.transport)
        default: return app.s.shops.filter { City.fold($0.name + " " + $0.place).contains(q) }
        }
    }

    @ViewBuilder private var results: some View {
        let h = hits
        if h.isEmpty {
            ContentUnavailableView.search(text: text).padding(.top, 90)
        } else {
            VStack(alignment: .leading, spacing: 20) {
                header("Transaktioner").padding(.leading, 32).padding(.top, 11)
                TransactionCard(shops: h)
            }
        }
    }
}
