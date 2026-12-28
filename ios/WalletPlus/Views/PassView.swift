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

/// Hvor felterne står på kortet, så editoren kan lægge rammer om dem
struct SlotKey: PreferenceKey {
    static let defaultValue: [PassDesign.Slot: [Anchor<CGRect>]] = [:]
    static func reduce(value: inout [PassDesign.Slot: [Anchor<CGRect>]], nextValue: () -> [PassDesign.Slot: [Anchor<CGRect>]]) {
        value.merge(nextValue()) { $0 + $1 }
    }
}

extension View {
    func slot(_ s: PassDesign.Slot) -> some View { anchorPreference(key: SlotKey.self, value: .bounds) { [s: [$0]] } }
}

/// Kortet i sin rigtige størrelse (361 × 501)
struct PassFace: View {
    let pass: Pass
    var expired: Bool
    var editing = false         // tomme pladser kan også rammes

    var body: some View {
        let fg = Color(hex: pass.fg), lab = Color(hex: pass.label)
        ZStack(alignment: .topLeading) {
            PassShape(kind: pass.kind).fill(Color(hex: pass.bg))
            logo.frame(height: 28).slot(.logo).offset(x: 13, y: 17)
            HStack(alignment: .top, spacing: 16) {
                if let h = pass.header2 { headerField(h, lab, fg).slot(.header(0)) }
                headerField(pass.header, lab, fg).slot(.header(pass.header2 == nil ? 0 : 1))
            }
            .frame(width: 331, alignment: .trailing)
            .offset(x: P.side, y: 10.1)

            if pass.kind == .event {
                let wide: CGFloat = pass.thumb.isEmpty && !editing ? 331 : 240
                line(pass.left.label, 11, .semibold, lab, 74, .leading, max: wide, .left)
                line(pass.left.value, 30, .light, fg, 98, .leading, max: wide, .left)
                thumb.offset(x: P.w - P.side - 76, y: 60)
            } else {
                line(pass.left.label, 11, .semibold, lab, 74, .leading, max: 150, .left)
                line(pass.right.label, 11, .semibold, lab, 74, .trailing, max: 150, .right)
                line(pass.left.value, 40, .light, fg, 103.6, .leading, max: 150, .left)
                line(pass.right.value, 40, .light, fg, 103.6, .trailing, max: 150, .right)
                symbol.foregroundStyle(pass.kind == .bus || pass.symbol != nil ? lab : fg)
                    .frame(width: 60, height: 42).slot(.symbol).position(x: P.w / 2, y: 107.5)
            }
            row(pass.aux, 143, .aux, lab, fg)
            row(pass.secondary, 198, .secondary, lab, fg)
            code
        }
        .frame(width: P.w, height: P.h, alignment: .topLeading)
        .clipShape(PassShape(kind: pass.kind))
    }

    private func headerField(_ f: Field, _ lab: Color, _ fg: Color) -> some View {
        VStack(alignment: .trailing, spacing: -1.6) {
            Text(f.label).font(.system(size: 11, weight: .semibold)).foregroundStyle(lab).frame(height: 13)
            Text(f.value).font(.system(size: 17.5)).foregroundStyle(fg).frame(height: 20)
        }
        .lineLimit(1)
    }

    @ViewBuilder private var logo: some View {
        if let img = PassImages.load(pass.logoImage) {
            Image(uiImage: img).resizable().scaledToFit().frame(maxWidth: 170, alignment: .leading)
        } else {
            HStack(spacing: 6) {
                if let icon = pass.logoIcon {
                    if !icon.isEmpty { Image(systemName: icon).font(.system(size: 22, weight: .bold)) }
                } else {
                    switch pass.kind {
                    case .ferry: Image(systemName: "water.waves").font(.system(size: 21, weight: .bold))
                    case .plane: Image(systemName: "airplane.circle.fill").font(.system(size: 24, weight: .bold))
                    case .event: Image(systemName: "wand.and.sparkles").font(.system(size: 19, weight: .bold))
                    case .bus: EmptyView()
                    }
                }
                Text(pass.logo)
                    .font(pass.kind == .bus ? .system(size: 27, weight: .black).width(.expanded)
                          : .system(size: 20, weight: .heavy).width(.condensed))
                    .lineLimit(1).minimumScaleFactor(0.5)
            }
            .frame(maxWidth: pass.header2 == nil ? 215 : 170, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(pass.kind == .bus ? Color(hex: "#6FC400") : Color(hex: pass.fg))
        }
    }

    @ViewBuilder private var symbol: some View {
        let own = switch pass.kind {
        case .ferry: "ferry.fill"
        case .bus: "bus.fill"
        default: "airplane"
        }
        let name = pass.symbol ?? own
        if name.isEmpty { Color.clear } else { Image(systemName: name).font(.system(size: 36)) }
    }

    @ViewBuilder private var thumb: some View {
        if let img = PassImages.load(pass.thumb) {
            Image(uiImage: img).resizable().scaledToFill().frame(width: 76, height: 76)
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous)).slot(.thumb)
        } else if editing {
            Color.clear.frame(width: 76, height: 76).slot(.thumb)
        }
    }

    /// Én linje tekst med midten i `y`
    private func line(_ t: String, _ size: CGFloat, _ w: Font.Weight, _ c: Color, _ y: CGFloat, _ a: Alignment, max: CGFloat = 331, _ s: PassDesign.Slot) -> some View {
        Text(t).font(.system(size: size, weight: w)).foregroundStyle(c).lineLimit(1).truncationMode(.tail).slot(s)
            .frame(width: max, height: 50, alignment: a)
            .offset(x: a == .trailing ? P.w - P.side - max : P.side, y: y - 25)
    }

    /// Felter fordelt over bredden: det første til venstre, det sidste til højre
    private func row(_ f: [Field], _ ly: CGFloat, _ r: PassDesign.Row, _ lab: Color, _ fg: Color) -> some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(f.enumerated()), id: \.offset) { i, x in
                if i > 0 { Spacer(minLength: 6) }
                VStack(alignment: .leading, spacing: 0) {
                    Text(x.label).font(.system(size: 11, weight: .semibold)).foregroundStyle(lab).frame(height: 13)
                    Text(x.value).font(.system(size: 17)).foregroundStyle(fg).frame(height: 19)
                }
                .lineLimit(1)
                .slot(r.slot(i))
            }
            if f.count == 1 { Spacer(minLength: 0) }
        }
        .frame(width: P.w - 2 * P.side)
        .offset(x: P.side, y: ly - 6.5)
    }

    private var code: some View {
        let white = pass.bg.uppercased() == "#FFFFFF" && pass.kind == .bus
        let wide = pass.code == .pdf417 || pass.code == .line
        let size: CGFloat = white ? 135 : 126
        return Group {
            if pass.code == .none {
                Color.clear.frame(width: editing ? size : 0, height: editing ? size : 0)
            } else {
                VStack(spacing: 0) {
                    if let img = CodeImage.make(pass.qr, pass.code, faded: expired) {
                        Image(uiImage: img).interpolation(.none).resizable().frame(width: wide ? 218 : size, height: wide ? 66 : size)
                    }
                    if expired {
                        Text("kortet er udløbet").font(.system(size: 14.5)).foregroundStyle(Color(white: 0.5)).frame(height: 24)
                    } else if !pass.caption.isEmpty {
                        Text(pass.caption).font(.system(size: 13)).foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.6)
                            .frame(maxWidth: wide ? 218 : size).frame(height: 22)
                    }
                }
                .padding(.horizontal, white ? 0 : 12)
                .padding(.top, white ? 0 : 11)
                .padding(.bottom, expired || !pass.caption.isEmpty ? 3 : (white ? 0 : 11))
                .background(.white, in: RoundedRectangle(cornerRadius: white ? 0 : 5, style: .continuous))
            }
        }
        .slot(.code)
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
            .accessibilityLabel("\(pass.title), \(pass.city), \(pass.day.text)")
    }
}

/// Koden nederst. Indholdet er altid almindelig tekst, aldrig et rigtigt billetformat.
enum CodeImage {
    private static let cache = NSCache<NSString, UIImage>()
    private static let ctx = CIContext()

    static func make(_ s: String, _ style: PassDesign.CodeStyle, faded: Bool) -> UIImage? {
        let key = "\(faded)|\(style.rawValue)|\(s)" as NSString
        if let i = cache.object(forKey: key) { return i }
        let names: [PassDesign.CodeStyle: String] = [.qr: "CIQRCodeGenerator", .pdf417: "CIPDF417BarcodeGenerator", .aztec: "CIAztecCodeGenerator", .line: "CICode128BarcodeGenerator"]
        guard let name = names[style], let f = CIFilter(name: name) else { return nil }
        if style == .line {
            // stregkoden kan kun almindelige bogstaver og er ulæselig, hvis den er lang
            let t = City.fold(s).uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(18)
            f.setValue(Data((t.isEmpty ? "0" : t).utf8), forKey: "inputMessage")
            f.setValue(0, forKey: "inputQuietSpace")
        } else {
            f.setValue(Data((s.isEmpty ? " " : s).utf8), forKey: "inputMessage")
            if style == .qr { f.setValue("M", forKey: "inputCorrectionLevel") }
            if style == .pdf417 { f.setValue(3.3, forKey: "inputPreferredAspectRatio") }
        }
        guard let o = f.outputImage, let c = CIFilter(name: "CIFalseColor") else { return nil }
        // QR: uden den hvide kant, som kortet selv har
        let r = style == .qr ? o.extent.insetBy(dx: 1, dy: 1) : o.extent
        c.setValue(o, forKey: "inputImage")
        c.setValue(faded ? CIColor(red: 0.875, green: 0.875, blue: 0.875) : CIColor.black, forKey: "inputColor0")
        c.setValue(CIColor.white, forKey: "inputColor1")
        guard let out = c.outputImage, let cg = ctx.createCGImage(out, from: r) else { return nil }
        let img = UIImage(cgImage: cg)
        cache.setObject(img, forKey: key)
        return img
    }
}

/// Egne billeder på billetten (logo og motiv). Ligger kun på telefonen.
enum PassImages {
    private static let cache = NSCache<NSString, UIImage>()
    static var dir: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Billetter")
    }

    static func load(_ name: String) -> UIImage? {
        guard !name.isEmpty else { return nil }
        if let i = cache.object(forKey: name as NSString) { return i }
        guard let i = UIImage(contentsOfFile: dir.appendingPathComponent(name).path) else { return nil }
        cache.setObject(i, forKey: name as NSString)
        return i
    }

    /// Gem i højst 700 px. nil, hvis det ikke er et billede.
    static func save(_ data: Data) -> String? {
        guard let raw = UIImage(data: data), raw.size.width > 0, raw.size.height > 0 else { return nil }
        let k = min(1, 700 / max(raw.size.width, raw.size.height))
        let size = CGSize(width: max(1, raw.size.width * k), height: max(1, raw.size.height * k))
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        f.opaque = false
        let png = UIGraphicsImageRenderer(size: size, format: f).pngData { _ in raw.draw(in: CGRect(origin: .zero, size: size)) }
        let name = UUID().uuidString + ".png"
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        guard (try? png.write(to: dir.appendingPathComponent(name))) != nil else { return nil }
        return name
    }

    /// Fjern billeder, ingen billet bruger mere
    static func clean(keep: Set<String>) {
        for n in (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [] where !keep.contains(n) {
            try? FileManager.default.removeItem(at: dir.appendingPathComponent(n))
        }
    }
}
