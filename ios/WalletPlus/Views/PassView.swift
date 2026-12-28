// Et kort som Wallet tegner det. Alle mål er pt på et kort på 361 × 501, målt på skærmoptagelsen (393 pt bred).
import CoreImage
import SwiftUI

enum P {
    static let w: CGFloat = 361, h: CGFloat = 501
    static let radius: CGFloat = 10
    static let side: CGFloat = 15
    static let notchY: CGFloat = 126, notchR: CGFloat = 5
}

extension Color {
    init(hex: String) {
        let v = Int(hex.trimmingCharacters(in: CharacterSet(charactersIn: "# ")), radix: 16) ?? 0
        self.init(.sRGB, red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255)
    }
    var hex: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        func c(_ v: CGFloat) -> Int { Int((min(1, max(0, v)) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", c(r), c(g), c(b))
    }
}

struct PassShape: Shape {
    var kind: Pass.Kind
    func path(in r: CGRect) -> Path {
        let base = Path(roundedRect: r, cornerRadius: P.radius, style: .continuous)
        var cut = Path()
        if kind == .event {
            cut.addEllipse(in: CGRect(x: r.midX - 22, y: r.minY - 37, width: 44, height: 44))
        } else {
            for x in [r.minX, r.maxX] {
                cut.addEllipse(in: CGRect(x: x - P.notchR, y: r.minY + P.notchY - P.notchR, width: P.notchR * 2, height: P.notchR * 2))
            }
        }
        return base.subtracting(cut)
    }
}

/// Kortet i sin rigtige størrelse (361 × 501)
struct PassFace: View {
    let pass: Pass
    var expired: Bool

    var body: some View {
        let fg = Color(hex: pass.fg), lab = Color(hex: pass.label)
        ZStack(alignment: .topLeading) {
            PassShape(kind: pass.kind).fill(Color(hex: pass.bg))
            logo.frame(height: 28).offset(x: 13, y: 17)
            line(pass.header.label, 11, .semibold, lab, 16.6, .trailing)
            line(pass.header.value, 17.5, .regular, fg, 31.5, .trailing)

            if pass.kind == .event {
                line(pass.left.label, 11, .semibold, lab, 74, .leading)
                line(pass.left.value, 30, .light, fg, 98, .leading)
            } else {
                line(pass.left.label, 11, .semibold, lab, 74, .leading, max: 150)
                line(pass.right.label, 11, .semibold, lab, 74, .trailing, max: 150)
                line(pass.left.value, 40, .light, fg, 103.6, .leading)
                line(pass.right.value, 40, .light, fg, 103.6, .trailing)
                symbol.foregroundStyle(pass.kind == .bus ? lab : fg)
                    .frame(width: 60, height: 42).position(x: P.w / 2, y: 107.5)
            }
            row(pass.aux, 143, 158.8, lab, fg)
            row(pass.secondary, 198, 213.8, lab, fg)
            code
        }
        .frame(width: P.w, height: P.h, alignment: .topLeading)
        .clipShape(PassShape(kind: pass.kind))
    }

    private var logo: some View {
        HStack(spacing: 6) {
            switch pass.kind {
            case .ferry: Image(systemName: "water.waves").font(.system(size: 21, weight: .bold))
            case .plane: Image(systemName: "airplane.circle.fill").font(.system(size: 24, weight: .bold))
            case .event: Image(systemName: "wand.and.sparkles").font(.system(size: 19, weight: .bold))
            case .bus: EmptyView()
            }
            Text(pass.logo)
                .font(pass.kind == .bus ? .system(size: 27, weight: .black).width(.expanded)
                      : .system(size: 20, weight: .heavy).width(.condensed))
                .lineLimit(1).minimumScaleFactor(0.5)
                .frame(maxWidth: 190, alignment: .leading)
        }
        .foregroundStyle(pass.kind == .bus ? Color(hex: "#6FC400") : Color(hex: pass.fg))
    }

    private var symbol: some View {
        let name = switch pass.kind {
        case .ferry: "ferry.fill"
        case .bus: "bus.fill"
        default: "airplane"
        }
        return Image(systemName: name).font(.system(size: 36))
    }

    /// Én linje tekst med midten i `y`
    private func line(_ t: String, _ size: CGFloat, _ w: Font.Weight, _ c: Color, _ y: CGFloat, _ a: Alignment, max: CGFloat = 331) -> some View {
        Text(t).font(.system(size: size, weight: w)).foregroundStyle(c).lineLimit(1).truncationMode(.tail)
            .frame(width: max, height: 50, alignment: a)
            .offset(x: a == .trailing ? P.w - P.side - max : P.side, y: y - 25)
    }

    /// Felter fordelt over bredden: det første til venstre, det sidste til højre
    private func row(_ f: [Field], _ ly: CGFloat, _ vy: CGFloat, _ lab: Color, _ fg: Color) -> some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(f.enumerated()), id: \.offset) { i, x in
                if i > 0 { Spacer(minLength: 6) }
                VStack(alignment: .leading, spacing: 0) {
                    Text(x.label).font(.system(size: 11, weight: .semibold)).foregroundStyle(lab).frame(height: 13)
                    Text(x.value).font(.system(size: 17)).foregroundStyle(fg).frame(height: 19)
                }
                .lineLimit(1)
            }
            if f.count == 1 { Spacer(minLength: 0) }
        }
        .frame(width: P.w - 2 * P.side)
        .offset(x: P.side, y: ly - 6.5)
    }

    private var code: some View {
        let white = pass.bg.uppercased() == "#FFFFFF"
        let size: CGFloat = white ? 135 : 126
        return VStack(spacing: 0) {
            if let img = QR.image(pass.qr, faded: expired) {
                Image(uiImage: img).interpolation(.none).resizable().frame(width: size, height: size)
            }
            if expired {
                Text("kortet er udløbet").font(.system(size: 14.5)).foregroundStyle(Color(white: 0.5)).frame(height: 24)
            }
        }
        .padding(.horizontal, white ? 0 : 12)
        .padding(.top, white ? 0 : 11)
        .padding(.bottom, expired ? 3 : (white ? 0 : 11))
        .background(.white, in: RoundedRectangle(cornerRadius: white ? 0 : 5, style: .continuous))
        .frame(width: P.w, height: P.h - 14, alignment: .bottom)
    }
}

/// Kortet skaleret til en bredde, evt. kun toppen
struct PassView: View {
    let pass: Pass
    var width: CGFloat
    var crop: CGFloat? = nil        // højden i kortets egne mål
    var expired = false

    var body: some View {
        let k = width / P.w
        PassFace(pass: pass, expired: expired)
            .scaleEffect(k, anchor: .topLeading)
            .frame(width: width, height: (crop ?? P.h) * k, alignment: .topLeading)
            .clipped()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(pass.title), \(pass.right.label), \(pass.day.text)")
    }
}

enum QR {
    private static let cache = NSCache<NSString, UIImage>()
    private static let ctx = CIContext()

    static func image(_ s: String, faded: Bool) -> UIImage? {
        let key = "\(faded)|\(s)" as NSString
        if let i = cache.object(forKey: key) { return i }
        guard let f = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        f.setValue(Data(s.utf8), forKey: "inputMessage")
        f.setValue("M", forKey: "inputCorrectionLevel")
        guard let o = f.outputImage, let c = CIFilter(name: "CIFalseColor") else { return nil }
        // uden den hvide kant, som kortet selv har
        let r = o.extent.insetBy(dx: 1, dy: 1)
        c.setValue(o, forKey: "inputImage")
        c.setValue(faded ? CIColor(red: 0.875, green: 0.875, blue: 0.875) : CIColor.black, forKey: "inputColor0")
        c.setValue(CIColor.white, forKey: "inputColor1")
        guard let out = c.outputImage, let cg = ctx.createCGImage(out, from: r) else { return nil }
        let img = UIImage(cgImage: cg)
        cache.setObject(img, forKey: key)
        return img
    }
}
