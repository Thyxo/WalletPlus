// Betalingskortet på forsiden: dit eget (klippet ud af et screenshot) eller et opdigtet.
import SwiftUI

struct CardFace: View {
    @Environment(AppModel.self) private var app
    var width: CGFloat
    static let ratio: CGFloat = 221.0 / 353.0

    var body: some View {
        let k = width / 353
        Group {
            if let img = app.cardImage {
                Image(uiImage: img).resizable()
            } else {
                drawn.frame(width: 353, height: 221).scaleEffect(k, anchor: .topLeading)
            }
        }
        .frame(width: width, height: width * Self.ratio, alignment: .topLeading)
        .clipShape(RoundedRectangle(cornerRadius: 11 * k, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(app.s.cardName) \(app.s.last4)")
        .accessibilityAddTraits(.isButton)
    }

    private var drawn: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(hex: "#DCE6F2"), Color(hex: "#CFDBEA")], startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(Color(hex: "#8FA9B8").opacity(0.75)).frame(width: 190).offset(x: 211, y: 66)
            Circle().fill(Color.white.opacity(0.5)).frame(width: 90).offset(x: 152, y: 146)
            Circle().fill(Color(hex: "#2F6FB5")).frame(width: 27).offset(x: 294, y: 160)
            Text(app.s.bank).font(.system(size: 27, weight: .semibold)).offset(x: 22, y: 18)
            Image(systemName: "wave.3.right").font(.system(size: 22, weight: .semibold)).offset(x: 101, y: 78)
            Text("debit").font(.system(size: 12.5, weight: .semibold)).frame(width: 60, alignment: .trailing).offset(x: 281, y: 97)
            Text("•••• \(app.s.last4)").font(.system(size: 17)).opacity(0.8).offset(x: 20, y: 189)
        }
        .foregroundStyle(Color(hex: "#111418"))
        .clipped()
    }
}
