import SwiftUI

struct ACRMonitorView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var settings: AppSettings
    @StateObject private var intervention = InterventionStore.shared
    @State private var child: Bool
    @State private var showDSA = false
    @State private var before = ""
    @State private var error = ""
    @State private var analysisAt = Date()
    @State private var confirmReset = false
    init(initialChild: Bool = false) { _child = State(initialValue: initialChild) }
    var theme: Theme { Theme(settings: settings) }
    var session: ACRSession { intervention.session(child: child) }
    var analyses: Int { session.active.filter { $0.action == "dsa" }.count }
    let airway = ["iot", "ml", "iotFailure"]
    let vascular = ["vvp", "ktio", "vvpFailure"]
    func isOpen(_ group: String, _ actions: [String]) -> Bool { session.expanded.contains(group) || !session.active.contains { actions.contains($0.action) } }
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScreenHeader(title: "Suivi ACR", subtitle: nil, onBack: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    PopulationPicker(child: $child)
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Temps écoulé du suivi").scaled(.caption)
                                Text(ChronoModel.shared.format(session.elapsed(at: context.date))).scaledFont(size: 32, weight: .bold, design: .monospaced)
                            }
                            Spacer()
                            if session.startedAt == nil { Button("Démarrer") { intervention.update(child: child) { $0.startedAt = Date() } } }
                        }.padding().background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    Text("Molécules").scaled(.headline, weight: .bold)
                    HStack { event("adrenaline", "Adrénaline"); event("cordarone", "Cordarone") }
                    Text("Horodatage de l’administration ; dose non renseignée.").scaled(.caption).foregroundStyle(theme.muted)
                    Button { analysisAt = Date(); before = analyses == 0 ? "" : String(session.priorAnalyses); error = ""; showDSA = true } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "waveform.path.ecg").font(.title2)
                            VStack(alignment: .leading, spacing: 3) { Text("Analyse DSA").scaled(.headline, weight: .bold); Text(analyses == 0 ? "Enregistrer une analyse" : "Prochaine analyse n° \(session.priorAnalyses + analyses + 1)").scaled(.caption) }
                            Spacer(); Image(systemName: "chevron.right")
                        }.padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 68).foregroundStyle(theme.onAccent).background(theme.accent).clipShape(RoundedRectangle(cornerRadius: 14)).contentShape(Rectangle())
                    }
                    if isOpen("airway", airway) {
                        Text("Voies aériennes").scaled(.headline, weight: .bold)
                        HStack { event("iot", "IOT"); event("ml", "ML") }; event("iotFailure", "Échec IOT")
                    } else { reopen("airway", "Voies aériennes", actions: airway) }
                    if isOpen("vascular", vascular) {
                        Text("Accès vasculaire").scaled(.headline, weight: .bold)
                        HStack { event("ktio", "KTIO"); event("vvp", "VVP") }; event("vvpFailure", "Échec VVP")
                    } else { reopen("vascular", "Accès vasculaire", actions: vascular) }
                    if session.active.filter({ $0.action == "exsufflation" }).count < 2 || session.expanded.contains("exsufflation") { event("exsufflation", "Exsufflation") }
                    else { reopen("exsufflation", "Exsufflation · 2 événements", actions: ["exsufflation"]) }
                    Text("RACS & ECG").scaled(.headline, weight: .bold)
                    HStack { event("racs", "RACS"); event("ecg", "ECG") }
                    HStack { Text("Historique · \(session.active.count)").scaled(.headline); Spacer(); Button("Annuler le dernier") { undo() }.disabled(session.active.isEmpty) }
                    ForEach(session.events.reversed()) { e in
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading) { Text(e.at, style: .time); Text("+ \(ChronoModel.shared.format(e.elapsed))") }.scaled(.caption).foregroundStyle(theme.muted)
                            VStack(alignment: .leading) {
                                Text(e.label).scaled(.body, weight: .bold).strikethrough(e.cancelledAt != nil)
                                if let result = e.result { Text(result == "shock" ? "⚡ Choc" : "Pas choc") }
                                if let date = e.cancelledAt { Text("Annulé à \(date.formatted(date: .omitted, time: .standard))").scaled(.caption) }
                            }
                        }.padding(.vertical, 8).opacity(e.cancelledAt == nil ? 1 : 0.5)
                    }
                    Text("Sauvegardé sur cet appareil. Chrono continu après fermeture. Les suivis adulte et enfant sont séparés.").scaled(.caption).foregroundStyle(theme.muted)
                    Button("Effacer le suivi et repartir à zéro", role: .destructive) { confirmReset = true }
                }.padding()
            }
            }
            .background(theme.bg).toolbar(.hidden, for: .navigationBar)
            .onAppear { intervention.snapshot.monitorOpen = true; intervention.snapshot.pediatric = child }
            .onChange(of: child) { _, value in intervention.snapshot.pediatric = value }
            .onDisappear { intervention.snapshot.monitorOpen = false }
            .confirmationDialog("Effacer ce suivi ACR ?", isPresented: $confirmReset, titleVisibility: .visible) { Button("Effacer", role: .destructive) { intervention.update(child: child) { $0 = ACRSession() } } }
            .sheet(isPresented: $showDSA) { dsaSheet }
            .onAppear {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("--preview-dsa") { analysisAt = Date(); showDSA = true }
                #endif
            }
        }
    }
    func event(_ action: String, _ label: String) -> some View {
        Button { add(action, label) } label: {
            Text(label).scaled(.body, weight: .bold).frame(maxWidth: .infinity, minHeight: 56)
                .foregroundStyle(action == "adrenaline" ? .black : theme.ink)
                .background(action == "adrenaline" ? Color(hex: 0xDEBFDA) : theme.panel)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.line))
        }.buttonStyle(FullSurfaceButtonStyle())
    }
    func reopen(_ group: String, _ title: String, actions: [String]) -> some View {
        Button { intervention.update(child: child) { $0.expanded.insert(group) } } label: {
            HStack { VStack(alignment: .leading) { Text(title); if let last = session.active.last(where: { actions.contains($0.action) }) { Text(last.label).font(.caption) } }; Spacer(); Image(systemName: "plus") }.padding().background(theme.soft).clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
    func add(_ action: String, _ label: String, at: Date = Date(), result: String? = nil) {
        intervention.update(child: child) { s in
            if s.startedAt == nil { s.startedAt = at }
            s.events.append(ACREvent(action: action, label: label, at: at, elapsed: s.elapsed(at: at), result: result))
            if airway.contains(action) { s.expanded.remove("airway") }
            if vascular.contains(action) { s.expanded.remove("vascular") }
            if action == "exsufflation" { s.expanded.remove("exsufflation") }
        }
    }
    func undo() { intervention.update(child: child) { s in if let i = s.events.lastIndex(where: { $0.cancelledAt == nil }) { s.events[i].cancelledAt = Date(); s.expanded = [] } } }
    var dsaSheet: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Analyse DSA").scaled(.title3, weight: .bold)
                    Text("Enregistrer le résultat").scaled(.caption).foregroundStyle(theme.muted)
                }
                Spacer()
                Button { showDSA = false } label: { Image(systemName: "xmark").font(.body.weight(.semibold)).frame(width: 44, height: 44).background(theme.soft).clipShape(Circle()) }.accessibilityLabel("Fermer sans enregistrer")
            }
            if analyses == 0 {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Nombre d’analyses avant celle-ci").scaled(.footnote, weight: .semibold)
                    HStack(spacing: 14) {
                        Button { before = String(max(0, (Int(before) ?? 0) - 1)) } label: { Image(systemName: "minus").frame(width: 48, height: 48).background(theme.soft).clipShape(RoundedRectangle(cornerRadius: 12)) }
                        TextField("0", text: $before).keyboardType(.numberPad).multilineTextAlignment(.center).scaledFont(size: 28, weight: .bold, design: .monospaced).frame(maxWidth: .infinity, minHeight: 56).background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.line))
                        Button { before = String(min(999, (Int(before) ?? 0) + 1)) } label: { Image(systemName: "plus").frame(width: 48, height: 48).background(theme.soft).clipShape(RoundedRectangle(cornerRadius: 12)) }
                    }
                    Text("0 si c’est la première analyse.").scaled(.caption).foregroundStyle(theme.muted)
                }
            } else {
                Text("Analyse n° \(session.priorAnalyses + analyses + 1) · ISP présent n° \(analyses + 1)").scaled(.subheadline, weight: .semibold).padding(12).frame(maxWidth: .infinity, alignment: .leading).background(theme.soft).clipShape(RoundedRectangle(cornerRadius: 12))
            }
            if !error.isEmpty { Text(error).scaled(.caption).foregroundStyle(settings.night ? Color(hex: 0xFF9B9B) : .red) }
            HStack(spacing: 12) {
                Button { saveDSA("shock") } label: {
                    VStack(spacing: 4) { Text("⚡").font(.title2); Text("Choc").scaled(.headline, weight: .bold) }.frame(maxWidth: .infinity, minHeight: 82).foregroundStyle(Color(hex: 0x492C00)).background(Color(hex: 0xFFE0A1)).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                Button { saveDSA("noShock") } label: {
                    VStack(spacing: 4) { Image(systemName: "waveform.path.ecg").font(.title2); Text("Pas choc").scaled(.headline, weight: .bold) }.frame(maxWidth: .infinity, minHeight: 82).foregroundStyle(theme.accent).background(theme.soft).clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }.buttonStyle(FullSurfaceButtonStyle())
            Spacer(minLength: 0)
        }.padding(20).frame(maxWidth: .infinity, alignment: .topLeading).background(theme.bg)
            .presentationDetents([.height(analyses == 0 ? 355 : 265), .large])
            .presentationDragIndicator(.visible).pisuAppearance()
    }
    func saveDSA(_ result: String) {
        if analyses == 0 { guard let n = Int(before), (0...999).contains(n) else { error = "Saisir un entier entre 0 et 999."; return }; intervention.update(child: child) { $0.priorAnalyses = n } }
        let count = analyses + 1
        add("dsa", "Analyse n° \(session.priorAnalyses + count) (ISP présent n° \(count))", at: analysisAt, result: result); showDSA = false
    }
}
