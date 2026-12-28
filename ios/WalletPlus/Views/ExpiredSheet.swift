// "Udløbet": listen, Rediger, det enkelte kort og kortets oplysninger (i).
import SwiftUI

struct ExpiredSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var picked: Set<String> = []
    @State private var confirm = false
    @State private var path: [String] = []

    var body: some View {
        let list = app.expired
        NavigationStack(path: $path) {
            List {
                ForEach(list) { p in
                    Button { tap(p) } label: { row(p) }.buttonStyle(.plain)
                }
                .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            }
            .navigationTitle(editing ? "\(picked.count) valgte" : "Udløbet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(editing ? (picked.count == list.count ? "Fravælg alt" : "Vælg alt") : "Rediger") {
                        withAnimation {
                            if editing { picked = picked.count == list.count ? [] : Set(list.map(\.id)) } else { editing = true }
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if editing { Button("Annuller") { stop() } } else { Button("Luk", systemImage: "xmark") { dismiss() } }
                }
                if editing {
                    ToolbarItem(placement: .bottomBar) { Button("Slet", systemImage: "trash") { confirm = true }.disabled(picked.isEmpty) }
                    ToolbarSpacer(.flexible, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) { Button("Skjul", systemImage: "eye.slash") { stop() }.disabled(picked.isEmpty) }
                }
            }
            .confirmationDialog("Vil du slette de valgte kort?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Slet", role: .destructive) { app.removed.formUnion(picked); stop() }
            }
            .navigationDestination(for: String.self) { id in
                if let p = app.expired.first(where: { $0.id == id }) { ExpiredPass(pass: p) }
            }
        }
    }

    private func stop() { withAnimation { editing = false; picked = [] } }

    private func tap(_ p: Pass) {
        if editing { if !picked.insert(p.id).inserted { picked.remove(p.id) } } else { path = [p.id] }
    }

    private func row(_ p: Pass) -> some View {
        HStack(spacing: 0) {
            if editing {
                Image(systemName: picked.contains(p.id) ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22)).foregroundStyle(picked.contains(p.id) ? Color.blue : Color(white: 0.35))
                    .frame(width: 22).padding(.trailing, 19)
            }
            PassView(pass: p, width: 30, expired: true).clipShape(RoundedRectangle(cornerRadius: 1.5)).padding(.leading, 2).padding(.trailing, 16)
            VStack(alignment: .leading, spacing: 3) {
                Text(p.title).font(.system(size: 17, weight: .semibold))
                Text(p.place).font(.system(size: 15)).foregroundStyle(.secondary)
                Text(p.day.text).font(.system(size: 15)).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 14)
            if !editing { Chevron() }
        }
        .frame(height: 94.4)
        .contentShape(Rectangle())
    }
}

/// Et udløbet kort: kortet øverst, papirkurv og øje nederst
struct ExpiredPass: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let pass: Pass
    @State private var info = false
    @State private var confirm = false

    var body: some View {
        GeometryReader { g in
            ScrollView {
                PassView(pass: pass, width: g.size.width - 32, expired: true)
                    .frame(maxWidth: .infinity).padding(.top, 20)
            }
        }
        .background(Color(white: 0.153).ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: pass.title)
                Button("Info", systemImage: "info") { info = true }
            }
            ToolbarItem(placement: .bottomBar) { Button("Slet", systemImage: "trash") { confirm = true } }
            ToolbarSpacer(.flexible, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) { Button("Skjul", systemImage: "eye.slash") { dismiss() } }
        }
        .confirmationDialog("Vil du slette kortet?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Slet", role: .destructive) { dismiss(); app.removed.insert(pass.id) }
        }
        .sheet(isPresented: $info) { PassInfoSheet(pass: pass) }
    }
}

struct PassInfoSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let pass: Pass
    @State private var suggest = true
    @State private var confirm = false

    var body: some View {
        let old = pass.day < app.today
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 0) {
                        PassView(pass: pass, width: 116, crop: 261, expired: old)
                        Text(pass.title).font(.system(size: 28, weight: .bold)).multilineTextAlignment(.center).padding(.top, 13)
                        if old { Text("UDLØBET").font(.system(size: 15)).foregroundStyle(.red).padding(.top, 6) }
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                Section { Toggle("Foreslå på låseskærm", isOn: $suggest) } footer: { Text("Vis med udgangspunkt i tid eller lokalitet.") }
                Section { Button("Fjern kort") { confirm = true }.foregroundStyle(.red) }
                Section {
                    let parts = pass.note.split(separator: "\n", maxSplits: 1).map(String.init)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(parts.first ?? "")
                        if parts.count > 1 { Text(parts[1]).foregroundStyle(.secondary) }
                    }
                    ForEach(pass.info, id: \.label) { f in
                        LabeledContent(f.label) { Text(f.value).foregroundStyle(f.label == "Bookingnummer" ? Color.blue : .secondary) }
                    }
                }
            }
            .contentMargins(.top, 6, for: .scrollContent)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Luk", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) { ShareLink(item: pass.title) }
            }
            .confirmationDialog("Vil du fjerne kortet?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Fjern", role: .destructive) { dismiss(); app.opened = .none; app.removed.insert(pass.id) }
            }
        }
    }
}
