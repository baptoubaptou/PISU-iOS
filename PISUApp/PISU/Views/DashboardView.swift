import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var router: Router
    var theme: Theme { Theme(settings: settings) }

    @State private var query = ""
    @StateObject private var intervention = InterventionStore.shared
    @StateObject private var chrono = ChronoModel.shared
    @State private var favorites: [String] = UserDefaults.standard.stringArray(forKey: "pisu-favorites") ?? ["acr", "hypoglycemie", "bilan:primaire-adulte"]

    var results: [DataStore.SearchResult] { store.search(query) }
    var hasACR: Bool { intervention.snapshot.adult.startedAt != nil || intervention.snapshot.child.startedAt != nil }
    var activeACRChild: Bool { intervention.snapshot.pediatric && intervention.snapshot.child.startedAt != nil || intervention.snapshot.adult.startedAt == nil && intervention.snapshot.child.startedAt != nil }


    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Rechercher un protocole, bilan, fiche…", text: $query)
                        .scaled(.body)
                        .padding(14)
                        .frame(minHeight: 52)
                        .background(theme.panel)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.line))
                        .padding(.horizontal)
                        .padding(.top, 8)

                    if !query.isEmpty {
                        searchResults
                    } else {
                        if chrono.running || hasACR {
                            RowView(title: "Intervention en cours", subtitle: chrono.running ? "Chrono · " + chrono.format(chrono.elapsed) : "Suivi ACR", code: nil, colorCode: nil) {
                                if hasACR { router.acrChild = activeACRChild; router.showACR = true } else { router.showChrono = true }
                            }.padding(.horizontal)
                        }
                        favoritesSection
                        SectionHeader(title: "Outils d’intervention").padding(.horizontal)
                        quickTiles
                    }
                }
                .padding(.bottom, 24)
            }
            .background(theme.bg.ignoresSafeArea())
            .navigationTitle("PISU")
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Image("DashboardLogo").resizable().scaledToFit()
                            .frame(width: 34, height: 34)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 0) {
                            Text("PISU").font(.headline)
                            Text("NIVEAU \(settings.level)").font(.caption2)
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) { Button { settings.night.toggle() } label: { Image(systemName: settings.night ? "sun.max" : "moon") } }
            }
            .onAppear { favorites = UserDefaults.standard.stringArray(forKey: "pisu-favorites") ?? ["acr", "hypoglycemie", "bilan:primaire-adulte"] }
            .onChange(of: router.showFavorites) { _, _ in favorites = UserDefaults.standard.stringArray(forKey: "pisu-favorites") ?? ["acr", "hypoglycemie", "bilan:primaire-adulte"] }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Tuiles d'accès rapide

    private var quickTiles: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
            Tile(title: "Suivi ACR", sub: "Événements horodatés", icon: "waveform.path.ecg", main: true) { router.acrChild = intervention.snapshot.pediatric; router.showACR = true }
            Tile(title: "Calculette", sub: "Calculatrice standard", icon: "plus.forwardslash.minus") { router.showCalculator = true }
            Tile(title: "Surface brûlée", sub: "Zones anatomiques", icon: "flame") { router.showBurn = true }
            Tile(title: "Chronomètre", sub: "Intervention", icon: "stopwatch") { router.showChrono = true }
        }
        .padding(.horizontal)
        .padding(.top, 10)
    }

    private var favoritesSection: some View {
        VStack(alignment: .leading) {
            HStack {
                SectionHeader(title: "Favoris")
                Spacer()
                Button { router.showFavorites = true } label: { Image(systemName: "pencil").frame(width: 44, height: 44) }.accessibilityLabel("Modifier les favoris")
            }
            if favorites.isEmpty { Text("Ajoutez vos accès rapides avec le crayon.").scaled(.footnote).foregroundStyle(theme.muted) }
            ForEach(Array(favorites.prefix(6)), id: \.self) { fav in
                if let p = store.protocols.first(where: { $0.id == fav }) {
                    ProtocolRow(proto: p) { open(p) }
                } else if fav.hasPrefix("bilan:"), let b = store.bilans.first(where: { "bilan:" + $0.id == fav }) {
                    RowView(title: b.title, subtitle: nil, code: nil, colorCode: nil) { open(b) }
                } else if fav.hasPrefix("fiche:"), let f = store.fiches.first(where: { "fiche:" + $0.id == fav }) {
                    RowView(title: f.title, subtitle: nil, code: nil, colorCode: nil) { router.fiche = f; router.tab = 3; router.showDashboard = false }
                } else if fav.hasPrefix("reference:"), let r = store.references.first(where: { "reference:" + $0.id == fav }) {
                    RowView(title: r.title, subtitle: nil, code: nil, colorCode: nil) { router.reference = r; router.tab = 4; router.showDashboard = false }
                }
            }
        }
        .padding(.horizontal)
    }

    private var amuList: some View {
        VStack(spacing: 8) {
            ForEach(store.protocols.filter { $0.section == "AMU" }) { p in
                ProtocolRow(proto: p) { open(p) }
            }
        }
        .padding(.horizontal)
    }

    private var ssoList: some View {
        VStack(spacing: 8) {
            ForEach(store.protocols.filter { $0.section == "SSO" }) { p in
                ProtocolRow(proto: p) { open(p) }
            }
        }
        .padding(.horizontal)
    }

    private var bilansList: some View {
        VStack(spacing: 8) {
            ForEach(store.bilans) { b in
                RowView(title: b.title + (b.population == "child" ? " · Enfant" : b.population == "adult" ? " · Adulte" : ""), subtitle: "Bilan clinique", code: nil, colorCode: nil) { open(b) }
            }
        }
        .padding(.horizontal)
    }

    private var searchResults: some View {
        VStack(spacing: 8) {
            ForEach(results) { r in
                RowView(title: r.title, subtitle: r.subtitle, code: nil, colorCode: nil) { open(r) }
            }
            if results.isEmpty {
                Text("Aucun résultat pour « \(query) »").scaled(.footnote).foregroundStyle(theme.muted).padding()
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Navigation

    private func open(_ p: Protocol) { router.selectedProtocol = p; router.tab = p.section == "SSO" ? 1 : 0; router.showDashboard = false }
    private func open(_ b: Bilan) { router.bilan = b; router.tab = 2; router.showDashboard = false }
    private func open(_ r: DataStore.SearchResult) {
        switch r.kind {
        case .protocole: if let p = store.protocols.first(where: { $0.id == r.id }) { open(p) }
        case .bilan: if let b = store.bilans.first(where: { $0.id == r.id }) { open(b) }
        case .fiche: if let f = store.fiches.first(where: { $0.id == r.id }) { router.fiche = f; router.tab = 3 }
        case .reference: if let x = store.references.first(where: { $0.id == r.id }) { router.reference = x; router.tab = 4 }
        }
    }
}

// MARK: - Tuile

private struct Tile: View {
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }
    let title: String
    let sub: String
    let icon: String
    var main: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: icon).font(.title2)
                Text(title).scaled(.subheadline, weight: .bold)
                Text(sub).scaled(.caption2).foregroundStyle(main ? theme.onAccent.opacity(0.8) : theme.muted)
            }
            .foregroundStyle(main ? theme.onAccent : theme.ink)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 86, alignment: .leading)
            .background(main ? theme.accent : theme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(theme.line))
        }
        .buttonStyle(FullSurfaceButtonStyle())
    }
}

// MARK: - Ligne protocole (carte adulte/enfant colorée comme la maquette)

struct ProtocolRow: View {
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }
    let proto: Protocol
    var population: String = "all"
    let action: () -> Void
    var childOnly: Bool { population == "child" || proto.adult == nil }
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(proto.title).scaled(.body, weight: .semibold).lineLimit(2)
                Spacer()
                if proto.adult != nil && population != "child" { Text("🧑").accessibilityLabel("Adulte") }
                if proto.child != nil && population != "adult" && !proto.isShared { Text("🧒").accessibilityLabel("Enfant") }
                Image(systemName: "chevron.right")
            }
            .foregroundStyle(childOnly ? Color(hex: 0x61233F) : .white)
            .padding(12).frame(minHeight: theme.minTouch + 12)
            .background(childOnly ? theme.childPink : theme.adultRed)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }.buttonStyle(FullSurfaceButtonStyle())
    }
}
