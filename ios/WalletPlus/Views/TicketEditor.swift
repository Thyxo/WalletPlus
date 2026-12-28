// Billet-editoren, bygget som låseskærm-editoren i SecretKeys: billetten er live, og alt rettes dér, hvor det står.
//   Tryk på et felt = tekst · logo, symbol, billede og kode = deres eget panel · baggrunden = farver · + = nyt felt
import PhotosUI
import SwiftUI

extension AppModel {
    /// Data at vise i editoren, når tilskueren ikke har valgt noget
    var sample: Draft { draft.isEmpty ? Draft(city: "Rom", date: DayMonth(d: 14, m: 7)) : draft }
}

struct TicketEditor: View {
    typealias Slot = PassDesign.Slot
    enum Panel: Hashable { case slot(Slot), colors, about }

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var d: PassDesign
    @State private var undo: [PassDesign] = []
    @State private var redo: [PassDesign] = []
    @State private var lastKey = ""
    @State private var lastTime = Date.distantPast
    @State private var panel: Panel?
    @State private var leave = false
    private let before: PassDesign

    init(design: PassDesign) {
        before = design
        _d = State(initialValue: design)
    }

    var body: some View {
        VStack(spacing: 0) {
            top
            GeometryReader { g in canvas(g.size) }
            if let panel { panelView(panel).transition(.move(edge: .bottom).combined(with: .opacity)) } else { tools }
        }
        .background(Color(white: 0.09).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .tint(.orange)
        .interactiveDismissDisabled()
        .confirmationDialog("Kassér ændringerne?", isPresented: $leave, titleVisibility: .visible) {
            Button("Kassér", role: .destructive) { dismiss() }
        }
    }

    // MARK: Ændringer

    /// Alle ændringer går herigennem. Samme `key` inden for 1,2 sek. er ét skridt i fortryd (fx et ord, der skrives).
    private func edit(_ key: String, _ change: (inout PassDesign) -> Void) {
        var n = d
        change(&n)
        guard n != d else { return }
        if key != lastKey || Date().timeIntervalSince(lastTime) > 1.2 {
            undo.append(d)
            if undo.count > 60 { undo.removeFirst() }
        }
        lastKey = key
        lastTime = Date()
        redo = []
        d = n
    }

    private func bind<T>(_ path: WritableKeyPath<PassDesign, T>, _ key: String) -> Binding<T> {
        Binding(get: { d[keyPath: path] }, set: { v in edit(key) { $0[keyPath: path] = v } })
    }

    private func step(from: inout [PassDesign], to: inout [PassDesign]) {
        guard let x = from.popLast() else { return }
        to.append(d)
        d = x
        lastKey = ""
        // feltet kan være væk nu
        if case .slot(let s) = panel, s.isField, d.field(s) == nil { panel = nil }
    }

    private func open(_ p: Panel?) { withAnimation(.snappy(duration: 0.28)) { panel = p } }

    private func done() {
        // et felt gemmer sin sidste tekst, når panelet lukker
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        Task {
            try? await Task.sleep(for: .milliseconds(220))
            app.keepDesign(d)
            dismiss()
        }
    }

    // MARK: Top og bund

    private var top: some View {
        HStack(spacing: 10) {
            Button("Annuller") { if d == before { dismiss() } else { leave = true } }.buttonStyle(.glass)
            Spacer(minLength: 0)
            Button("Fortryd", systemImage: "arrow.uturn.backward") { step(from: &undo, to: &redo) }.disabled(undo.isEmpty)
                .labelStyle(.iconOnly).buttonStyle(.glass)
            Button("Gentag", systemImage: "arrow.uturn.forward") { step(from: &redo, to: &undo) }.disabled(redo.isEmpty)
                .labelStyle(.iconOnly).buttonStyle(.glass)
            Spacer(minLength: 0)
            Button("OK", action: done).fontWeight(.semibold).buttonStyle(.glassProminent)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }

    private var tools: some View {
        VStack(spacing: 10) {
            Text("Tryk på det, du vil rette").font(.footnote).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button("Farver", systemImage: "paintpalette") { open(.colors) }
                Button("Type og navn", systemImage: "text.below.photo") { open(.about) }
            }
            .buttonStyle(.glass)
        }
        .padding(.vertical, 10)
    }

    // MARK: Billetten

    private func focusY(_ s: Slot) -> CGFloat {
        switch s {
        case .logo, .header: return 28
        case .left, .right, .symbol, .thumb: return 98
        case .aux: return 152
        case .secondary: return 207
        case .code: return 425
        }
    }

    @ViewBuilder private func canvas(_ size: CGSize) -> some View {
        let w = min(size.width - 44, P.w), k = w / P.w, h = P.h * k
        // Er der ikke plads til hele billetten, rykker den, så det valgte felt kan ses
        let y: CGFloat = {
            guard h + 20 > size.height else { return max(10, (size.height - h) / 2) }
            guard case .slot(let s) = panel else { return 10 }
            return min(10, max(size.height - h - 10, size.height / 2 - focusY(s) * k))
        }()
        if let p = Tickets.trick(app.sample, app.s, design: d, today: app.today) {
            PassFace(pass: p, expired: false, editing: true)
                .scaleEffect(k, anchor: .topLeading)
                .frame(width: w, height: h, alignment: .topLeading)
                .contentShape(Rectangle())
                .onTapGesture { open(panel == nil ? .colors : nil) }
                .overlayPreferenceValue(SlotKey.self) { found in
                    GeometryReader { g in frames(found, g, k) }
                }
                .offset(x: (size.width - w) / 2, y: y)
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                .clipped()
        }
    }

    @ViewBuilder private func frames(_ found: [Slot: [Anchor<CGRect>]], _ g: GeometryProxy, _ k: CGFloat) -> some View {
        ForEach(Array(found.keys), id: \.self) { s in
            // et ukendt felt (rækken er tom) har ingen ramme
            if !s.isField || d.field(s) != nil {
                let r = (found[s] ?? []).map { g[$0] }.reduce(CGRect.null) { $0.union($1) }
                let on = panel == .slot(s)
                Button { open(on ? nil : .slot(s)) } label: {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(on ? Color.orange : Color(hex: d.fg).opacity(0.38), lineWidth: on ? 2.5 : 1.2)
                        .overlay { if empty(s) { Image(systemName: "plus").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color(hex: d.fg)) } }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(width: max(30, r.width + 9), height: max(30, r.height + 5))
                .position(x: r.midX, y: r.midY)
                .accessibilityLabel(name(s))
            }
        }
        ForEach(PassDesign.Row.allCases, id: \.self) { row in
            if d[row].count < row.most {
                let y: CGFloat = row == .header ? 27 : row == .aux ? 152 : 207
                Button {
                    var new: Slot?
                    edit("nyt felt") { new = $0.add(row) }
                    lastKey = ""
                    if let new { open(.slot(new)) }
                } label: {
                    Image(systemName: "plus").font(.system(size: 13, weight: .bold)).foregroundStyle(.black)
                        .frame(width: 24, height: 24).background(Circle().fill(.orange))
                        .frame(width: 40, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .position(x: g.size.width + 4, y: y * k)
                .accessibilityLabel("Nyt felt")
            }
        }
    }

    private func empty(_ s: Slot) -> Bool {
        switch s {
        case .symbol: return d.symbol.isEmpty
        case .thumb: return d.thumb.isEmpty
        case .code: return d.code == .none
        case .logo: return d.logo.isEmpty && d.logoIcon.isEmpty && d.logoImage.isEmpty
        default: return false
        }
    }

    private func name(_ s: Slot) -> String {
        switch s {
        case .logo: return "Logo"
        case .symbol: return "Symbol"
        case .thumb: return "Billede"
        case .code: return "Kode"
        case .left: return d.event ? "Overskrift" : "Fra"
        case .right: return "Til"
        default: return d.field(s)?.label ?? "Felt"
        }
    }

    // MARK: Paneler

    private func panelView(_ p: Panel) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(title(p)).font(.headline).lineLimit(1)
                Spacer()
                if case .slot(let s) = p, s.row != nil { fieldButtons(s) }
                Button("Luk", systemImage: "chevron.down") { open(nil) }.labelStyle(.iconOnly).frame(width: 44, height: 44)
            }
            .padding(.leading, 18).padding(.trailing, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) { content(p) }
                    .padding(.horizontal, 18).padding(.bottom, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .frame(height: p == .about || p == .slot(.code) ? 290 : 232)
        .background(UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26, style: .continuous).fill(Color(white: 0.16)).ignoresSafeArea(edges: .bottom))
        .id(p)
    }

    private func title(_ p: Panel) -> String {
        switch p {
        case .colors: return "Farver"
        case .about: return "Type og navn"
        case .slot(let s): return name(s).isEmpty ? "Felt" : PassDesign.fill(name(s), [:]).replacingOccurrences(of: "{", with: "").replacingOccurrences(of: "}", with: "").capitalized
        }
    }

    private func fieldButtons(_ s: Slot) -> some View {
        HStack(spacing: 0) {
            Button("Flyt til venstre", systemImage: "arrow.left") { move(s, -1) }.disabled(s.index == 0).frame(width: 44, height: 44)
            Button("Flyt til højre", systemImage: "arrow.right") { move(s, 1) }.disabled(s.index >= d[s.row ?? .aux].count - 1).frame(width: 44, height: 44)
            Button("Slet feltet", systemImage: "trash", role: .destructive) {
                panel = nil
                edit("slet") { $0.remove(s) }
                lastKey = ""
            }
            .tint(.red).frame(width: 44, height: 44)
        }
        .labelStyle(.iconOnly)
    }

    private func move(_ s: Slot, _ n: Int) {
        var to = s
        edit("flyt") { to = $0.move(s, by: n) }
        panel = .slot(to)
    }

    @ViewBuilder private func content(_ p: Panel) -> some View {
        switch p {
        case .colors: colors
        case .about: about
        case .slot(.logo): logo
        case .slot(.symbol): IconRow(icons: Self.symbols, pick: bind(\.symbol, "symbol"))
        case .slot(.thumb): ImagePick(title: "Vælg billede", name: bind(\.thumb, "billede"))
        case .slot(.code): code
        case .slot(let s): FieldEditor(field: Binding(get: { d.field(s) ?? Field(label: "", value: "") }, set: { f in edit("felt\(s)") { $0.set(s, f) } }), values: values)
        }
    }

    /// Hvad fletteordene bliver til lige nu
    private var values: [String: String] {
        var probe = d
        probe.note = PassDesign.words.map { "{\($0.key)}" }.joined(separator: "\n")
        let out = Tickets.trick(app.sample, app.s, design: probe, today: app.today)?.note.components(separatedBy: "\n") ?? []
        return Dictionary(uniqueKeysWithValues: zip(PassDesign.words.map(\.key), out))
    }

    private static let symbols = ["airplane", "train.side.front.car", "tram.fill", "bus.fill", "ferry.fill", "car.fill", "bicycle", "arrow.right", "arrow.left.arrow.right", "heart.fill", "star.fill", ""]
    private static let logos = ["airplane.circle.fill", "airplane", "line.3.horizontal", "globe.europe.africa.fill", "bird.fill", "sun.max.fill", "moon.stars.fill",
                                "tram.fill", "ferry.fill", "music.note", "ticket.fill", "theatermasks.fill", "wand.and.sparkles", "crown.fill", ""]

    @ViewBuilder private var logo: some View {
        LiveField("Navn på selskabet", text: bind(\.logo, "logo"))
        if d.logoImage.isEmpty { IconRow(icons: Self.logos, pick: bind(\.logoIcon, "logoikon")) }
        ImagePick(title: "Brug et billede", name: bind(\.logoImage, "logobillede"))
    }

    @ViewBuilder private var code: some View {
        Picker("Kode", selection: bind(\.code, "kodeslags")) {
            Text("QR").tag(PassDesign.CodeStyle.qr)
            Text("PDF417").tag(PassDesign.CodeStyle.pdf417)
            Text("Aztec").tag(PassDesign.CodeStyle.aztec)
            Text("Streg").tag(PassDesign.CodeStyle.line)
            Text("Ingen").tag(PassDesign.CodeStyle.none)
        }
        .pickerStyle(.segmented)
        if d.code != .none {
            WordField(title: "Tekst under koden", text: bind(\.caption, "undertekst"), values: values)
            WordField(title: "Det, tilskueren ser, når koden scannes", text: bind(\.codeText, "kodetekst"), values: values, lines: true)
        }
    }

    // (baggrund, tekst, overskrifter)
    private static let palettes = [("#12305C", "#FFFFFF", "#A9C4EC"), ("#1C3850", "#FFFFFF", "#8FC4DE"), ("#7A1626", "#FFFFFF", "#F1B9C0"), ("#0F5A43", "#FFFFFF", "#A6DCC6"),
                                   ("#2A1740", "#FFFFFF", "#E59BD0"), ("#111111", "#FFFFFF", "#9A9A9F"), ("#E8501F", "#FFFFFF", "#FFD9C7"), ("#F4C400", "#1A1A1A", "#6B5600"),
                                   ("#FFFFFF", "#1A1A1A", "#7A7A80"), ("#EDE6D8", "#2B2620", "#8A7452")]

    @ViewBuilder private var colors: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 12) {
                ForEach(Self.palettes, id: \.0) { c in
                    Button { edit("palet") { $0.bg = c.0; $0.fg = c.1; $0.label = c.2 }; lastKey = "" } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(hex: c.0))
                            VStack(spacing: 1) {
                                Text("BY").font(.system(size: 9, weight: .semibold)).foregroundStyle(Color(hex: c.2))
                                Text("Rom").font(.system(size: 14)).foregroundStyle(Color(hex: c.1))
                            }
                        }
                        .frame(width: 52, height: 52)
                        .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(d.bg == c.0 ? Color.orange : .white.opacity(0.2), lineWidth: d.bg == c.0 ? 3 : 1) }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(2)
        }
        .scrollIndicators(.hidden)
        color("Baggrund", \.bg)
        color("Tekst", \.fg)
        color("Overskrifter", \.label)
    }

    private func color(_ t: String, _ path: WritableKeyPath<PassDesign, String>) -> some View {
        ColorPicker(t, selection: Binding(get: { Color(hex: d[keyPath: path]) }, set: { c in edit(t) { $0[keyPath: path] = c.hex } }), supportsOpacity: false)
    }

    @ViewBuilder private var about: some View {
        Picker("Type", selection: bind(\.event, "type")) {
            Text("Rejse").tag(false)
            Text("Begivenhed").tag(true)
        }
        .pickerStyle(.segmented)
        Labeled("Navn i din samling") { LiveField("Navn", text: bind(\.name, "navn")) }
        WordField(title: "Titel under Udløbet", text: bind(\.title, "titel"), values: values)
        WordField(title: "Linjen under titlen", text: bind(\.place, "sted"), values: values)
        WordField(title: "Teksten bag på (i)", text: bind(\.note, "note"), values: values, lines: true)
    }
}

// MARK: - Byggeklodser

private struct Labeled<Content: View>: View {
    let title: String
    let content: Content
    init(_ title: String, @ViewBuilder content: () -> Content) { self.title = title; self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.footnote).foregroundStyle(.secondary)
            content
        }
    }
}

/// Overskrift og tekst i ét felt, med fletteord til det felt, der skrives i
private struct FieldEditor: View {
    @Binding var field: Field
    let values: [String: String]
    @FocusState private var top: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Labeled("Overskrift") { LiveField("Overskrift", text: $field.label).focused($top) }.frame(maxWidth: 140)
            Labeled("Tekst") { LiveField("Tekst", text: $field.value) }
        }
        Labeled(top ? "Sæt ind i overskriften" : "Følger tilskuerens valg") {
            WordChips(values: values) { w in
                if top { field.label = join(field.label, w.uppercased()) } else { field.value = join(field.value, w) }
            }
        }
    }
}

/// Et ord uden noget foran erstatter prøveteksten
private func join(_ t: String, _ w: String) -> String {
    t.isEmpty || t == "Tekst" || t == "FELT" ? w : t + (t.hasSuffix(" ") || t.hasSuffix("\n") ? "" : " ") + w
}

private struct WordField: View {
    let title: String
    @Binding var text: String
    let values: [String: String]
    var lines = false
    @FocusState private var focus: Bool

    var body: some View {
        Labeled(title) {
            LiveField(title, text: $text, lines: lines).focused($focus)
            if focus { WordChips(values: values) { text = join(text, $0) } }
        }
    }
}

private struct WordChips: View {
    let values: [String: String]
    let add: (String) -> Void
    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(PassDesign.words, id: \.key) { w in
                    Button { add("{\(w.key)}") } label: {
                        VStack(spacing: 0) {
                            Text(w.name).font(.system(size: 14, weight: .semibold))
                            Text(values[w.key] ?? "").font(.system(size: 11)).foregroundStyle(.secondary)
                        }
                        .lineLimit(1)
                        .padding(.horizontal, 12).frame(minHeight: 44)
                        .background(Capsule().fill(Color(white: 0.25)))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}

private struct IconRow: View {
    let icons: [String]
    @Binding var pick: String
    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                ForEach(icons, id: \.self) { i in
                    Button { pick = i } label: {
                        Image(systemName: i.isEmpty ? "nosign" : i).font(.system(size: 20))
                            .frame(width: 48, height: 48)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(pick == i ? Color.orange : Color(white: 0.25)))
                            .foregroundStyle(pick == i ? .black : .white)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(i.isEmpty ? "Intet" : i)
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}

private struct ImagePick: View {
    let title: String
    @Binding var name: String
    @State private var item: PhotosPickerItem?
    @State private var failed = false

    var body: some View {
        HStack(spacing: 14) {
            if let img = PassImages.load(name) {
                Image(uiImage: img).resizable().scaledToFit().frame(width: 60, height: 44)
            }
            PhotosPicker(selection: $item, matching: .images) { Label(name.isEmpty ? title : "Skift billede", systemImage: "photo") }.buttonStyle(.bordered)
            if !name.isEmpty { Button("Fjern", role: .destructive) { name = "" }.buttonStyle(.bordered) }
        }
        .onChange(of: item) { _, x in
            guard let x else { return }
            item = nil
            Task {
                let data = try? await x.loadTransferable(type: Data.self)
                if let n = data.flatMap(PassImages.save) { name = n; failed = false } else { failed = true }
            }
        }
        if failed { Text("Billedet kunne ikke bruges").font(.footnote).foregroundStyle(.orange) }
    }
}

/// Tekstfelt med egen kladde (som i SecretKeys): billetten følger med efter en lille pause, så hurtig skrivning ikke taber bogstaver
private struct LiveField: View {
    let prompt: String
    @Binding var text: String
    var lines = false
    @State private var draft: String
    @State private var sent: String
    @State private var wait: Task<Void, Never>?

    init(_ prompt: String, text: Binding<String>, lines: Bool = false) {
        self.prompt = prompt
        _text = text
        self.lines = lines
        _draft = State(initialValue: text.wrappedValue)
        _sent = State(initialValue: text.wrappedValue)
    }

    var body: some View {
        TextField(prompt, text: $draft, axis: lines ? .vertical : .horizontal)
            .lineLimit(lines ? 2...6 : 1...1)
            .autocorrectionDisabled()
            .padding(.horizontal, 12).padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(white: 0.25)))
            .onChange(of: draft) { _, n in
                wait?.cancel()
                guard n != sent else { return }
                wait = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(180))
                    if !Task.isCancelled { send() }
                }
            }
            .onChange(of: text) { _, t in
                guard t != sent else { return }
                wait?.cancel()
                sent = t
                draft = t
            }
            .onSubmit(send)
            .onDisappear(perform: send)
    }

    private func send() {
        wait?.cancel()
        guard draft != sent else { return }
        sent = draft
        text = draft
    }
}
