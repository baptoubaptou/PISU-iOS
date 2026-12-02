import Foundation

// MARK: - Modèles de données (miroir des index JSON de la maquette)

struct ProtocolVariant: Codable, Identifiable, Hashable {
    let key: String
    let code: String
    let pages: [Int]
    var id: String { key }
    var pdfName: String { "PDFs/\(key).pdf" }
}

struct Protocol: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let section: String // "AMU" ou "SSO"
    let adult: ProtocolVariant?
    let child: ProtocolVariant?
    let shared: Bool?

    var hasChild: Bool { child != nil && !isShared }
    var isShared: Bool { shared ?? (adult?.key == child?.key) }
}

struct ProtocolIndex: Codable {
    let source: String
    let catalog: [Protocol]
    let notes: [String]
}

struct BilanSection: Codable, Identifiable, Hashable {
    let title: String
    let items: [String]
    let letter: String?
    var id: String { title }
}

struct Bilan: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let pages: [Int]
    let sections: [BilanSection]
    let population: String? // "adult" | "child" | nil
    let kind: String?      // "primaire" | "secondaire" | nil
    let alert: String?
    var pdfName: String { "PDFs/bilans/\(id).pdf" }
}

struct FicheTechnique: Codable, Identifiable, Hashable {
    let id: String      // "ft-01"
    let title: String
    let code: String    // "FT 01"
    let pages: [Int]
    let restriction: String
    var pdfName: String { "PDFs/fiches/\(id).pdf" }
}

struct ReferenceSection: Codable, Identifiable, Hashable {
    let title: String
    let items: [String]
    var id: String { title }
}

/// Cellule de tableau pouvant contenir texte ou nombre dans le JSON source.
struct FlexString: Codable, Hashable {
    let value: String
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) { value = s }
        else if let d = try? c.decode(Double.self) { value = String(d) }
        else if let b = try? c.decode(Bool.self) { value = String(b) }
        else { value = "" }
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(value)
    }
}

struct ReferenceExtra: Codable, Identifiable, Hashable {
    let title: String
    let text: String?
    let headers: [String]?
    let rows: [[FlexString]]?
    var id: String { title }
}

struct ReferenceItem: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let alias: String?
    let page: Int?
    let category: String // "pharma" | "normes"
    let sections: [ReferenceSection]
    let extra: [ReferenceExtra]?
    let note: String?
}

// MARK: - Calculettes AMU

struct CalcRule: Codable, Hashable {
    let label: String
    let kind: String        // "fixed" | "perkg" | "text"
    let value: Double?
    let unit: String
    let minutes: Double?
    let flow: Bool?
    let route: String?
    let cap: Double?
    let weightLt: Double?
    let weightLte: Double?
    let weightGt: Double?
    let weightGte: Double?
    let ageLt: Double?
    let ageLte: Double?
    let scbGt: Double?
    let scbLte: Double?
    let cumulativeCap: Double?
    let ageGt: Double?
    let ageGte: Double?
    let formula: String?
    let concentration: Double?
    let dilutionVolume: Double?
    let note: String?
}

struct CalcDrug: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let rules: [CalcRule]
    let note: String?
    let cumulativeCap: Double?
}

struct CalcEntry: Codable, Hashable {
    let drugs: [CalcDrug]
    let note: String?
    let links: [String]
    let sourcePages: [Int]?
}

typealias CalcIndex = [String: CalcEntry] // "protocoleId|adult"

// MARK: - Cartes de révision (extraites de la maquette)

struct RevisionCard: Codable, Identifiable {
    let id: String
    let category: String
    let question: String
    let answer: String
    let source: String
    var bilan: String?
    var protocole: String?
    var population: String?
}

private let originalRevisionCards: [RevisionCard] = [
    .init(id: "bilan-x", category: "Bilans", question: "Bilan primaire : que rechercher en premier au X ?", answer: "Rechercher et maîtriser une hémorragie active extériorisée et/ou externe.", source: "Bilan primaire adulte · p. 8", bilan: "primaire-adulte"),
    .init(id: "bilan-a", category: "Bilans", question: "Au A du bilan primaire adulte, quels éléments rechercher dans la bouche, le nez et au niveau du visage ?", answer: "Vérifier la perméabilité des voies aériennes. Rechercher sang, vomissures, salissures ou suie ; fracas facial ou mandibulaire ; dysphonie ou dysarthrie ; corps étranger (dents, dentier). Associer la stabilisation du rachis cervical.", source: "Bilan primaire adulte · p. 8", bilan: "primaire-adulte"),
    .init(id: "bilan-c", category: "Bilans", question: "Bilan primaire adulte : quelles zones composent la Blood box en contexte traumatique ?", answer: "Thorax, abdomen, bassin, os longs et sang autour de la victime.", source: "Bilan primaire adulte · p. 8", bilan: "primaire-adulte"),
    .init(id: "sample", category: "Bilans", question: "Que rechercher avec SAMPLE lors du bilan secondaire ?", answer: "Signes et symptômes ; allergies ; médicaments et traitements en cours ; passé médico-chirurgical en lien avec la pathologie et antécédents familiaux ; dernier repas et prise de toxiques ; événement avant l’intervention et environnement socio-familial.", source: "Bilan secondaire adulte · p. 9", bilan: "secondaire-adulte"),
    .init(id: "opqrst", category: "Bilans", question: "Quels sont les six repères OPQRST ?", answer: "Onset : depuis quand ; provoquée par ; qualité ; région ; sévérité ; temps.", source: "Bilan secondaire adulte · p. 9", bilan: "secondaire-adulte"),
    .init(id: "tep", category: "Bilans", question: "Triangle d’évaluation pédiatrique : à quoi correspondent A, B et C ?", answer: "A : apparence générale. B : travail respiratoire (Work of Breathing). C : coloration de la peau (Coloration to skin). Ces critères diffèrent de ceux de l’ABCDE. Le TEP est suivi d’une évaluation et, si nécessaire, d’un traitement en XABCDE.", source: "Bilan primaire enfant · p. 10", bilan: "primaire-enfant"),
    .init(id: "bilan-degradation", category: "Bilans", question: "Pendant un bilan, que faire si le patient se dégrade ?", answer: "Reprendre l’approche du début.", source: "Bilans primaires et secondaires · p. 8–11", bilan: "primaire-adulte"),
    .init(id: "hypo-adulte", category: "Posologies", question: "Hypoglycémie adulte, branche « déglutition impossible » : quel volume de G30 % indique le protocole ?", answer: "20 mL de G30 % en IVDL, après pose de VVp avec 250 mL de G5 %. Revoir le protocole complet pour les conditions, les contrôles glycémiques et les renouvellements.", source: "Hypoglycémie adulte · p. 37", protocole: "hypoglycemie", population: "adult"),
    .init(id: "hypo-enfant", category: "Posologies", question: "Hypoglycémie enfant, branche parentérale : quel volume de G30 % par kg et quel plafond ?", answer: "1,5 mL/kg de G30 % en IVDL, avec un maximum de 20 mL.", source: "Hypoglycémie enfant · p. 83", protocole: "hypoglycemie", population: "child"),
    .init(id: "hypo-debit", category: "Posologies", question: "Hypoglycémie enfant, branche parentérale : quel volume de G10 % est prévu sur une heure ?", answer: "5 mL/kg de G10 % sur une heure, soit 5 mL/kg/h. Pour 12 kg : 60 mL sur une heure, soit 60 mL/h. Avec 20 gouttes/mL : 20 gouttes/min, environ 0,33 goutte/s.", source: "Hypoglycémie enfant · p. 83 ; conversion à 20 gouttes/mL", protocole: "hypoglycemie", population: "child"),
    .init(id: "maps-xabcde", category: "MAPS · Bilans", question: "Dans quel ordre déroule-t-on le bilan primaire X-ABCDE ?", answer: "X : hémorragie externe ; A : voies aériennes ; B : ventilation ; C : circulation ; D : neurologie ; E : exposition et environnement.", source: "MAPS v1.4 · p. 3–6"),
    .init(id: "maps-bloodbox", category: "MAPS · Bilans", question: "Quelles zones explorer dans la « Blood box » d’un traumatisé ?", answer: "Thorax, abdomen, bassin, os longs et sang autour de la victime.", source: "MAPS v1.4 · p. 5"),
    .init(id: "maps-sample", category: "MAPS · Bilans", question: "Que recueille l’anamnèse SAMPLE ?", answer: "Signes et symptômes, allergies, médicaments, passé médical, dernier repas ou toxiques, événement et environnement.", source: "MAPS v1.4 · p. 8"),
    .init(id: "maps-opqrst", category: "MAPS · Bilans", question: "À quoi sert OPQRST ?", answer: "À décrire la plainte principale : début, facteurs déclenchants, qualité, région, sévérité et évolution dans le temps.", source: "MAPS v1.4 · p. 8"),
    .init(id: "maps-reprise", category: "MAPS · Bilans", question: "Que faire si le patient se dégrade pendant le bilan ?", answer: "Reprendre l’approche depuis le début et réévaluer les priorités vitales.", source: "MAPS v1.4 · p. 8"),
    .init(id: "maps-avpu", category: "MAPS · Neurologie", question: "Que signifie AVPU dans l’évaluation neurologique ?", answer: "Alert, réponse à la voix, réponse à la douleur, aucune réponse.", source: "MAPS v1.4 · p. 5"),
]

let revisionCards: [RevisionCard] = {
    let additions = ["maps-cards", "protocol-cards", "revision-extra-cards", "revision-enrichment-cards"].flatMap { name -> [RevisionCard] in
        guard let url = "Data/\(name).json".bundleURL,
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([RevisionCard].self, from: data)) ?? []
    }
    return originalRevisionCards.map { card in
        guard card.category == "Posologies" else { return card }
        return RevisionCard(id: card.id, category: "Protocoles · Posologies", question: card.question,
                            answer: card.answer, source: card.source, bilan: card.bilan,
                            protocole: card.protocole, population: card.population)
    } + additions
}()

struct DocumentTarget: Codable, Hashable, Identifiable {
    let type: String
    let id: String
    let population: String?
    let page: Int?
}
struct DocumentHotspot: Codable {
    let sourcePage: Int
    let sourceVariant: String
    let rect: [Double]
    let target: DocumentTarget
    let label: String
}

// MARK: - Scores built from the same source tables displayed in the text sheets.
struct ScoreOption: Identifiable {
    let points: Int
    let label: String
    var imageName: String? = nil
    var id: Int { points }
}
struct ScoreCriterion: Identifiable {
    let id: String
    let title: String
    let abbreviation: String?
    let options: [ScoreOption]
}
struct ScoreDefinition {
    let id: String
    let title: String
    let criteria: [ScoreCriterion]
    let observationMinutes: [Int]
    var maximum: Int { criteria.reduce(0) { $0 + ($1.options.map(\.points).max() ?? 0) } }
    var minimum: Int { criteria.reduce(0) { $0 + ($1.options.map(\.points).min() ?? 0) } }
    func completedCount(_ selections: [String: Int]) -> Int { criteria.filter { c in c.options.contains { $0.points == selections[c.id] } }.count }
    func total(_ selections: [String: Int]) -> Int? {
        guard !criteria.isEmpty, completedCount(selections) == criteria.count else { return nil }
        return criteria.reduce(0) { $0 + selections[$1.id, default: 0] }
    }
    static func sourceInteger(_ text: String) -> Int? {
        guard let number = Double(text.replacingOccurrences(of: ",", with: ".")), number.isFinite, number.rounded() == number, (0...60).contains(number) else { return nil }
        return Int(number)
    }
    static func from(_ item: ReferenceItem) -> ScoreDefinition? {
        if item.id == "visages" {
            return ScoreDefinition(id: item.id, title: item.title, criteria: [ScoreCriterion(id: "face", title: "Visage choisi par l’enfant", abbreviation: nil, options: [0,2,4,6,8,10].map { ScoreOption(points: $0, label: "\($0)", imageName: "PainFace\($0)") })], observationMinutes: [])
        }
        guard ["glasgow", "glasgow-enfant", "silverman", "malinas", "apgar"].contains(item.id), let table = item.extra?.first(where: { $0.rows != nil }), let headers = table.headers, let rows = table.rows else { return nil }
        var criteria: [ScoreCriterion] = []
        if item.id.hasPrefix("glasgow") {
            guard headers.count == 4 else { return nil }
            for column in 1...3 {
                var options: [ScoreOption] = []
                for row in rows {
                    guard row.count == 4, let points = sourceInteger(row[0].value) else { return nil }
                    let label = row[column].value.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !["—", "–", "-", ""].contains(label) { options.append(ScoreOption(points: points, label: label)) }
                }
                guard !options.isEmpty, Set(options.map(\.points)).count == options.count else { return nil }
                criteria.append(ScoreCriterion(id: "criterion-\(column)", title: ["Ouverture des yeux", "Réponse verbale", "Réponse motrice"][column-1], abbreviation: ["Y", "V", "M"][column-1], options: options))
            }
        } else {
            guard headers.count == 4, rows.count == 5 else { return nil }
            for (index, row) in rows.enumerated() {
                guard row.count == 4 else { return nil }
                var options: [ScoreOption] = []
                for column in 1...3 {
                    guard let points = sourceInteger(headers[column]), !row[column].value.isEmpty else { return nil }
                    options.append(ScoreOption(points: points, label: row[column].value))
                }
                criteria.append(ScoreCriterion(id: "criterion-\(index)", title: row[0].value, abbreviation: nil, options: options))
            }
        }
        let times = item.id == "apgar" ? (item.extra?.first(where: { $0.title.lowercased().contains("temps") })?.text ?? "").components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap(Int.init).filter { $0 > 0 && $0 <= 60 } : []
        return ScoreDefinition(id: item.id, title: item.title, criteria: criteria, observationMinutes: times)
    }
}
