// Øv de usynlige taster: samme flade og samme mål som forsiden, men tallene kan ses.
import SwiftUI

struct PadPractice: View {
    @Environment(AppModel.self) private var app
    @State private var pad = SecretPad()
    @State private var show = true
    @State private var text = "Tryk 1 4 0 7 for 14. juli"
    @State private var hit: Int?

    private var mode: String { app.s.padInput == "off" ? "date" : app.s.padInput }

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, top = WalletScreen.padTop(w)
            ZStack(alignment: .top) {
                Color.black
                CardFace(width: w - 40).padding(.top, 12)
                grid.frame(height: g.size.height - top).offset(y: top)
                Text(text).font(.headline).padding(.horizontal, 16).padding(.vertical, 9)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.top, top - 60)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { t in
                if let k = SecretPad.key(t.location.x / w, (t.location.y - top) / (g.size.height - top)) { press(k) }
            })
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle("Øv tasterne").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Vis tallene", systemImage: show ? "eye" : "eye.slash") { show.toggle() } } }
    }

    private var grid: some View {
        VStack(spacing: 0) {
            ForEach([[1, 2, 3], [4, 5, 6], [7, 8, 9], [10, 0, 11]], id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(r, id: \.self) { k in
                        ZStack {
                            Rectangle().fill(.white.opacity(hit == k ? 0.22 : 0)).border(.white.opacity(show ? 0.14 : 0), width: 0.5)
                            if show {
                                if k == 10 { Image(systemName: "delete.left").font(.title2) }
                                else if k != 11 { Text("\(k)").font(.system(size: 34, weight: .light)) }
                            }
                        }
                        .foregroundStyle(.white.opacity(0.55))
                    }
                }
            }
        }
        .accessibilityHidden(!show)
    }

    private func press(_ k: Int) {
        let r = pad.press(k, mode: mode, cities: app.s.cities, at: Date().timeIntervalSince1970)
        app.padFeel(r)
        withAnimation(.easeOut(duration: 0.08)) { hit = k }
        Task { try? await Task.sleep(for: .milliseconds(140)); withAnimation { hit = nil } }
        switch r {
        case .digit: text = pad.digits.map(String.init).joined(separator: " ")
        case .wrong: text = "Findes ikke. Begynd forfra"
        case .cleared: text = "Slettet"
        case .idle: break
        case .done(let d):
            if let p = Tickets.trick(d, app.s, today: app.today) { text = d.date == nil ? p.city : (d.city == nil ? p.day.text : "\(p.city) · \(p.day.text)") }
        }
    }
}
