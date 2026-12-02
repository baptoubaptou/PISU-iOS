import SwiftUI

struct FichesTabView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var router: Router
    var theme: Theme { Theme(settings: settings) }

    @State private var path: [FicheTechnique] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(store.fiches) { f in
                    Button { path.append(f) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(f.title).scaled(.body, weight: .semibold).foregroundStyle(theme.ink)
                                if !f.restriction.isEmpty {
                                    Text(f.restriction).scaled(.caption2, weight: .bold).foregroundStyle(theme.accent)
                                }
                            }
                            Spacer()
                            Text(f.code).scaled(.caption, weight: .heavy).foregroundStyle(theme.accent)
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
            .navigationTitle("Fiches techniques")
            .toolbar { ToolbarItem(placement: .topBarLeading) { HomeButton() } }
            .navigationDestination(for: FicheTechnique.self) { FicheDetailView(fiche: $0) }
            .onAppear { if let f = router.fiche { path.append(f); router.fiche = nil } }
            .onChange(of: router.fiche) { f in
                if let f { path.append(f); router.fiche = nil }
            }
        }
    }
}

struct FicheDetailView: View {
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }
    let fiche: FicheTechnique

    var body: some View {
        VStack(spacing: 0) {
            if !fiche.restriction.isEmpty {
                Text(fiche.restriction)
                    .scaled(.footnote, weight: .bold)
                    .foregroundStyle(theme.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(theme.soft)
            }
            if let url = fiche.pdfName.bundleURL {
                PDFViewer(url: url)
            } else {
                PlaceholderView(systemImage: "doc.richtext", title: "PDF introuvable")
            }
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle(fiche.title)
    }
}
