// Dine billetter og skabelonerne. Tryk = brug den, "…" = ret, dublér eller slet.
import SwiftUI

struct TicketGallery: View {
    @Environment(AppModel.self) private var app
    @State private var editing: PassDesign?
    @State private var deleting: PassDesign?

    private let cols = [GridItem(.adaptive(minimum: 140), spacing: 16)]

    var body: some View {
        let mine = app.s.designs.isEmpty ? [app.s.design] : app.s.designs
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Mine billetter").font(.headline)
                LazyVGrid(columns: cols, spacing: 20) {
                    ForEach(mine) { d in card(d, on: d.id == app.s.design.id, own: true) }
                }
                Text("Begynd med en skabelon").font(.headline).padding(.top, 14)
                LazyVGrid(columns: cols, spacing: 20) {
                    ForEach(PassDesign.templates) { d in card(d, on: false, own: false) }
                }
            }
            .padding(20)
        }
        .navigationTitle("Billetter").navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $editing) { TicketEditor(design: $0) }
        .confirmationDialog("Slet \"\(deleting?.name ?? "")\"?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button("Slet", role: .destructive) { if let d = deleting { app.deleteDesign(d.id) }; deleting = nil }
        }
    }

    private func copy(_ d: PassDesign, _ name: String) -> PassDesign {
        var n = d
        n.id = UUID().uuidString
        n.name = name
        return n
    }

    private func card(_ d: PassDesign, on: Bool, own: Bool) -> some View {
        VStack(spacing: 6) {
            if let p = Tickets.trick(app.sample, app.s, design: d, today: app.today) {
                Button {
                    if !own { editing = copy(d, d.name) } else if on { editing = d } else { app.useDesign(d.id) }
                } label: {
                    PassView(pass: p, width: 140)
                        .overlay { if on { RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(.orange, lineWidth: 3).padding(-5) } }
                }
                .buttonStyle(.plain)
                // "…" og ikke langt tryk: menuen skal altid høre til det kort, man ser
                .overlay(alignment: .topTrailing) {
                    if own {
                        Menu {
                            Button("Ret", systemImage: "paintbrush") { editing = d }
                            Button("Dublér", systemImage: "plus.square.on.square") { editing = copy(d, d.name + " 2") }
                            if app.s.designs.contains(where: { $0.id == d.id }) {
                                Button("Slet", systemImage: "trash", role: .destructive) { deleting = d }
                            }
                        } label: {
                            Image(systemName: "ellipsis").font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 28, height: 28).background(Circle().fill(.black.opacity(0.6)))
                                .frame(width: 44, height: 44).contentShape(Rectangle())
                        }
                        .offset(x: 8, y: -8)
                        .accessibilityLabel("Mere om \(d.name)")
                    }
                }
            }
            Text(d.name).font(.subheadline).lineLimit(1)
            if on { Text("I brug").font(.caption).foregroundStyle(.orange) }
        }
    }
}
