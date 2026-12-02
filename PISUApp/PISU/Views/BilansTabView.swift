import SwiftUI

struct BilansTabView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var router: Router
    var theme: Theme { Theme(settings: settings) }

    @State private var path: [Bilan] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(store.bilans.filter { $0.population != "child" }) { b in
                    Button {
                        path.append(b)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(b.title)
                                    .scaled(.body, weight: .semibold).foregroundStyle(theme.ink)
                                Text("Bilan clinique").scaled(.caption).foregroundStyle(theme.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(theme.muted)
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(FullSurfaceButtonStyle())
                    .listRowBackground(theme.panel)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.bg.ignoresSafeArea())
            .navigationTitle("Bilans")
            .toolbar { ToolbarItem(placement: .topBarLeading) { HomeButton() } }
            .navigationDestination(for: Bilan.self) { BilanDetailView(bilan: $0) }
            .onAppear { if let b = router.bilan { path.append(b); router.bilan = nil } }
            .onChange(of: router.bilan) { b in
                if let b { path.append(b); router.bilan = nil }
            }
        }
    }
}

struct BilanDetailView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var router: Router
    var theme: Theme { Theme(settings: settings) }

    @State private var current: Bilan
    @State private var child: Bool
    @State private var expanded: Set<String> = []
    @State private var showPDF = false

    init(bilan: Bilan) {
        _current = State(initialValue: bilan)
        _child = State(initialValue: bilan.population == "child")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if current.population != nil {
                    PopulationPicker(child: $child, hasChild: true)
                        .onChange(of: child) { c in
                            if let alt = store.bilans.first(where: { $0.kind == current.kind && $0.population == (c ? "child" : "adult") }) {
                                current = alt
                                expanded = []
                                for s in alt.sections where s.letter != nil || s == alt.sections.first { expanded.insert(s.title) }
                            }
                        }
                }
                // raccourcis lettres
                let letters = current.sections.compactMap { $0.letter }
                if !letters.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(letters, id: \.self) { l in
                            Button { expanded.insert(current.sections.first(where: { $0.letter == l })?.title ?? "") } label: { Text(l)
                                .scaled(.body, weight: .heavy)
                                .frame(minWidth: 44, minHeight: 44)
                                .foregroundStyle(l == "E" ? .black : .white)
                                .background(stepColor(l))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            .contentShape(Rectangle())
                        }
                        }
                        Spacer()
                    }
                    .padding(.horizontal)
                    .padding(.top, 6)
                }
                if let alert = current.alert {
                    Text(alert).scaled(.footnote, weight: .semibold)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.soft)
                        .clipShape(RoundedRectangle(cornerRadius: 0, style: .continuous))
                        .overlay(alignment: .leading) { Rectangle().fill(Color(hex: 0xBD5448)).frame(width: 3) }
                        .padding()
                }
                ForEach(current.sections) { section in
                    DisclosureGroup(
                        isExpanded: Binding(
                            get: { expanded.contains(section.title) },
                            set: { if $0 { expanded.insert(section.title) } else { expanded.remove(section.title) } }
                        )
                    ) {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(section.items, id: \.self) { item in
                                HStack(alignment: .top, spacing: 8) {
                                    Circle().fill(theme.muted).frame(width: 5, height: 5).padding(.top, 7)
                                    Text(item).scaled(.body)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    } label: {
                        HStack(spacing: 8) {
                            if let l = section.letter {
                                Text(l).scaled(.subheadline, weight: .heavy)
                                    .frame(width: 27, height: 27)
                                    .foregroundStyle(l == "E" ? .black : .white)
                                    .background(stepColor(l))
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                            Text(section.title).scaled(.subheadline, weight: .bold)
                        }
                        .padding(.vertical, 10)
                    }
                    .tint(theme.accent)
                    .padding(.horizontal)
                    .background(theme.panel)
                    .overlay(RoundedRectangle(cornerRadius: 0).stroke(theme.line))
                }
                Text("Texte issu du document fourni · transposition à valider.")
                    .scaled(.caption2).foregroundStyle(theme.muted).padding()
            }
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle(current.title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { router.showChrono = true } label: { Image(systemName: "stopwatch") }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showPDF = true } label: { Image(systemName: "doc.richtext") }
            }
        }
        .sheet(isPresented: $showPDF) {
            if let url = current.pdfName.bundleURL {
                NavigationStack { PDFPageView(url: url).toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Fermer") { showPDF = false } } } }
                    .edgeSwipeBack()
            }
        }
        .onAppear {
            for s in current.sections where s.letter != nil || s == current.sections.first { expanded.insert(s.title) }
        }
    }

}
