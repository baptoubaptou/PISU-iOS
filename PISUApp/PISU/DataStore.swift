import Foundation
import Combine

/// Charge les index JSON embarqués et expose le catalogue de l'app.
final class DataStore: ObservableObject {
    static let shared = DataStore()

    @Published var protocols: [Protocol] = []
    @Published var bilans: [Bilan] = []
    @Published var fiches: [FicheTechnique] = []
    @Published var references: [ReferenceItem] = []
    @Published var calculators: CalcIndex = [:]
    @Published var hotspots: [DocumentHotspot] = []
    @Published var notes: [String] = []

    private init() { load() }

    private func load<T: Decodable>(_ file: String, as: T.Type) -> T? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "json", subdirectory: "Data") else {
            print("⚠️ ressource manquante: Data/\(file).json")
            return nil
        }
        do { return try JSONDecoder().decode(T.self, from: Data(contentsOf: url)) }
        catch { print("⚠️ décodage \(file): \(error)"); return nil }
    }

    func reloadLevel() { load() }

    private func load() {
        if let idx = load("protocoles-index", as: ProtocolIndex.self) {
            protocols = idx.catalog
            notes = idx.notes
        }
        bilans = load("bilans-index", as: [Bilan].self) ?? []
        fiches = load("fiches-techniques-index", as: [FicheTechnique].self) ?? []
        references = load("references-index", as: [ReferenceItem].self) ?? []
        hotspots = load("protocol-links-level-\(AppSettings.shared.level)", as: [DocumentHotspot].self) ?? []
        calculators = load("amu-calculators-level-\(AppSettings.shared.level)", as: CalcIndex.self) ?? [:]
        if let items = load("references-level-\(AppSettings.shared.level)", as: [ReferenceItem].self) { references = items }
    }

    // MARK: - Recherche globale

    struct SearchResult: Identifiable {
        enum Kind { case protocole, bilan, fiche, reference }
        let id: String
        let title: String
        let subtitle: String
        let kind: Kind
    }

    func search(_ query: String) -> [SearchResult] {
        let q = query.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current).trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        var out: [SearchResult] = []
        for p in protocols where p.title.contains(q) || p.id.contains(q) {
            out.append(.init(id: p.id, title: p.title, subtitle: "\(p.section) · \(p.adult?.code ?? "")", kind: .protocole))
        }
        for b in bilans where b.title.contains(q) {
            out.append(.init(id: b.id, title: b.title + (b.population == "child" ? " enfant" : b.population == "adult" ? " adulte" : ""), subtitle: "Bilan", kind: .bilan))
        }
        for f in fiches where f.title.contains(q) || f.code.contains(q) {
            out.append(.init(id: f.id, title: f.title, subtitle: f.code, kind: .fiche))
        }
        for r in references where r.title.contains(q) || (r.alias ?? "").contains(q) {
            out.append(.init(id: r.id, title: r.title, subtitle: r.category == "pharma" ? "Pharmacologie" : "Normes", kind: .reference))
        }
        return out
    }

    func calc(for protocolId: String, child: Bool) -> CalcEntry? {
        calculators["\(protocolId)|\(child ? "child" : "adult")"]
    }
}

// MARK: - Helpers

extension String {
    func contains(_ other: String) -> Bool {
        let a = folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        return a.range(of: other.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)) != nil
    }
    /// Résout un chemin relatif du bundle ("Data/x.json", "PDFs/01-A.pdf", …)
    var bundleURL: URL? {
        let u = URL(fileURLWithPath: self)
        let dir = u.deletingLastPathComponent().path
        let ext = u.pathExtension
        return Bundle.main.url(forResource: u.deletingPathExtension().lastPathComponent,
                                withExtension: ext.isEmpty ? nil : ext,
                                subdirectory: dir.isEmpty ? nil : dir)
    }
}
