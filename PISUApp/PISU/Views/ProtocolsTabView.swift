import SwiftUI

struct ProtocolsTabView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var router: Router
    let section: String
    @State private var path: [Protocol] = []
    @State private var lastAmuReset = 0
    @State private var filter = "all"
    @State private var query = ""
    var theme: Theme { Theme(settings: settings) }
    var filtered: [Protocol] { store.protocols.filter { p in p.section == section && (filter == "all" || (filter == "child" ? p.child != nil : p.adult != nil)) && (query.isEmpty || p.title.contains(query) || (p.adult?.code ?? "").contains(query) || (p.child?.code ?? "").contains(query)) } }
    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 10) {
                    TextField("Rechercher un protocole…", text: $query).padding(12).background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 12))
                    if section == "AMU" { Picker("Population", selection: $filter) { Text("Tout").tag("all"); Text("Adultes").tag("adult"); Text("Enfant").tag("child") }.pickerStyle(.segmented) }
                    ForEach(filtered) { p in ProtocolRow(proto: p, population: filter) { router.selectedChild = filter == "child" || p.adult == nil; path.append(p) } }
                }.padding()
            }.background(theme.bg)
                .navigationTitle(section).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarLeading) { Button { router.openHome() } label: { Image(systemName: "house") } } }
                .navigationDestination(for: Protocol.self) { p in ProtocolDetailView(proto: p, initialChild: router.selectedChild) }
                .onChange(of: router.amuReset) { _, value in if section == "AMU" { path.removeAll(); query = ""; lastAmuReset = value } }
                .onAppear {
                    if section == "AMU" && lastAmuReset != router.amuReset { path.removeAll(); query = ""; lastAmuReset = router.amuReset }
                    if let p = router.selectedProtocol, p.section == section { path.append(p); router.selectedProtocol = nil }
                }
                .onChange(of: router.selectedProtocol) { _, p in if let p, p.section == section { path.append(p); router.selectedProtocol = nil } }
        }
    }
}

struct ProtocolDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var router: Router
    @StateObject private var chrono = ChronoModel.shared
    let proto: Protocol
    let initialPage: Int?
    @State private var child: Bool
    @State private var showCalc = false
    @State private var fullscreen = false
    @State private var target: DocumentTarget?
    init(proto: Protocol, initialChild: Bool = false, initialPage: Int? = nil) {
        self.proto = proto; self.initialPage = initialPage
        _child = State(initialValue: proto.adult == nil || (initialChild && proto.child != nil))
    }
    var variant: ProtocolVariant? { child ? proto.child : proto.adult }
    var url: URL? { guard let v = variant else { return nil }; return "PDFs/level-\(settings.level)/\(v.key).pdf".bundleURL }
    var theme: Theme { Theme(settings: settings) }
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }
                Text(proto.title).scaled(.headline, weight: .bold).lineLimit(2)
                Spacer(minLength: 0)
                ChronoToggle()
                Button { settings.night.toggle() } label: { Image(systemName: settings.night ? "sun.max" : "moon").frame(width: 44, height: 44) }
                if store.calc(for: proto.id, child: child) != nil { Button { showCalc = true } label: { Image(systemName: "function").frame(width: 44, height: 44) } }
            }.padding(.horizontal, 6).background(theme.panel)
            if proto.adult != nil && proto.child != nil && !proto.isShared { PopulationPicker(child: $child) }
            else if child { Text("🧒 Enfant").scaled(.caption, weight: .bold).padding(8).frame(maxWidth: .infinity).background(theme.childSoft) }
            InlineChrono()
            if let url, let variant {
                PDFViewer(url: url, variant: variant, initialPage: initialPage, onTarget: { target = $0 })
                    .overlay(alignment: .topTrailing) { Button { fullscreen = true } label: { Image(systemName: "magnifyingglass").font(.title3).frame(width: 48, height: 48).background(theme.panel).clipShape(Circle()) }.padding(10).accessibilityLabel("Afficher le PDF en plein écran") }
            } else { PlaceholderView(systemImage: "doc", title: "Document indisponible pour ce niveau") }
            if proto.id == "acr" { Button("Suivi ACR interactif") { router.acrChild = child; router.showACR = true }.buttonStyle(.borderedProminent).padding(8) }
        }
        .background(theme.bg).toolbar(.hidden, for: .navigationBar).edgeSwipeBack()
        .onAppear {
            remember()
            if InterventionStore.shared.field("resume-tool") == "calculator" && !ProcessInfo.processInfo.arguments.contains("--preview-protocol") { showCalc = true }
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("--preview-calculator") { showCalc = true }
            #endif
        }
        .onChange(of: child) { _, _ in showCalc = false; remember() }
        .onChange(of: settings.level) { _, _ in showCalc = false }
        .sheet(isPresented: $showCalc) { if let entry = store.calc(for: proto.id, child: child) { AppSheet { CalculatorSheet(protocolId: proto.id, child: child, entry: entry).id(settings.level) } } }
        .fullScreenCover(isPresented: $fullscreen) {
            NavigationStack { if let url, let variant { PDFViewer(url: url, variant: variant, initialPage: initialPage, onTarget: { fullscreen = false; target = $0 }).navigationTitle(proto.title).navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .topBarLeading) { Button { fullscreen = false } label: { Image(systemName: "chevron.left") } } } } }
                .edgeSwipeBack()
        }
        .navigationDestination(item: $target) { target in DocumentDestinationView(target: target) }
    }
    func remember() { InterventionStore.shared.snapshot.protocolId = proto.id; InterventionStore.shared.snapshot.pediatric = child }
}

struct DocumentDestinationView: View {
    @EnvironmentObject var store: DataStore
    let target: DocumentTarget
    var body: some View {
        if target.type == "protocol", let p = store.protocols.first(where: { $0.id == target.id }) { ProtocolDetailView(proto: p, initialChild: target.population == "child", initialPage: target.page) }
        else if target.type == "bilan", let b = store.bilans.first(where: { $0.id == target.id }) { BilanDetailView(bilan: b) }
        else if target.type == "technical", let f = store.fiches.first(where: { $0.id == target.id }) { FicheDetailView(fiche: f) }
        else if let r = store.references.first(where: { $0.id == target.id }) { ReferenceDetailView(item: r) }
        else { Text("Document associé indisponible") }
    }
}

struct ChronoToggle: View {
    @StateObject private var chrono = ChronoModel.shared
    @EnvironmentObject var settings: AppSettings
    var body: some View {
        Button { chrono.expanded.toggle() } label: {
            Image(systemName: "stopwatch").frame(width: 44, height: 44)
                .foregroundStyle(chrono.running && !chrono.expanded ? .red : Theme(settings: settings).accent)
                .background(chrono.expanded ? Theme(settings: settings).soft : .clear)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .symbolEffect(.pulse, options: .repeating, isActive: chrono.running && !chrono.expanded && !settings.reduceMotion)
        }.accessibilityLabel(chrono.running ? "Chronomètre en cours" : "Afficher le chronomètre")
    }
}
struct InlineChrono: View {
    @StateObject private var chrono = ChronoModel.shared
    @EnvironmentObject var settings: AppSettings
    var body: some View {
        if chrono.expanded {
            HStack {
                Text(chrono.format(chrono.elapsed)).scaledFont(size: 28, weight: .bold, design: .monospaced)
                Spacer()
                Button { chrono.running ? chrono.stop() : chrono.start() } label: { Image(systemName: chrono.running ? "pause.fill" : "play.fill").frame(width: 48, height: 48) }.accessibilityLabel(chrono.running ? "Pause" : "Démarrer")
                Button { chrono.reset() } label: { Text("RAZ").frame(minWidth: 48, minHeight: 48)
                            .contentShape(Rectangle())
                        }
            }.padding(.horizontal, 14).background(Theme(settings: settings).panel)
        }
    }
}

struct CalculatorSheet: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: DataStore
    @StateObject private var intervention = InterventionStore.shared
    let protocolId: String
    let child: Bool
    let entry: CalcEntry
    @State private var ciDrug: CalcDrug?
    var theme: Theme { Theme(settings: settings) }
    var title: String { store.protocols.first { $0.id == protocolId }?.title ?? "Protocole" }
    var context: String { "level-\(settings.level)|\(protocolId)|\(child ? "child" : "adult")|" }
    func field(_ name: String) -> Binding<String> { Binding(get: { intervention.field(context + name) }, set: { intervention.setField(context + name, $0) }) }
    func number(_ name: String) -> Double? { CalculationEngine.number(intervention.field(context + name)) }
    var rules: [CalcRule] { entry.drugs.flatMap(\.rules) }
    var needsWeight: Bool { rules.contains { r in r.kind == "perkg" || [r.weightGt,r.weightGte,r.weightLt,r.weightLte].contains { $0 != nil } } }
    var needsAge: Bool { rules.contains { r in [r.ageGt,r.ageGte,r.ageLt,r.ageLte].contains { $0 != nil } } }
    var needsSCB: Bool { rules.contains { $0.scbGt != nil || $0.scbLte != nil } }
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Retour au protocole")
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Calculette").scaled(.headline, weight: .bold)
                        Text((child ? "🧒 " : "") + title).scaled(.caption, weight: .bold).padding(child ? 4 : 0).background(child ? theme.childSoft : .clear).foregroundStyle(child ? theme.childAccent : theme.ink)
                        Text("NIVEAU \(settings.level)").scaled(.caption2).foregroundStyle(theme.muted)
                    }
                    Spacer(minLength: 0); ChronoToggle()
                }.padding(.horizontal, 6).background(theme.panel)
                InlineChrono()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Responsabilité de l’infirmier administrant les thérapeutiques. Vérifiez vos doses impérativement.").scaled(.footnote, weight: .bold).padding(12).background(Color.yellow.opacity(0.15)).clipShape(RoundedRectangle(cornerRadius: 10))
                        if intervention.storageError { Text("Sauvegarde locale indisponible.").foregroundStyle(.red) }
                        Text("Volumes calculés uniquement à partir des dilutions précisées dans le protocole.").scaled(.caption).foregroundStyle(theme.muted)
                        if needsWeight { input("Poids · kg", "weight") }
                        if needsAge { input("Âge · mois", "age") }
                        if needsSCB { input("Surface corporelle brûlée · %", "scb") }
                        ForEach(entry.drugs) { drug in
                            VStack(alignment: .leading, spacing: 10) {
                                DrugLabel(drug: drug) { ciDrug = drug }
                                if drug.cumulativeCap != nil || drug.rules.contains(where: { $0.cumulativeCap != nil }) { input("Déjà administré · \(drug.rules.first?.unit ?? "") (0 si aucune dose)", "given-" + drug.id) }
                                ForEach(drug.rules.indices, id: \.self) { i in ruleView(drug.rules[i], drug: drug) }
                                if let note = drug.note, !note.isEmpty { Text(note).scaled(.caption).foregroundStyle(theme.muted) }
                            }.padding(12).background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        if let note = entry.note { Text(note).scaled(.footnote).foregroundStyle(theme.muted) }
                        ForEach(entry.links, id: \.self) { id in
                            if let p = store.protocols.first(where: { $0.id == id }) { NavigationLink(p.title) { ProtocolDetailView(proto: p, initialChild: child) } }
                        }
                    }.padding()
                }
            }.background(theme.bg).toolbar(.hidden, for: .navigationBar)
                .onAppear { intervention.setField("resume-tool", "calculator") }
                .onDisappear { intervention.setField("resume-tool", "protocol") }
                .onChange(of: settings.level) { _, _ in dismiss() }
                .sheet(item: $ciDrug) { drug in DrugContraindicationsView(drug: drug).pisuAppearance() }
        }
    }
    func input(_ title: String, _ key: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).scaled(.footnote, weight: .semibold)
            TextField("Saisir", text: field(key)).keyboardType(.decimalPad).scaled(.title3).padding(12).frame(minHeight: 52).background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 10)).overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.line))
        }
    }
    func ruleView(_ rule: CalcRule, drug: CalcDrug) -> some View {
        let r = CalculationEngine.evaluate(rule, drug: drug, weight: number("weight"), age: number("age"), scb: number("scb"), concentration: nil, given: number("given-" + drug.id))
        return VStack(alignment: .leading, spacing: 6) {
            Text(rule.label).scaled(.subheadline, weight: .bold)
            if let route = rule.route { Text(route).scaled(.caption, weight: .bold).foregroundStyle(theme.muted) }
            if let message = r.message { Text(message).scaled(.footnote).foregroundStyle(theme.muted) }
            if let dose = r.dose {
                Text("\(fmt(dose)) \(rule.unit)").scaled(.title2, weight: .heavy).foregroundStyle(theme.accent)
                if rule.kind == "perkg", let value = rule.value { Text("\(fmt(value)) \(rule.unit)/kg").scaled(.caption) }
                if let volume = r.volume, rule.unit != "mL" { Text("\(fmt(volume)) mL").scaled(.title3, weight: .bold) }
                if let hourly = r.hourly { FlowRateView(hourly: hourly) }
                else if rule.unit == "mL", rule.minutes == nil { Text("Garde-veine / débit lent").scaled(.caption) }
                if r.capped, let cap = rule.cap { Text("Plafond de \(fmt(cap)) \(rule.unit) appliqué.").scaled(.caption, weight: .bold) }
                if let remaining = r.remaining { Text("Reliquat avant cette dose : \(fmt(remaining)) \(rule.unit)").scaled(.caption) }
            }
            if let note = rule.note { Text(note).scaled(.caption).foregroundStyle(theme.muted) }
        }.padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
    }
}
struct FlowRateView: View {
    let hourly: Double
    var body: some View {
        let d = CalculationEngine.drops(hourly: hourly)
        VStack(alignment: .leading, spacing: 4) {
            Text("\(fmt(hourly)) mL/h").scaled(.headline, weight: .bold)
            Text("≈ \(d.minute.formatted(.number.precision(.fractionLength(0...2)))) gouttes/min · ≈ \(d.second.formatted(.number.precision(.fractionLength(0...2)))) gouttes/s").scaled(.caption)
            Text("1 mL = 20 gouttes").scaled(.caption2)
        }
    }
}
struct DrugLabel: View {
    let drug: CalcDrug
    var onCI: () -> Void
    var body: some View {
        let style = medStyle(for: drug.id)
        HStack {
            Text(drug.title).scaled(.headline, weight: .heavy).foregroundStyle(style.fg)
            Spacer()
            Button(action: onCI) { Label("CI", systemImage: "exclamationmark.circle").scaled(.caption, weight: .bold).frame(minWidth: 44, minHeight: 44) }.foregroundStyle(style.fg).accessibilityLabel("Contre-indications de \(drug.title)")
        }.padding(8).background(style.bg).clipShape(RoundedRectangle(cornerRadius: 8)).overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray))
    }
}
struct DrugContraindicationsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var store: DataStore
    let drug: CalcDrug
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    let items = store.references.first(where: { $0.id == drug.id })?.sections.first(where: { $0.title.lowercased().contains("contre-indication") })?.items ?? []
                    ForEach(items, id: \.self) { Text("• " + $0) }
                    if items.isEmpty { Text("Contre-indications non détaillées dans la fiche source. Vérifier la spécialité administrée.") }
                    if let note = store.references.first(where: { $0.id == drug.id })?.note, !note.isEmpty { Text(note).font(.footnote) }
                }.padding()
            }.navigationTitle(drug.title).toolbar { ToolbarItem(placement: .topBarLeading) { Button { dismiss() } label: { Image(systemName: "chevron.left") } } }
        }
    }
}
