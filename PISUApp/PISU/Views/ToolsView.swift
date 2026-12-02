import SwiftUI
import Combine

// MARK: - Chronomètre d'intervention (compte le temps écoulé + minuteur)

struct ChronoView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var chrono = ChronoModel.shared
    @EnvironmentObject var settings: AppSettings
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()
                Text(chrono.format(chrono.elapsed)).scaledFont(size: 46, weight: .bold, design: .monospaced)
                HStack {
                    Button(chrono.running ? "Pause" : "Démarrer") { chrono.running ? chrono.stop() : chrono.start() }.buttonStyle(.borderedProminent)
                    Button("RAZ") { chrono.reset() }.buttonStyle(.bordered)
                }.controlSize(.large)
                Text("Chronomètre partagé avec les protocoles. Conservé après fermeture.").scaled(.caption)
                Spacer()
            }.padding().frame(maxWidth: .infinity).background(Theme(settings: settings).bg)
                .navigationTitle("Chronomètre")
                .toolbar { ToolbarItem(placement: .topBarLeading) { Button { dismiss() } label: { Image(systemName: "chevron.left") } } }
        }
    }
}

// MARK: - Calculatrice standard

struct StandardCalculatorView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }

    @StateObject private var intervention = InterventionStore.shared
    private var display: String {
        get { intervention.field("basic-display").isEmpty ? "0" : intervention.field("basic-display") }
        nonmutating set { intervention.setField("basic-display", newValue) }
    }
    private var current: Double {
        get { CalculationEngine.number(intervention.field("basic-current")) ?? 0 }
        nonmutating set { intervention.setField("basic-current", String(newValue)) }
    }
    private var pending: Double? {
        get { CalculationEngine.number(intervention.field("basic-pending")) }
        nonmutating set { intervention.setField("basic-pending", newValue.map { String($0) } ?? "") }
    }
    private var op: Character? {
        get { intervention.field("basic-operator").first }
        nonmutating set { intervention.setField("basic-operator", newValue.map { String($0) } ?? "") }
    }
    private var fresh: Bool {
        get { intervention.field("basic-fresh") != "false" }
        nonmutating set { intervention.setField("basic-fresh", String(newValue)) }
    }

    let keys: [[(String, Kind)]] = [
        [("C", .util), ("±", .util), ("%", .util), ("÷", .op)],
        [("7", .digit), ("8", .digit), ("9", .digit), ("×", .op)],
        [("4", .digit), ("5", .digit), ("6", .digit), ("−", .op)],
        [("1", .digit), ("2", .digit), ("3", .digit), ("+", .op)],
        [("0", .digit), (",", .digit), ("=", .eq)],
    ]
    enum Kind { case digit, op, util, eq }

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Spacer()
                Text(display)
                    .scaledFont(size: 38, weight: .semibold, design: .rounded)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .padding(.horizontal)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 70), spacing: 9)], spacing: 9) {
                    ForEach(keys.flatMap { $0 }, id: \.0) { label, kind in
                        Button { tap(label, kind) } label: { Text(label)
                            .scaled(.title2, weight: .semibold)
                            .frame(maxWidth: .infinity, minHeight: 64)
                            .foregroundStyle(kind == .op || kind == .eq ? (kind == .eq ? .white : theme.accent) : (kind == .util ? theme.muted : theme.ink))
                            .background(kind == .eq ? theme.accent : (kind == .op ? theme.soft : theme.panel))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(theme.line))
                            .contentShape(Rectangle())
                        }
                    }
                }
                .padding()
            }
            .background(theme.bg.ignoresSafeArea())
            .navigationTitle("Calculatrice")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { dismiss() } label: { Image(systemName: "chevron.left") } } }
        }
    }

    private func tap(_ label: String, _ kind: Kind) {
        switch kind {
        case .digit:
            if label == "," { if !display.contains(",") { display += "," } ; return }
            if fresh { display = label; fresh = false } else { display += label }
        case .util:
            if label == "C" { display = "0"; current = 0; pending = nil; op = nil; fresh = true }
            if label == "±" { if let v = Double(display.replacingOccurrences(of: ",", with: ".")) { display = fmt(-v) } }
            if label == "%" { if let v = Double(display.replacingOccurrences(of: ",", with: ".")) { display = fmt(v / 100) } }
        case .op:
            let v = Double(display.replacingOccurrences(of: ",", with: ".")) ?? 0
            if let p = pending, let o = op { current = apply(p, o, v) } else { current = v }
            pending = current; op = label.first; fresh = true
            display = fmt(current)
        case .eq:
            let v = Double(display.replacingOccurrences(of: ",", with: ".")) ?? 0
            if let p = pending, let o = op { display = fmt(apply(p, o, v)) }
            pending = nil; op = nil; fresh = true
        }
    }

    private func apply(_ a: Double, _ o: Character, _ b: Double) -> Double {
        switch o {
        case "+": return a + b
        case "−": return a - b
        case "×": return a * b
        case "÷": return b == 0 ? .nan : a / b
        default: return b
        }
    }

    private func fmt(_ v: Double) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "fr_FR")
        f.maximumFractionDigits = 10
        return v.isFinite ? (f.string(from: NSNumber(value: v)) ?? "\(v)") : "Erreur"
    }
}
