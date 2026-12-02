import SwiftUI

struct PlusView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var router: Router
    var theme: Theme { Theme(settings: settings) }

    @State private var path: [ReferenceItem] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    NavigationLink { MAPSView() } label: { Label("MAPS · Manuel de l’apprenant", systemImage: "book.closed").frame(minHeight: 48) }
                        .listRowBackground(theme.panel)
                    row("Révisions · Cartes mémoire", "brain") { router.showRevisions = true }
                    row("Surface brûlée", "flame.fill") { router.showBurn = true }
                    row("Chronomètre", "stopwatch.fill") { router.showChrono = true }
                    row("Moniteur ACR", "waveform.path.ecg") { router.showACR = true }
                    row("Calculatrice", "plus.forwardslash.minus") { router.showCalculator = true }
                    row("Favoris", "star.fill") { router.showFavorites = true }
                }
                Section {
                    NavigationLink { PharmacologyListView() } label: { Label("Pharmacologie", systemImage: "pills").frame(minHeight: 48).contentShape(Rectangle()) }
                        .listRowBackground(theme.panel)
                }
                Section {
                    NavigationLink { NormsListView() } label: { Label("Normes et échelles", systemImage: "ruler").frame(minHeight: 48).contentShape(Rectangle()) }
                        .listRowBackground(theme.panel)
                }
                Section {
                    row("Réglages", "gearshape.fill") { router.showSettings = true }
                    row("À propos / source documentaire", "info.circle.fill") { router.showAbout = true }
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.bg.ignoresSafeArea())
            .navigationTitle("Plus")
            .toolbar { ToolbarItem(placement: .topBarLeading) { HomeButton() } }
            .navigationDestination(for: ReferenceItem.self) { ReferenceDetailView(item: $0) }
            .onAppear { if let r = router.reference { path.append(r); router.reference = nil } }
            .onChange(of: router.reference) { r in
                if let r { path.append(r); router.reference = nil }
            }
        }
    }

    private func row(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.title3).frame(width: 28).foregroundStyle(theme.accent)
                Text(title).scaled(.body, weight: .semibold).foregroundStyle(theme.ink)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(theme.muted)
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(FullSurfaceButtonStyle())
        .listRowBackground(theme.panel)
    }

    private func refRow(_ r: ReferenceItem) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(r.title).scaled(.body, weight: .semibold).foregroundStyle(theme.ink)
                if let alias = r.alias { Text(alias).scaled(.caption).foregroundStyle(theme.muted) }
            }
            Spacer()
            if let page = r.page { Text("p. \(page)").scaled(.caption2).foregroundStyle(theme.muted) }
            Image(systemName: "chevron.right").foregroundStyle(theme.muted)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Étiquette médicament colorée (codage de la maquette)

struct MedStyle {
    var bg: Color
    var fg: Color
    var striped: Bool = false
    var blackBorder: Bool = false
    var blackBand: Bool = false
    var family: String = "Autre médicament"
}

func medStyle(for id: String) -> MedStyle {
    switch id {
    case "clonazepam", "diazepam", "midazolam", "lorazepam":
        return MedStyle(bg: Color(hex: 0xFF6600), fg: .black, family: "Benzodiazépine")
    case "flumazenil":
        return MedStyle(bg: Color(hex: 0xFF6600), fg: .black, striped: true, family: "Antagoniste des benzodiazépines")
    case "ketamine":
        return MedStyle(bg: Color(hex: 0xFFFF00), fg: .black, family: "Agent d’induction")
    case "morphine", "nalbuphine":
        return MedStyle(bg: Color(hex: 0x85C7E3), fg: .black, family: "Opioïde")
    case "naloxone":
        return MedStyle(bg: Color(hex: 0x85C7E3), fg: .black, striped: true, family: "Antagoniste des opioïdes")
    case "ondansetron":
        return MedStyle(bg: Color(hex: 0xEDC282), fg: .black, family: "Antiémétique")
    case "adrenaline":
        return MedStyle(bg: Color(hex: 0xDEBFDA), fg: .black, blackBand: true, family: "Vasopresseur")
    case "isosorbide", "trinitrine":
        return MedStyle(bg: Color(hex: 0xDEBFDA), fg: .black, striped: true, family: "Agent hypotenseur")
    case "ipratropium":
        return MedStyle(bg: Color(hex: 0xA3D963), fg: .black, family: "Anticholinergique")
    case "emla":
        return MedStyle(bg: Color(hex: 0xC2B8AB), fg: .black, family: "Anesthésiques locaux")
    case "heparine":
        return MedStyle(bg: .white, fg: .black, blackBorder: true, family: "Héparine")
    default:
        return MedStyle(bg: .white, fg: .black)
    }
}

struct MedicationHeader: View {
    let item: ReferenceItem
    var onCI: (() -> Void)?

    var body: some View {
        let style = medStyle(for: item.id)
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                if style.blackBand {
                    Text(item.title).scaled(.headline, weight: .heavy)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6).padding(.vertical, 4)
                        .background(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                } else {
                    Text(item.title).scaled(.headline, weight: .heavy).foregroundStyle(style.fg)
                }
                if let alias = item.alias {
                    Text(alias).scaled(.caption2, weight: .bold).foregroundStyle(style.fg.opacity(0.75))
                }
                Text(style.family).scaled(.caption2).foregroundStyle(style.fg.opacity(0.6))
            }
            Spacer()
            if let onCI {
                Button(action: onCI) {
                    VStack(spacing: 2) {
                        Image(systemName: "info.circle").font(.title3)
                        Text("CI").scaled(.caption2, weight: .heavy)
                    }
                    .foregroundStyle(style.fg)
                    .frame(width: 44, height: 46)
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(style.fg.opacity(0.5)))
                }
                .buttonStyle(FullSurfaceButtonStyle())
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(style.bg)
        .overlay(alignment: .top) {
            if style.striped {
                Rectangle().fill(Color.white.opacity(0.85))
                    .frame(height: 8)
                    .mask(LinearGradient(gradient: Gradient(colors: [.white, .clear]), startPoint: .leading, endPoint: .trailing))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(style.blackBorder ? Color.black : Color(hex: 0x8B959C), lineWidth: style.blackBorder ? 3 : 1))
    }
}

// MARK: - Détail référence (pharma / normes)

struct ReferenceDetailView: View {
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }
    let item: ReferenceItem
    @Environment(\.dismiss) var dismiss
    @State private var showCI = false

    var ciItems: [String] {
        item.sections.first(where: { $0.title.lowercased().contains("contre-indication") })?.items ?? []
    }

    @State private var referenceMode = "interactive"
    @State private var showOriginal = false
    var body: some View {
        VStack(spacing: 0) {
            if let definition = ScoreDefinition.from(item) {
                Picker("Version de la fiche", selection: $referenceMode) { Text("Interactif").tag("interactive"); Text("Fiche texte").tag("text") }.pickerStyle(.segmented).padding(.horizontal, 16).padding(.vertical, 10)
                if referenceMode == "interactive" { InteractiveScoreView(item: item, definition: definition) } else { textContent }
            } else { textContent }
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle(item.category == "pharma" ? "Pharmacologie" : item.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button { dismiss() } label: { Image(systemName: "chevron.left") }.accessibilityLabel("Retour") }
            if item.category == "normes" { ToolbarItem(placement: .topBarTrailing) { Button { showOriginal = true } label: { Image(systemName: "doc.richtext").frame(width: 44, height: 44) }.accessibilityLabel("Voir la page du PDF original") } }
        }
        .onAppear {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("--preview-score-text") { referenceMode = "text" }
            #endif
        }
        .navigationBarBackButtonHidden(true)
        .edgeSwipeBack()
        .sheet(isPresented: $showOriginal) {
            NavigationStack {
                if let url = "PDFs/mulot-niveau-\(settings.level).pdf".bundleURL {
                    PDFViewer(url: url, initialPage: item.page).navigationTitle("Document original").navigationBarTitleDisplayMode(.inline)
                        .toolbar { ToolbarItem(placement: .topBarLeading) { Button { showOriginal = false } label: { Image(systemName: "chevron.left") } } }
                }
            }.pisuAppearance().edgeSwipeBack()
        }
        .sheet(isPresented: $showCI) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Contre-indications").scaled(.title3, weight: .bold)
                        ForEach(ciItems, id: \.self) { ci in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Color(hex: 0xB52D3A)).padding(.top, 3)
                                Text(ci).scaled(.body)
                            }
                        }
                        Text("Source : MULOT niveau \(settings.level) · p. \(item.page.map(String.init) ?? "—")").scaled(.caption2).foregroundStyle(theme.muted).padding(.top, 8)
                    }
                    .padding()
                }
                .background(theme.bg.ignoresSafeArea())
                .navigationTitle("Contre-indications")
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Fermer") { showCI = false } } }
            }.edgeSwipeBack()
        }
    }
    var textContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if item.category == "pharma" {
                    MedicationHeader(item: item, onCI: ciItems.isEmpty ? nil : { showCI = true })
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title).scaled(.title2, weight: .heavy).foregroundStyle(theme.ink)
                        if let alias = item.alias {
                            Text(alias).scaled(.caption, weight: .bold).foregroundStyle(theme.muted)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.panel)
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color(hex: 0x8B959C)))
                }

                if let page = item.page {
                    Text("Source : MULOT niveau \(settings.level) · p. \(page)").scaled(.caption2).foregroundStyle(theme.muted)
                }
                if item.id == "visages" { Image("PainFacesSource").resizable().scaledToFit().padding(8).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 10)) }
                ForEach(item.sections) { s in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(s.title).scaled(.subheadline, weight: .bold).foregroundStyle(theme.accent)
                        ForEach(s.items, id: \.self) { i in
                            HStack(alignment: .top, spacing: 8) {
                                Circle().fill(theme.muted).frame(width: 5, height: 5).padding(.top, 7)
                                Text(i).scaled(.body)
                            }
                        }
                    }
                }
                if let extra = item.extra, !extra.isEmpty {
                    ForEach(extra) { e in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(e.title).scaled(.subheadline, weight: .bold).foregroundStyle(theme.accent)
                            if let text = e.text { Text(text).scaled(.body) }
                            if let headers = e.headers, let rows = e.rows {
                                VStack(spacing: 0) {
                                    HStack(spacing: 0) {
                                        ForEach(headers, id: \.self) { h in
                                            Text(h).scaled(.caption2, weight: .bold).frame(maxWidth: .infinity, alignment: .leading).padding(8).background(theme.soft)
                                        }
                                    }
                                    ForEach(rows.indices, id: \.self) { i in
                                        HStack(spacing: 0) {
                                            ForEach(rows[i].indices, id: \.self) { column in
                                                Text(rows[i][column].value).scaled(.caption2).frame(maxWidth: .infinity, alignment: .leading).padding(8)
                                            }
                                        }
                                        Divider().background(theme.line)
                                    }
                                }
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.line))
                            }
                        }
                    }
                }
                if let note = item.note, !note.isEmpty {
                    Text(note).scaled(.footnote).foregroundStyle(theme.muted)
                        .padding(10).background(theme.soft).clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding()
        }

    }

}

// MARK: - Révisions (cartes mémoire)

struct MAPSView: View {
    @EnvironmentObject var settings: AppSettings
    @State private var showPDF = false
    @State private var selectedChapter = 0
    @State private var enlargedTable: PharmaTable?
    var theme: Theme { Theme(settings: settings) }
    private struct PharmaTable: Identifiable {
        let page: Int
        var id: Int { page }
    }
    private struct Chapter: Identifiable {
        let id: Int
        let title: String
        let lines: [String]
    }
    private var chapters: [Chapter] {
        guard let url = "Data/maps-v1.4-manuel.txt".bundleURL,
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        var result: [Chapter] = []
        var title = ""
        var lines: [String] = []
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("CHAPITRE ") {
                if !title.isEmpty { result.append(Chapter(id: result.count, title: title, lines: lines)) }
                title = line.components(separatedBy: "   (page").first ?? line
                lines = []
            } else if !title.isEmpty && !line.isEmpty && !line.hasPrefix("####") && !line.hasPrefix("====") {
                lines.append(contentsOf: readableLines(line))
            }
        }
        if !title.isEmpty { result.append(Chapter(id: result.count, title: title, lines: lines)) }
        return result
    }
    private func readableLines(_ line: String) -> [String] {
        guard line.count > 420, !line.hasPrefix("##"), !line.hasPrefix("**") else { return [line] }
        let sentences = line.replacingOccurrences(of: "(?<=[.!?]) +(?=[A-ZÀÉÈÊÎÔ])", with: "\n", options: .regularExpression)
            .components(separatedBy: "\n")
        var paragraphs: [String] = []
        var paragraph = ""
        for sentence in sentences {
            if paragraph.count + sentence.count > 360 && !paragraph.isEmpty {
                paragraphs.append(paragraph)
                paragraph = ""
            }
            paragraph += (paragraph.isEmpty ? "" : " ") + sentence
        }
        if !paragraph.isEmpty { paragraphs.append(paragraph) }
        return paragraphs
    }
    private func figure(for line: String) -> (Int, String)? {
        let figures: [(String, Int, String)] = [
            ("Triangle d’évaluation pédiatrique", 17, "Triangle d’évaluation pédiatrique"),
            ("Les neuf cadrans de l’abdomen", 28, "Repères abdominaux"),
            ("Traumatisé crânien Grave", 31, "Anatomie du crâne"),
            ("L’hémostase, une incroyable", 38, "Les étapes de l’hémostase"),
            ("Physiologie de l’hémostase", 39, "Réparation du vaisseau"),
            ("La première phase de l’hémostase", 40, "Hémostase primaire, secondaire et fibrinolyse"),
            ("Phases de la capnographie", 57, "Courbe de capnographie"),
            ("Circulation systémique", 62, "Circulation générale et pulmonaire"),
            ("Les cavités du cœur", 64, "Anatomie du cœur"),
            ("La régulation cardiaque", 66, "Retour veineux et valvules"),
            ("Les artères", 72, "Structure des vaisseaux"),
            ("Physiologie de la femme enceinte", 78, "Circulation maternelle et fœtale"),
            ("Pré-éclampsie et éclampsie", 86, "Placenta et prééclampsie")
        ]
        guard let match = figures.first(where: { line.localizedCaseInsensitiveContains($0.0) }) else { return nil }
        return (match.1, match.2)
    }
    @ViewBuilder private func figureView(_ page: Int, title: String) -> some View {
        if let url = "Data/maps-figure-\(page).png".bundleURL,
           let image = UIImage(contentsOfFile: url.path) {
            VStack(alignment: .leading, spacing: 8) {
                Image(uiImage: image).resizable().scaledToFit()
                    .frame(maxWidth: .infinity).background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                Text("\(title) · MAPS p. \(page)")
                    .scaled(.caption).foregroundStyle(theme.muted)
            }.padding(.vertical, 10)
        }
    }
    private func abcdeColor(_ letter: String) -> Color {
        switch letter {
        case "X": return Color(hex: 0xB52D3A)
        case "A": return Color(hex: 0xC46B24)
        case "B": return Color(hex: 0x2879A6)
        case "C": return Color(hex: 0x9B484E)
        case "D": return Color(hex: 0x7155A3)
        case "E": return Color(hex: 0x398267)
        default: return theme.accent
        }
    }
    @ViewBuilder private func row(_ line: String) -> some View {
        if line.hasPrefix("## ") || line.hasPrefix("### ") {
            let heading = String(line.drop(while: { $0 == "#" || $0 == " " }))
            let letter = String(heading.prefix(1))
            if "XABCDE".contains(letter) && heading.dropFirst().hasPrefix(" :") {
                HStack(alignment: .top, spacing: 12) {
                    Text(letter).scaled(.headline, weight: .heavy)
                        .foregroundStyle(.white).frame(width: 36, height: 36)
                        .background(abcdeColor(letter)).clipShape(RoundedRectangle(cornerRadius: 9))
                    Text(String(heading.dropFirst(3))).scaled(.headline, weight: .bold)
                        .foregroundStyle(abcdeColor(letter)).frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(12).background(abcdeColor(letter).opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.top, 12)
            } else {
                Text(heading).scaled(line.hasPrefix("###") ? .headline : .title3, weight: .bold)
                    .foregroundStyle(theme.accent).padding(.top, 16)
            }
        } else if line.hasPrefix("**") && line.hasSuffix("**") {
            Text(String(line.dropFirst(2).dropLast(2)))
                .scaled(.body, weight: .bold).foregroundStyle(theme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12).background(theme.accent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        } else if line.contains("OBLIGATOIRE") || line.hasPrefix("ATTENTION") || line.hasPrefix("A NOTER") {
            Label(line, systemImage: "exclamationmark.circle.fill")
                .scaled(.body, weight: .semibold).foregroundStyle(Color(hex: 0x9B484E))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12).background(Color(hex: 0x9B484E).opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        } else if line.hasPrefix("•") || line.hasPrefix("o ") {
            HStack(alignment: .top, spacing: 8) {
                Circle().fill(theme.accent).frame(width: 5, height: 5).padding(.top, 8)
                Text(String(line.dropFirst(line.hasPrefix("•") ? 1 : 2)).trimmingCharacters(in: .whitespaces))
                    .scaled(.body).textSelection(.enabled)
            }.padding(.leading, line.hasPrefix("o ") ? 16 : 0)
        } else {
                Text(line).scaled(.body).lineSpacing(5).frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                Button { showPDF = true } label: {
                    Label("Ouvrir le PDF original", systemImage: "doc.richtext")
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                Text("Manuel de l’Apprenant · MAP’S")
                    .scaled(.title2, weight: .bold)
                Text("Lecture par chapitres avec les principaux schémas du manuel. Le PDF conserve la mise en page complète.")
                    .scaled(.footnote).foregroundStyle(theme.muted)
                Text("Chapitres").scaled(.headline, weight: .semibold)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(chapters.indices, id: \.self) { index in
                            let name = chapters[index].title.replacingOccurrences(
                                of: "^CHAPITRE [0-9]+ — ", with: "", options: .regularExpression)
                            Button { selectedChapter = index } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(String(format: "%02d", index + 1))
                                        .scaled(.caption, weight: .bold)
                                        .foregroundStyle(selectedChapter == index ? .white.opacity(0.8) : theme.muted)
                                    Text(name.localizedCapitalized)
                                        .scaled(.subheadline, weight: .semibold)
                                        .lineLimit(2)
                                        .frame(width: 150, height: 38, alignment: .topLeading)
                                }
                                .frame(width: 150, alignment: .leading).padding(12)
                                .background(selectedChapter == index ? theme.accent : theme.panel)
                                .foregroundStyle(selectedChapter == index ? .white : theme.ink)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(selectedChapter == index ? theme.accent : theme.line))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Chapitre \(index + 1), \(name)")
                        }
                    }
                }
                if chapters.indices.contains(selectedChapter) {
                    Text(chapters[selectedChapter].title).scaled(.title3, weight: .bold)
                        .foregroundStyle(theme.ink)
                    if chapters[selectedChapter].title.contains("PHARMACOLOGIE") {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Repères de pharmacocinétique").scaled(.headline, weight: .bold)
                            Text("La pharmacocinétique décrit le devenir du médicament dans l’organisme : absorption, biodisponibilité, distribution, métabolisme et excrétion.")
                            Text("La biodisponibilité (F) est la fraction de la dose qui atteint la circulation sanguine sous forme inchangée.")
                            Text("La demi-vie d’élimination (t½) est le temps nécessaire pour réduire de moitié la concentration plasmatique.")
                        }
                        .scaled(.body).frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16).background(theme.panel)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        Text("Les tableaux ci-dessous reproduisent ceux du manuel original pour préserver les colonnes, les présentations et les effets des médicaments.")
                            .scaled(.footnote).foregroundStyle(theme.muted)
                        ForEach(110...118, id: \.self) { page in
                            if let url = "Data/maps-pharmacologie-\(page).jpg".bundleURL,
                               let image = UIImage(contentsOfFile: url.path) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text("Tableau \(page - 109)")
                                            .scaled(.headline, weight: .semibold)
                                        Spacer()
                                        Button { enlargedTable = PharmaTable(page: page) } label: {
                                            Image(systemName: "magnifyingglass")
                                                .font(.headline).frame(width: 36, height: 36)
                                        }
                                        .buttonStyle(.bordered)
                                        .accessibilityLabel("Agrandir le tableau \(page - 109) en paysage")
                                    }
                                    ScrollView(.horizontal) {
                                        Image(uiImage: image)
                                            .resizable().scaledToFit()
                                            .frame(width: 920)
                                            .background(.white)
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                .padding(12).background(theme.panel)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    } else {
                        if selectedChapter == 3 { figureView(57, title: "Courbe de capnographie") }
                        LazyVStack(alignment: .leading, spacing: 10) {
                            ForEach(Array(chapters[selectedChapter].lines.enumerated()), id: \.offset) { _, line in
                                row(line)
                                if let figure = figure(for: line) {
                                    figureView(figure.0, title: figure.1)
                                }
                            }
                        }
                        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }.padding()
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle("MAPS")
        .fullScreenCover(item: $enlargedTable) { table in
            PharmaTableFullscreen(page: table.page)
        }
        .sheet(isPresented: $showPDF) {
            NavigationStack {
                if let url = "PDFs/maps-v1.4.pdf".bundleURL {
                    PDFViewer(url: url).navigationTitle("MAPS · PDF")
                        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Fermer") { showPDF = false } } }
                }
            }.pisuAppearance().edgeSwipeBack()
        }
    }
}

private struct PharmaTableFullscreen: View {
    @Environment(\.dismiss) private var dismiss
    let page: Int
    @State private var zoom: CGFloat = 1

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topTrailing) {
                Color.black.ignoresSafeArea()
                if let url = "Data/maps-pharmacologie-\(page).jpg".bundleURL,
                   let image = UIImage(contentsOfFile: url.path) {
                    ScrollView([.horizontal, .vertical]) {
                        Image(uiImage: image)
                            .resizable().scaledToFit()
                            .frame(width: max(geometry.size.width, 900) * zoom)
                            .padding(24)
                    }
                    .gesture(MagnificationGesture().onChanged { zoom = min(max($0, 1), 3) })
                }
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.headline).foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.black.opacity(0.7), in: Circle())
                }
                .accessibilityLabel("Fermer le tableau agrandi")
                .padding(12)
            }
        }
        .onAppear { setOrientation(.landscape) }
        .onDisappear { setOrientation(.portrait) }
    }

    private func setOrientation(_ orientation: UIInterfaceOrientationMask) {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientation))
    }
}

struct RevisionsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }

    @State private var selectedCategories = Set(revisionCards.map(\.category))
    @State private var mapsExpanded = false
    @State private var protocolsExpanded = false
    @State private var queue: [RevisionCard] = []
    @State private var current: RevisionCard?
    @State private var revealed = false
    @State private var done = 0
    @State private var dueDates: [String: Double] = UserDefaults.standard.dictionary(forKey: "pisu-revision-due-dates") as? [String: Double] ?? [:]
    @State private var ratings: [String: Int] = UserDefaults.standard.dictionary(forKey: "pisu-revision-ratings") as? [String: Int] ?? [:]
    @State private var now = Date()
    @State private var showResetConfirmation = false
    @State private var showStatistics = false

    private var categories: [String] { Array(Set(revisionCards.map(\.category))).sorted() }
    private var mapsCategories: [String] { categories.filter { $0.hasPrefix("MAPS · ") } }
    private var protocolCategories: [String] { categories.filter { $0.hasPrefix("Protocoles · ") } }
    private var otherCategories: [String] { categories.filter { !$0.hasPrefix("MAPS · ") && !$0.hasPrefix("Protocoles · ") } }
    private var allMAPSSelected: Bool { mapsCategories.allSatisfy { selectedCategories.contains($0) } }
    private var allProtocolsSelected: Bool { protocolCategories.allSatisfy { selectedCategories.contains($0) } }
    var cards: [RevisionCard] { revisionCards.filter { selectedCategories.contains($0.category) } }
    private var dueCards: [RevisionCard] {
        return cards.filter { dueDates[$0.id, default: 0] <= now.timeIntervalSince1970 }
    }
    private var difficultCards: [RevisionCard] {
        revisionCards.filter { (ratings[$0.id] ?? 4) <= 1 }
    }
    private var masteredCards: [RevisionCard] {
        revisionCards.filter { (ratings[$0.id] ?? -1) >= 2 }
    }
    private func gradeColor(_ name: String) -> Color {
        switch name {
        case "Encore": return Color(hex: 0xB52D3A)
        case "Difficile": return Color(hex: 0xB96920)
        case "Bien": return Color(hex: 0x2879A6)
        default: return Color(hex: 0x267B59)
        }
    }

    private func toggle(_ category: String) {
        if selectedCategories.contains(category) { selectedCategories.remove(category) }
        else { selectedCategories.insert(category) }
    }

    private func categoryRow(_ category: String, indented: Bool = false) -> some View {
        Button { toggle(category) } label: {
            HStack(spacing: 12) {
                Image(systemName: selectedCategories.contains(category) ? "checkmark.square.fill" : "square")
                    .font(.title3).foregroundStyle(theme.accent)
                Text(indented ? String(category.components(separatedBy: " · ").last ?? category) : category)
                    .scaled(.body, weight: .semibold).foregroundStyle(theme.ink)
                Spacer()
                Text("\(revisionCards.filter { $0.category == category }.count)")
                    .scaled(.caption).foregroundStyle(theme.muted)
            }
            .padding(14).background(theme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.leading, indented ? 20 : 0)
        }.buttonStyle(FullSurfaceButtonStyle())
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let card = current {
                    Spacer()
                    VStack(spacing: 18) {
                        Text(card.category.uppercased()).scaled(.caption2, weight: .heavy).foregroundStyle(theme.muted)
                        Text(card.question).scaled(.title3, weight: .bold).multilineTextAlignment(.center)
                        if revealed {
                            Divider()
                            Text(card.answer).scaled(.body).multilineTextAlignment(.center)
                            Text(card.source).scaled(.caption2).foregroundStyle(theme.muted)
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity)
                    .background(theme.panel)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.line))
                    .padding()

                    if revealed {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))], spacing: 8) {
                            grade("Encore", "arrow.counterclockwise")
                            grade("Difficile", "exclamationmark.triangle")
                            grade("Bien", "checkmark")
                            grade("Facile", "star.fill")
                        }
                        .padding(.horizontal)
                    } else {
                        Button { revealed = true } label: { Text("Afficher la réponse")
                            .scaled(.body, weight: .bold)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .background(theme.accent).foregroundStyle(theme.onAccent)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .padding(.horizontal)
                            .contentShape(Rectangle())
                        }
                    }
                    Text("\(done) réponse(s) · \(queue.count + 1) carte(s) dans cette séance")
                        .scaled(.caption).foregroundStyle(theme.muted).padding()
                    Spacer()
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Que voulez-vous réviser ?").scaled(.title3, weight: .bold)
                            HStack {
                                Button("Tout cocher") { selectedCategories = Set(categories) }
                                Spacer()
                                Button("Tout décocher") { selectedCategories.removeAll() }
                            }.scaled(.footnote, weight: .semibold)
                            ForEach(otherCategories, id: \.self) { category in
                                categoryRow(category)
                            }
                            HStack(spacing: 0) {
                                Button {
                                    if allProtocolsSelected { selectedCategories.subtract(protocolCategories) }
                                    else { selectedCategories.formUnion(protocolCategories) }
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: allProtocolsSelected ? "checkmark.square.fill" : selectedCategories.isDisjoint(with: protocolCategories) ? "square" : "minus.square.fill")
                                            .font(.title3).foregroundStyle(theme.accent)
                                        Text("Protocoles · Tout").scaled(.body, weight: .semibold).foregroundStyle(theme.ink)
                                        Spacer()
                                        Text("\(revisionCards.filter { protocolCategories.contains($0.category) }.count)")
                                            .scaled(.caption).foregroundStyle(theme.muted)
                                    }.padding(14)
                                }.buttonStyle(FullSurfaceButtonStyle())
                                Button { protocolsExpanded.toggle() } label: {
                                    Image(systemName: protocolsExpanded ? "chevron.up" : "chevron.down")
                                        .frame(width: 48, height: 48).contentShape(Rectangle())
                                }.accessibilityLabel(protocolsExpanded ? "Masquer les thèmes Protocoles" : "Afficher les thèmes Protocoles")
                            }
                            .background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 12))
                            if protocolsExpanded {
                                ForEach(protocolCategories, id: \.self) { category in
                                    categoryRow(category, indented: true)
                                }
                            }
                            HStack(spacing: 0) {
                                Button {
                                    if allMAPSSelected { selectedCategories.subtract(mapsCategories) }
                                    else { selectedCategories.formUnion(mapsCategories) }
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: allMAPSSelected ? "checkmark.square.fill" : selectedCategories.isDisjoint(with: mapsCategories) ? "square" : "minus.square.fill")
                                            .font(.title3).foregroundStyle(theme.accent)
                                        Text("MAPS · Tout").scaled(.body, weight: .semibold).foregroundStyle(theme.ink)
                                        Spacer()
                                        Text("\(revisionCards.filter { mapsCategories.contains($0.category) }.count)")
                                            .scaled(.caption).foregroundStyle(theme.muted)
                                    }
                                    .padding(14)
                                }.buttonStyle(FullSurfaceButtonStyle())
                                Button { mapsExpanded.toggle() } label: {
                                    Image(systemName: mapsExpanded ? "chevron.up" : "chevron.down")
                                        .frame(width: 48, height: 48).contentShape(Rectangle())
                                }.accessibilityLabel(mapsExpanded ? "Masquer les thèmes MAPS" : "Afficher les thèmes MAPS")
                            }
                            .background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 12))
                            if mapsExpanded {
                                ForEach(mapsCategories, id: \.self) { category in
                                    categoryRow(category, indented: true)
                                }
                            }
                        }
                        .padding()
                    }
                    VStack(spacing: 8) {
                        Text("\(dueCards.count) à réviser maintenant sur \(cards.count) sélectionnées · ordre mélangé")
                            .scaled(.footnote).foregroundStyle(theme.muted)
                        Text("Encore : immédiat · Difficile : 10 min · Bien : 1 jour · Facile : 3 jours")
                            .scaled(.caption).foregroundStyle(theme.muted).multilineTextAlignment(.center)
                        Button { start() } label: {
                            Text("Démarrer la révision")
                                .scaled(.body, weight: .bold)
                                .frame(maxWidth: .infinity, minHeight: 54)
                                .background(theme.accent).foregroundStyle(theme.onAccent)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(dueCards.isEmpty)
                        .opacity(dueCards.isEmpty ? 0.5 : 1)
                        Button { showStatistics = true } label: {
                            Label("Voir mes statistiques", systemImage: "chart.bar.fill")
                                .scaled(.footnote, weight: .semibold)
                        }.padding(.top, 6)
                    }.padding()
                }
            }
            .background(theme.bg.ignoresSafeArea())
            .navigationTitle("Révisions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .principal) { Label("Révisions", systemImage: "brain").font(.headline).foregroundStyle(theme.accent) } }
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { dismiss() } label: { Image(systemName: "chevron.left").accessibilityLabel("Retour") } } }
            .sheet(isPresented: $showStatistics) { statisticsSheet }
            .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { now = $0 }
        }
    }

    private func start() {
        guard !dueCards.isEmpty else { return }
        now = Date()
        let alreadyStudied = dueCards.filter { dueDates[$0.id] != nil }.shuffled()
            .sorted { ratings[$0.id, default: 4] < ratings[$1.id, default: 4] }
        let newCards = dueCards.filter { dueDates[$0.id] == nil }.shuffled()
        queue = alreadyStudied + newCards
        done = 0
        next()
    }

    private func next() {
        current = queue.isEmpty ? nil : queue.removeFirst()
        revealed = false
        if current == nil { done = 0 }
    }

    private func grade(_ name: String, _ icon: String) -> some View {
        Button {
            guard let card = current else { return }
            let delay: TimeInterval
            switch name {
            case "Encore": delay = 0
            case "Difficile": delay = 10 * 60
            case "Bien": delay = 24 * 60 * 60
            default: delay = 3 * 24 * 60 * 60
            }
            dueDates[card.id] = Date().addingTimeInterval(delay).timeIntervalSince1970
            ratings[card.id] = ["Encore": 0, "Difficile": 1, "Bien": 2, "Facile": 3][name] ?? 3
            UserDefaults.standard.set(dueDates, forKey: "pisu-revision-due-dates")
            UserDefaults.standard.set(ratings, forKey: "pisu-revision-ratings")
            done += 1
            if name == "Encore" { queue.insert(card, at: 0) }
            next()
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                Text(name).scaled(.footnote, weight: .bold)
            }
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(gradeColor(name)).foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(FullSurfaceButtonStyle())
    }

    private var statisticsSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 10) {
                        statisticTile("À retravailler", count: difficultCards.count, color: gradeColor("Encore"))
                        statisticTile("Bien acquises", count: masteredCards.count, color: gradeColor("Facile"))
                    }
                    Text("Statut fondé sur la dernière réponse donnée à chaque carte.")
                        .scaled(.footnote).foregroundStyle(theme.muted)
                    statisticsSection("À retravailler", cards: difficultCards, color: gradeColor("Encore"))
                    statisticsSection("Ce qui va bien", cards: masteredCards, color: gradeColor("Facile"))
                    Button(role: .destructive) { showResetConfirmation = true } label: {
                        Label("Remettre à zéro la progression", systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.bordered)
                    .padding(.top, 10)
                }.padding()
            }
            .background(theme.bg.ignoresSafeArea())
            .navigationTitle("Mes statistiques")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Fermer") { showStatistics = false } } }
            .confirmationDialog("Remettre à zéro toutes les échéances des cartes ?", isPresented: $showResetConfirmation) {
                Button("Tout remettre à zéro", role: .destructive) {
                    dueDates.removeAll()
                    ratings.removeAll()
                    UserDefaults.standard.removeObject(forKey: "pisu-revision-due-dates")
                    UserDefaults.standard.removeObject(forKey: "pisu-revision-ratings")
                    queue.removeAll(); current = nil; done = 0
                    showStatistics = false
                }
            }
        }.pisuAppearance().edgeSwipeBack()
    }

    private func statisticTile(_ title: String, count: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(count)").scaled(.title, weight: .bold).foregroundStyle(color)
            Text(title).scaled(.footnote, weight: .semibold).foregroundStyle(theme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(14)
        .background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func statisticsSection(_ title: String, cards: [RevisionCard], color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).scaled(.headline, weight: .bold).foregroundStyle(color)
            if cards.isEmpty {
                Text("Aucune carte pour le moment.").scaled(.footnote).foregroundStyle(theme.muted)
            } else {
                ForEach(Array(cards.prefix(12))) { card in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(card.question).scaled(.footnote, weight: .semibold)
                        Text(card.category).scaled(.caption).foregroundStyle(theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12).background(theme.panel)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                if cards.count > 12 {
                    Text("Et \(cards.count - 12) autre(s) carte(s).")
                        .scaled(.caption).foregroundStyle(theme.muted)
                }
            }
        }
    }
}

// MARK: - Favoris

struct FavoritesView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    @State private var selected = Set(UserDefaults.standard.stringArray(forKey: "pisu-favorites") ?? ["acr", "hypoglycemie", "bilan:primaire-adulte"])
    var entries: [(String, String)] {
        store.protocols.map { ($0.id, $0.title) } + store.bilans.filter { $0.population != "child" }.map { ("bilan:" + $0.id, $0.title) } + store.fiches.map { ("fiche:" + $0.id, $0.title) } + store.references.map { ("reference:" + $0.id, $0.title) }
    }
    var body: some View {
        NavigationStack {
            List {
                ForEach(entries, id: \.0) { id, title in
                    Button {
                        if selected.contains(id) { selected.remove(id) } else { selected.insert(id) }
                        UserDefaults.standard.set(selected.sorted(), forKey: "pisu-favorites")
                    } label: {
                        HStack { Image(systemName: selected.contains(id) ? "checkmark.circle.fill" : "circle"); Text(title); Spacer() }.frame(minHeight: 44)
                    }.foregroundStyle(Theme(settings: settings).ink)
                }
            }.navigationTitle("Favoris")
                .toolbar { ToolbarItem(placement: .topBarLeading) { Button { dismiss() } label: { Image(systemName: "chevron.left") } } }
        }
    }
}

// MARK: - Réglages

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var settings: AppSettings
    @State private var confirmClear = false
    var theme: Theme { Theme(settings: settings) }
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScreenHeader(title: "Réglages", subtitle: nil, onBack: { dismiss() })
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        settingsSection("Mon niveau") {
                            Picker("Mon niveau", selection: $settings.level) { ForEach(1...3, id: \.self) { Text("\($0)").tag($0) } }.pickerStyle(.segmented)
                            Text("Protocoles et posologies adaptés au niveau sélectionné. Changer de niveau efface les saisies des calculettes.").scaled(.caption).foregroundStyle(theme.muted)
                        }
                        settingsSection("Apparence") {
                            Toggle("Mode nuit", isOn: $settings.night).frame(minHeight: 44)
                            Divider().overlay(theme.line)
                            Text("Taille du texte · \(Int(settings.textScale * 100)) %").scaled(.body)
                            Slider(value: $settings.textScale, in: 1...1.45, step: 0.05)
                        }
                        settingsSection("Accessibilité") {
                            Toggle("Mode daltonien", isOn: $settings.colorBlind).frame(minHeight: 44)
                            Divider().overlay(theme.line)
                            Toggle("Cibles tactiles larges", isOn: $settings.largeTargets).frame(minHeight: 44)
                            Divider().overlay(theme.line)
                            Toggle("Réduire les animations", isOn: $settings.reduceMotion).frame(minHeight: 44)
                        }
                        settingsSection("Intervention sauvegardée") {
                            Button(role: .destructive) { confirmClear = true } label: {
                                Label("Effacer le suivi, les chronos et les saisies", systemImage: "trash").scaled(.footnote).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(Rectangle())
                            }.foregroundStyle(settings.night ? Color(hex: 0xFF9B9B) : Color(hex: 0xB52D3A))
                        }
                    }.padding(16)
                }
            }.background(theme.bg).toolbar(.hidden, for: .navigationBar)
                .confirmationDialog("Effacer l’intervention sauvegardée ?", isPresented: $confirmClear, titleVisibility: .visible) { Button("Effacer", role: .destructive) { InterventionStore.shared.clear() } }
        }.pisuAppearance()
    }
    func settingsSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).scaled(.caption, weight: .bold).foregroundStyle(theme.muted)
            VStack(alignment: .leading, spacing: 14, content: content).frame(maxWidth: .infinity, alignment: .leading).padding(16).background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.line))
        }
    }
}

// MARK: - À propos

struct AboutView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    var theme: Theme { Theme(settings: settings) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("PISU").scaled(.largeTitle, weight: .heavy)
                        Text("Protocoles Infirmiers de Soins d'Urgence · SDMIS").scaled(.body).foregroundStyle(theme.muted)
                        Text("Maquette fonctionnelle — non destinée à la prise en charge.").scaled(.caption, weight: .bold).foregroundStyle(theme.accent)
                    }
                    Text("Sur une idée originale de l'infirmier Capitaine Yanis Bougonna").scaled(.body)
                    Text("Infirmier Lieutenant Baptiste Miceli").scaled(.headline, weight: .bold)
                    Link("baptiste.miceli@sdmis.fr", destination: URL(string: "mailto:baptiste.miceli@sdmis.fr")!)
                    Divider().background(theme.line)
                    Text("Source documentaire").scaled(.caption, weight: .bold).foregroundStyle(theme.muted)
                    Text("MULOT niveau \(settings.level), document fourni de 170 pages, édition 2026, mention de validation du 04/12/2025.").scaled(.body)
                    if let url = "PDFs/mulot-niveau-\(settings.level).pdf".bundleURL { NavigationLink("Consulter le document complet d’origine") { PDFPageView(url: url) } }
                    Text("Contenu embarqué").scaled(.caption, weight: .bold).foregroundStyle(theme.muted)
                    Text("\(store.protocols.count) protocoles · \(store.bilans.count) bilans · \(store.fiches.count) fiches techniques · \(store.references.count) références · calculettes de posologies.").scaled(.body)
                    ForEach(store.notes, id: \.self) { Text($0).scaled(.footnote).foregroundStyle(theme.muted) }
                    Text("Fonctionne hors réseau : tout le contenu est embarqué dans l'app.").scaled(.footnote).foregroundStyle(theme.muted)
                }
                .padding()
            }
            .background(theme.bg.ignoresSafeArea())
            .navigationTitle("À propos")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { dismiss() } label: { Image(systemName: "chevron.left").accessibilityLabel("Retour") } } }
        }
    }
}

struct PharmacologyListView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings
    @State private var query = ""
    var items: [ReferenceItem] { store.references.filter { $0.category == "pharma" && (query.isEmpty || $0.title.contains(query) || ($0.alias ?? "").contains(query)) } }
    var body: some View {
        List(items) { item in
            NavigationLink { ReferenceDetailView(item: item) } label: {
                VStack(alignment: .leading, spacing: 4) { Text(item.title).scaled(.body, weight: .semibold); if let alias = item.alias, !alias.isEmpty { Text(alias).scaled(.caption).foregroundStyle(Theme(settings: settings).muted) } }.frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(Rectangle())
            }.listRowBackground(Theme(settings: settings).panel)
        }.searchable(text: $query, prompt: "Molécule ou nom commercial")
            .scrollContentBackground(.hidden).background(Theme(settings: settings).bg)
            .navigationTitle("Pharmacologie").navigationBarTitleDisplayMode(.inline)
    }
}

struct InteractiveScoreView: View {
    @EnvironmentObject var settings: AppSettings
    @StateObject private var intervention = InterventionStore.shared
    let item: ReferenceItem
    let definition: ScoreDefinition
    var theme: Theme { Theme(settings: settings) }
    var timeKey: String { "score|\(settings.level)|\(item.id)|time" }
    var observationTime: Int {
        let saved = Int(intervention.field(timeKey)) ?? definition.observationMinutes.first ?? 1
        return definition.observationMinutes.contains(saved) ? saved : definition.observationMinutes.first ?? 1
    }
    var context: String { "score|\(settings.level)|\(item.id)|" + (definition.observationMinutes.isEmpty ? "" : "time-\(observationTime)|") }
    func key(_ criterion: ScoreCriterion) -> String { context + criterion.id }
    var selections: [String: Int] { Dictionary(uniqueKeysWithValues: definition.criteria.compactMap { criterion in Int(intervention.field(key(criterion))).map { (criterion.id, $0) } }) }
    var completed: Int { definition.completedCount(selections) }
    var result: Int? { definition.total(selections) }
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if !definition.observationMinutes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Temps de cotation · document source").scaled(.caption, weight: .bold).foregroundStyle(theme.muted)
                            HStack(spacing: 6) {
                                ForEach(definition.observationMinutes, id: \.self) { minute in
                                    Button { intervention.setField(timeKey, String(minute)) } label: {
                                        Text("\(minute) min").scaled(.footnote, weight: .bold).frame(maxWidth: .infinity, minHeight: 44)
                                            .foregroundStyle(minute == observationTime ? theme.onAccent : theme.ink)
                                            .background(minute == observationTime ? theme.accent : theme.panel)
                                            .clipShape(RoundedRectangle(cornerRadius: 10)).contentShape(Rectangle())
                                    }
                                }
                            }
                        }
                    }
                    if item.id == "apgar", let note = item.note, !note.isEmpty { Text(note).scaled(.caption).padding(12).frame(maxWidth: .infinity, alignment: .leading).background(Color.yellow.opacity(0.14)).clipShape(RoundedRectangle(cornerRadius: 10)) }
                    if let population = item.extra?.first(where: { $0.title == "Population indiquée" })?.text { Text(population).scaled(.caption).foregroundStyle(theme.muted) }
                    if item.id == "visages" {
                        Text("Enfants de 4 à 6 ans · illustrations du document original").scaled(.caption).foregroundStyle(theme.muted)
                        faceChoices
                    } else {
                        ForEach(Array(definition.criteria.enumerated()), id: \.element.id) { index, criterion in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("\(index + 1). \(criterion.title)").scaled(.subheadline, weight: .bold)
                                    Spacer()
                                    if let points = selections[criterion.id], criterion.options.contains(where: { $0.points == points }) { Text("\(points) pt\(points == 1 ? "" : "s")").scaled(.caption, weight: .bold).foregroundStyle(theme.accent) }
                                }
                                ForEach(criterion.options) { option in
                                    let selected = selections[criterion.id] == option.points
                                    Button { intervention.setField(key(criterion), String(option.points)) } label: {
                                        HStack(spacing: 12) {
                                            Text("\(option.points)").scaled(.headline, weight: .bold).frame(width: 32, height: 32)
                                                .foregroundStyle(selected ? theme.onAccent : theme.ink).background(selected ? theme.accent : theme.soft).clipShape(RoundedRectangle(cornerRadius: 8))
                                            Text(option.label).scaled(.body).frame(maxWidth: .infinity, alignment: .leading)
                                            Image(systemName: selected ? "checkmark.circle.fill" : "circle").foregroundStyle(selected ? theme.accent : theme.muted)
                                        }.padding(12).frame(maxWidth: .infinity, minHeight: theme.minTouch)
                                            .foregroundStyle(theme.ink).background(selected ? theme.soft : theme.panel)
                                            .clipShape(RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? theme.accent : theme.line))
                                            .contentShape(Rectangle())
                                    }.buttonStyle(FullSurfaceButtonStyle()).accessibilityLabel("\(criterion.title), \(option.label), \(option.points) points").accessibilityAddTraits(selected ? .isSelected : [])
                                }
                            }
                        }
                    }
                    if let page = item.page { Text("MULOT · p. \(page). Les cotations correspondent à la fiche texte.").scaled(.caption2).foregroundStyle(theme.muted) }
                }.padding(16)
            }
            resultBar
        }.background(theme.bg)
            .onAppear {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("--preview-score-filled") {
                    for criterion in definition.criteria { intervention.setField(key(criterion), String(criterion.options.map(\.points).max() ?? 0)) }
                }
                #endif
            }
    }
    var faceChoices: some View {
        let criterion = definition.criteria[0]
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(criterion.options) { option in
                let selected = selections[criterion.id] == option.points
                Button { intervention.setField(key(criterion), String(option.points)) } label: {
                    VStack(spacing: 8) {
                        Image(option.imageName ?? "").resizable().scaledToFit().frame(height: 75).padding(6).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 10))
                        HStack(spacing: 6) { Text("\(option.points)").scaled(.title3, weight: .bold); if selected { Image(systemName: "checkmark.circle.fill").foregroundStyle(theme.accent) } }
                    }.padding(10).frame(maxWidth: .infinity).foregroundStyle(theme.ink).background(selected ? theme.soft : theme.panel).clipShape(RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? theme.accent : theme.line, lineWidth: selected ? 2 : 1)).contentShape(Rectangle())
                }.buttonStyle(FullSurfaceButtonStyle()).accessibilityLabel("Douleur, visage \(option.points) sur 10").accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
    var resultBar: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(definition.observationMinutes.isEmpty ? "Résultat" : "Résultat · \(observationTime) min").scaled(.caption).foregroundStyle(theme.muted)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(result.map(String.init) ?? "—").scaledFont(size: 32, weight: .bold, design: .rounded)
                    Text("/ \(definition.maximum)").scaled(.title3, weight: .semibold).foregroundStyle(theme.muted)
                }.foregroundStyle(theme.accent)
                if result != nil, definition.id.hasPrefix("glasgow") {
                    Text(definition.criteria.map { "\($0.abbreviation ?? "")\(selections[$0.id] ?? 0)" }.joined(separator: " · ")).scaled(.caption, weight: .bold)
                } else { Text("\(completed) / \(definition.criteria.count) \(definition.criteria.count == 1 ? "critère renseigné" : "critères renseignés")").scaled(.caption).foregroundStyle(theme.muted) }
            }
            Spacer()
            Button {
                for criterion in definition.criteria { intervention.setField(key(criterion), "") }
            } label: { Label("RAZ", systemImage: "arrow.counterclockwise").scaled(.footnote, weight: .bold).padding(.horizontal, 12).frame(minHeight: 48).background(theme.soft).clipShape(RoundedRectangle(cornerRadius: 10)).contentShape(Rectangle()) }.disabled(selections.isEmpty).accessibilityLabel("Réinitialiser cette cotation")
        }.padding(16).background(theme.panel).overlay(alignment: .top) { Rectangle().fill(theme.line).frame(height: 1) }.accessibilityElement(children: .contain)
    }
}

struct NormsListView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var settings: AppSettings
    @State private var query = ""
    var items: [ReferenceItem] { store.references.filter { $0.category == "normes" && (query.isEmpty || $0.title.contains(query) || ($0.alias ?? "").contains(query)) } }
    var body: some View {
        List {
            section("Scores interactifs", items.filter { ScoreDefinition.from($0) != nil })
            section("Normes et tableaux", items.filter { ScoreDefinition.from($0) == nil })
        }.searchable(text: $query, prompt: "Score, échelle ou norme")
            .scrollContentBackground(.hidden).background(Theme(settings: settings).bg)
            .navigationTitle("Normes et échelles").navigationBarTitleDisplayMode(.inline)
    }
    func section(_ title: String, _ references: [ReferenceItem]) -> some View {
        Section {
            ForEach(references) { item in
                NavigationLink { ReferenceDetailView(item: item) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: ScoreDefinition.from(item) != nil ? "slider.horizontal.3" : "list.bullet.rectangle").foregroundStyle(Theme(settings: settings).accent).frame(width: 24)
                        Text(item.title).scaled(.body, weight: .semibold).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    }.contentShape(Rectangle())
                }.listRowBackground(Theme(settings: settings).panel)
            }
        } header: { if !references.isEmpty { Text(title).foregroundStyle(Theme(settings: settings).muted) } }
    }
}
