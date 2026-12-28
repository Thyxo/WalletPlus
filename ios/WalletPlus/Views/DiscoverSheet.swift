// "Opdag": seks bokse med egne tegninger (Apples tegninger må ikke ligge i det offentlige repo).
import SwiftUI

struct DiscoverSheet: View {
    private struct Item: Identifiable { var id: String, text: String, art: Art }
    private enum Art { case bags, tap, boarding, ticket, keys, account }

    private let items = [
        Item(id: "Apple Pay", text: "Betal alle de steder, der tager imod kontaktløse betalinger.", art: .bags),
        Item(id: "Transport", text: "Rejs med offentlig transport ved hjælp af Apple Pay.", art: .tap),
        Item(id: "Boardingpas", text: "Brug boardingpas i Wallet, når du skal ud at flyve.", art: .boarding),
        Item(id: "Billetter", text: "Tag til koncerter, sportsbegivenheder og i biografen med dine billetter i Wallet.", art: .ticket),
        Item(id: "Nøgler", text: "Få adgang til blandt andet dit hjem, dit hotelværelse og din bil med nøgler i Wallet.", art: .keys),
        Item(id: "Apple-kontosaldo", text: "Læs om, hvordan du tilføjer og bruger din Apple-kontosaldo i Wallet.", art: .account),
    ]

    var body: some View {
        SheetFrame(title: "Opdag") {
            ScrollView {
                VStack(spacing: 20) {
                    ForEach(items) { x in
                        NavigationLink {
                            ScrollView {
                                VStack(alignment: .leading, spacing: 16) {
                                    art(x.art).frame(width: 116, height: 116).scaleEffect(2).frame(maxWidth: .infinity, minHeight: 240)
                                    Text(x.id).font(.system(size: 28, weight: .bold))
                                    Text(x.text).foregroundStyle(.secondary)
                                }
                                .padding(24)
                            }
                        } label: { box(x) }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16).padding(.top, 48).padding(.bottom, 24)
            }
        }
    }

    private func box(_ x: Item) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(x.id).font(.system(size: 17, weight: .semibold))
                Text(x.text).font(.system(size: 15)).lineSpacing(4).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            art(x.art).frame(width: 116, height: 116)
        }
        .padding(.leading, 15).padding(.trailing, 15)
        .frame(height: 140)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func art(_ a: Art) -> some View {
        let bg = switch a {
        case .bags, .ticket: "#F8B056"
        case .tap: "#85C4F5"
        case .boarding, .account: "#DAD766"
        case .keys: "#F24943"
        }
        return ZStack {
            Color(hex: bg)
            switch a {
            case .bags:
                bag("#7A6A5A", 34).offset(x: -26, y: 34)
                bag("#3B6CAB", 58).offset(x: 6, y: 30)
                arm("#FAD9BE").offset(x: -18, y: -24)
                phone(14, 44, "#111111").rotationEffect(.degrees(58)).offset(x: 34, y: -38)
            case .tap:
                Rectangle().fill(Color(hex: "#ECEEF4")).frame(width: 46, height: 64).offset(x: 20, y: -26)
                Image(systemName: "wave.3.right").font(.system(size: 20)).foregroundStyle(.gray).offset(x: 24, y: -20)
                hand("#8A5238").offset(x: 2, y: 34)
                phone(38, 74, "#FFFFFF").overlay(Image(systemName: "checkmark.circle").font(.system(size: 21)).foregroundStyle(.blue))
                    .rotationEffect(.degrees(4)).offset(x: -10, y: -2)
            case .boarding:
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: "#F0544F")).frame(width: 34, height: 60)
                    .overlay(Circle().fill(Color(hex: "#C73C38")).frame(width: 18)).rotationEffect(.degrees(-20)).offset(x: -40, y: 22)
                hand("#6B3A2A").offset(x: 18, y: 36)
                phone(36, 76, "#FFFFFF").overlay(alignment: .top) {
                    RoundedRectangle(cornerRadius: 2).fill(Color(hex: "#4C8CC0")).frame(width: 27, height: 40).padding(.top, 10)
                        .overlay(Image(systemName: "airplane.circle.fill").font(.system(size: 14)).foregroundStyle(.white).offset(y: 14))
                }
                .offset(x: 8, y: -4)
            case .ticket:
                arm("#C98A70").offset(x: -30, y: -12)
                phone(11, 54, "#1B1B1F").rotationEffect(.degrees(-74)).offset(x: 12, y: -8)
                Rectangle().fill(Color(hex: "#3B6CAB")).frame(width: 48, height: 8).offset(x: 20, y: 20)
                RoundedRectangle(cornerRadius: 10).fill(Color(hex: "#F1F1F6")).frame(width: 110, height: 60).offset(x: 24, y: 52)
            case .keys:
                Image(systemName: "key.fill").font(.system(size: 34)).foregroundStyle(Color(hex: "#5E4A44")).rotationEffect(.degrees(30)).offset(x: -30, y: 10)
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: "#6B5A50")).frame(width: 14, height: 34).rotationEffect(.degrees(-28)).offset(x: -20, y: -24)
                phone(38, 82, "#FFFFFF").overlay(RoundedRectangle(cornerRadius: 3).fill(Color(hex: "#C4BFB9")).padding(5).padding(.top, 5))
                    .overlay(Image(systemName: "key.fill").font(.system(size: 22)).foregroundStyle(Color(hex: "#8E8782"))).offset(x: 14)
            case .account:
                RoundedRectangle(cornerRadius: 3).fill(.white).frame(width: 44, height: 66)
                    .overlay(Image(systemName: "gift.fill").font(.system(size: 21)).foregroundStyle(LinearGradient(colors: [.orange, .pink, .blue], startPoint: .top, endPoint: .bottom)))
                    .rotationEffect(.degrees(-6)).offset(x: -24, y: -14)
                phone(48, 86, "#FFFFFF").overlay(RoundedRectangle(cornerRadius: 4).fill(Color(hex: "#DDE2EA")).frame(width: 36, height: 30).offset(y: -12)
                    .overlay(Image(systemName: "creditcard.fill").font(.system(size: 15)).foregroundStyle(Color(hex: "#3B6CAB")).offset(y: -12)))
                    .rotationEffect(.degrees(10)).offset(x: 24, y: 28)
            }
        }
        .frame(width: 116, height: 116)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func phone(_ w: CGFloat, _ h: CGFloat, _ fill: String) -> some View {
        RoundedRectangle(cornerRadius: min(w, h) * 0.2, style: .continuous).fill(Color(hex: fill))
            .overlay(RoundedRectangle(cornerRadius: min(w, h) * 0.2, style: .continuous).stroke(.black, lineWidth: 2.5)).frame(width: w, height: h)
    }

    private func bag(_ c: String, _ w: CGFloat) -> some View {
        Rectangle().fill(Color(hex: c)).frame(width: w, height: w * 0.9)
            .overlay(alignment: .top) { Capsule().stroke(Color(hex: c), lineWidth: 3).frame(width: w * 0.45, height: w * 0.8).offset(y: -w * 0.42) }
    }

    private func arm(_ c: String) -> some View { Capsule().fill(Color(hex: c)).frame(width: 90, height: 22).rotationEffect(.degrees(-8)) }

    private func hand(_ c: String) -> some View {
        ZStack {
            Capsule().fill(Color(hex: c)).frame(width: 26, height: 80).offset(y: 20)
            ForEach(0..<4, id: \.self) { i in Capsule().fill(Color(hex: c)).frame(width: 54, height: 9).offset(x: -4, y: CGFloat(i) * 11 - 34) }
        }
    }
}
