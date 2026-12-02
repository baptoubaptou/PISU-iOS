import SwiftUI

// MARK: - Outil « Surface brûlée » (table de Lund et Browder)

struct BurnProfile: Identifiable {
    let id: String
    let label: String
    let head: Double
    let thigh: Double
    let leg: Double
}

let burnProfiles: [BurnProfile] = [
    .init(id: "adult", label: "Adulte", head: 7, thigh: 9.5, leg: 7),
    .init(id: "adolescent", label: "Adolescent · table 15 ans", head: 9, thigh: 9, leg: 6.5),
    .init(id: "infant", label: "Moins de 1 an", head: 19, thigh: 5.5, leg: 5),
    .init(id: "young", label: "1–4 ans", head: 17, thigh: 6.5, leg: 5),
    .init(id: "school", label: "5–9 ans", head: 13, thigh: 8, leg: 5.5),
    .init(id: "older", label: "10–14 ans", head: 11, thigh: 8.5, leg: 6),
]

struct BurnZone: Identifiable {
    let id: String       // "front-head"
    let part: String
    let side: String     // "front" | "back"
    let label: String
    let weight: Double   // % SCB pour la zone entière
}

func burnZones(profile: BurnProfile) -> [BurnZone] {
    var zones: [BurnZone] = []
    for side in ["front", "back"] {
        let suffix = side == "front" ? "face antérieure" : "face postérieure"
        func add(_ part: String, _ label: String, _ weight: Double) {
            zones.append(.init(id: "\(side)-\(part)", part: part, side: side, label: "\(label) · \(suffix)", weight: weight))
        }
        add("head", "Tête", profile.head / 2)
        add("neck", "Cou", 1)
        add("trunk", "Tronc", 13)
        for (short, name) in [("r", "droit"), ("l", "gauche")] {
            add("upper-\(short)", "Bras \(name)", 2)
            add("fore-\(short)", "Avant-bras \(name)", 1.5)
            add("hand-\(short)", "Main \(short == "r" ? "droite" : "gauche")", 1.25)
            add("thigh-\(short)", "Cuisse \(short == "r" ? "droite" : "gauche")", profile.thigh / 2)
            add("leg-\(short)", "Jambe \(short == "r" ? "droite" : "gauche")", profile.leg / 2)
            add("foot-\(short)", "Pied \(name)", 1.75)
        }
        if side == "front" {
            add("genital", "Organes génitaux externes", 1)
        } else {
            add("buttock-r", "Fesse droite", 2.5)
            add("buttock-l", "Fesse gauche", 2.5)
        }
    }
    return zones
}

let burnFractions: [(Double, String)] = [(0, "0"), (0.25, "¼"), (0.5, "½"), (0.75, "¾"), (1, "Tout")]

struct BurnToolView: View {
    @EnvironmentObject var settings: AppSettings
    @Environment(\.dismiss) var dismiss
    @StateObject private var intervention = InterventionStore.shared
    @State private var profileId: String
    @State private var side: String
    @State private var selected: BurnZone?
    @State private var fractions: [String: Double]
    @State private var undoStack: [[String: Double]] = []
    @State private var confirmReset = false
    var theme: Theme { Theme(settings: settings) }
    init() {
        let store = InterventionStore.shared
        _profileId = State(initialValue: store.field("burn-profile").isEmpty ? "adult" : store.field("burn-profile"))
        _side = State(initialValue: store.field("burn-side").isEmpty ? "front" : store.field("burn-side"))
        let data = store.field("burn-fractions").data(using: .utf8) ?? Data()
        _fractions = State(initialValue: (try? JSONDecoder().decode([String: Double].self, from: data)) ?? [:])
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--preview-burn-filled") {
            _fractions = State(initialValue: ["front-trunk": 0.5, "front-upper-r": 1])
            _selected = State(initialValue: burnZones(profile: burnProfiles[0]).first { $0.id == "front-trunk" })
        }
        #endif
    }
    var profile: BurnProfile { burnProfiles.first { $0.id == profileId } ?? burnProfiles[0] }
    var zones: [BurnZone] { burnZones(profile: profile) }
    var sideZones: [BurnZone] { zones.filter { $0.side == side } }
    var total: Double { zones.reduce(0) { $0 + $1.weight * (fractions[$1.id] ?? 0) } }
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScreenHeader(title: "Surface brûlée", subtitle: "Lund et Browder", onBack: { dismiss() })
                ScrollView {
                    VStack(spacing: 14) {
                        HStack {
                            Text("Profil anatomique").scaled(.caption, weight: .semibold).foregroundStyle(theme.muted)
                            Spacer()
                            Menu {
                                Picker("Profil", selection: $profileId) { ForEach(burnProfiles) { Text($0.label).tag($0.id) } }
                            } label: {
                                HStack(spacing: 8) { Text(profile.label).scaled(.footnote, weight: .bold); Image(systemName: "chevron.down").font(.caption.weight(.bold)) }.padding(.horizontal, 14).frame(minHeight: 44).background(theme.panel).clipShape(Capsule()).contentShape(Capsule())
                            }
                        }
                        Picker("Face ou dos", selection: $side) { Text("Face").tag("front"); Text("Dos").tag("back") }.pickerStyle(.segmented)
                        VStack(spacing: 6) {
                            HStack {
                                Text("Touchez une zone").scaled(.caption, weight: .semibold).foregroundStyle(theme.muted)
                                Spacer()
                                Circle().fill(Color(hex: 0xD87944)).frame(width: 7, height: 7)
                                Text("Renseignée").scaled(.caption2).foregroundStyle(theme.muted)
                            }.padding(.horizontal, 14).padding(.top, 12)
                            BurnSilhouette(side: side, zones: sideZones, fractions: fractions, selectedId: selected?.id) { selected = $0 }.frame(height: 300)
                            Text("D / G : côtés du patient").scaled(.caption2).foregroundStyle(theme.muted).padding(.bottom, 10)
                        }.background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 20))
                        DisclosureGroup("Liste des zones") {
                            VStack(spacing: 0) {
                                ForEach(sideZones) { z in
                                    Button { selected = z } label: {
                                        HStack { Text(shortName(z)).scaled(.footnote, weight: .semibold); Spacer(); Text(fractions[z.id].map { "\(fmt(z.weight * $0)) %" } ?? "—").scaled(.footnote).foregroundStyle(theme.muted) }.padding(.vertical, 10).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                                    }.buttonStyle(FullSurfaceButtonStyle())
                                    Divider().overlay(theme.line)
                                }
                            }
                        }.scaled(.footnote, weight: .semibold).padding(14).background(theme.panel).clipShape(RoundedRectangle(cornerRadius: 14))
                        Text("Pourcentages calculés selon la table de Lund et Browder, et non selon la taille du dessin.").scaled(.caption2).foregroundStyle(theme.muted).frame(maxWidth: .infinity, alignment: .leading)
                    }.padding(.horizontal, 16).padding(.vertical, 12)
                }
            }.background(theme.bg).toolbar(.hidden, for: .navigationBar)
                .safeAreaInset(edge: .bottom, spacing: 0) { bottomPanel }
                .onChange(of: profileId) { old, value in intervention.setField("burn-profile", value); if old != value { fractions = [:]; undoStack = []; selected = nil } }
                .onChange(of: side) { _, value in intervention.setField("burn-side", value); selected = nil }
                .onChange(of: fractions) { _, values in if let data = try? JSONEncoder().encode(values), let text = String(data: data, encoding: .utf8) { intervention.setField("burn-fractions", text) } }
                .confirmationDialog("Effacer les zones renseignées ?", isPresented: $confirmReset, titleVisibility: .visible) { Button("Effacer", role: .destructive) { undoStack.append(fractions); fractions = [:]; selected = nil } }
        }.pisuAppearance()
    }
    func shortName(_ z: BurnZone) -> String { z.label.components(separatedBy: " · ").first ?? z.label }
    func setFraction(_ value: Double, for zone: BurnZone) {
        guard fractions[zone.id, default: 0] != value else { return }
        undoStack.append(fractions)
        if value == 0 { fractions.removeValue(forKey: zone.id) } else { fractions[zone.id] = value }
    }
    var bottomPanel: some View {
        VStack(spacing: 0) {
            if let sel = selected.flatMap({ selection in sideZones.first(where: { $0.id == selection.id }) }) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(shortName(sel)).scaled(.subheadline, weight: .bold)
                        Spacer()
                        Text("\(fmt(sel.weight)) % du corps").scaled(.caption).foregroundStyle(theme.muted)
                    }
                    HStack(spacing: 6) {
                        ForEach(burnFractions, id: \.0) { fraction, label in
                            Button { setFraction(fraction, for: sel) } label: {
                                Text(label).scaled(.headline, weight: .bold).frame(maxWidth: .infinity, minHeight: 48)
                                    .foregroundStyle(fractions[sel.id, default: 0] == fraction ? theme.onAccent : theme.ink)
                                    .background(fractions[sel.id, default: 0] == fraction ? theme.accent : theme.soft)
                                    .clipShape(RoundedRectangle(cornerRadius: 10)).contentShape(Rectangle())
                            }.accessibilityLabel("\(Int(fraction * 100)) % de la zone \(shortName(sel))")
                        }
                    }
                    Text("Fraction brûlée de cette zone · contribution \(fmt(sel.weight * fractions[sel.id, default: 0])) % SCB").scaled(.caption2).foregroundStyle(theme.muted)
                }.padding(.horizontal, 16).padding(.vertical, 12)
                Divider().overlay(theme.line)
            }
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Surface cutanée brûlée").scaled(.caption).foregroundStyle(theme.muted)
                    Text("\(fmt(total)) %").scaledFont(size: 32, weight: .bold, design: .rounded).foregroundStyle(theme.accent)
                }
                Spacer()
                Button { if let previous = undoStack.popLast() { fractions = previous } } label: { Image(systemName: "arrow.uturn.backward").font(.title3).frame(width: 48, height: 48).background(theme.soft).clipShape(RoundedRectangle(cornerRadius: 12)) }.disabled(undoStack.isEmpty).accessibilityLabel("Annuler la dernière modification")
                Button { confirmReset = true } label: { Image(systemName: "trash").font(.title3).frame(width: 48, height: 48).background(theme.soft).clipShape(RoundedRectangle(cornerRadius: 12)) }.disabled(fractions.isEmpty).accessibilityLabel("Remettre la surface à zéro")
            }.padding(.horizontal, 16).padding(.vertical, 12)
        }.background(theme.panel).overlay(alignment: .top) { Rectangle().fill(theme.line).frame(height: 1) }
    }
}

// All regions share one coordinate system, preserving anatomical proportions on every screen.
struct BurnSilhouette: View {
    @EnvironmentObject var settings: AppSettings
    let side: String
    let zones: [BurnZone]
    let fractions: [String: Double]
    let selectedId: String?
    let onTap: (BurnZone) -> Void
    var theme: Theme { Theme(settings: settings) }
    func fill(_ zone: BurnZone) -> Color {
        let fraction = fractions[zone.id, default: 0]
        if fraction > 0 { return Color(hex: settings.colorBlind ? 0xE7A348 : 0xD87944).opacity(0.35 + fraction * 0.65) }
        if selectedId == zone.id { return theme.soft }
        return Color(hex: settings.night ? 0x354A52 : 0xE6E2DC)
    }
    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / 300, geo.size.height / 600)
            ZStack {
                ForEach(zones) { zone in
                    let shape = BurnAnatomicalRegion(part: zone.part, back: side == "back")
                    shape.fill(fill(zone))
                        .overlay(shape.stroke(selectedId == zone.id ? theme.accent : Color(hex: settings.night ? 0x9BACB2 : 0x76838A), style: StrokeStyle(lineWidth: selectedId == zone.id ? 3 : 1.4, lineJoin: .round)))
                        .contentShape(shape).onTapGesture { onTap(zone) }
                        .accessibilityLabel(zone.label).accessibilityValue("\(Int(fractions[zone.id, default: 0] * 100)) % de la zone")
                        .accessibilityAddTraits(.isButton).accessibilityAction { onTap(zone) }
                }
                BurnLandmarks(back: side == "back").stroke(theme.muted.opacity(0.45), style: StrokeStyle(lineWidth: 1.2, lineCap: .round)).allowsHitTesting(false)
                Text(side == "front" ? "D" : "G").font(.system(size: 14, weight: .bold)).foregroundStyle(theme.muted).position(x: 53, y: 98)
                Text(side == "front" ? "G" : "D").font(.system(size: 14, weight: .bold)).foregroundStyle(theme.muted).position(x: 247, y: 98)
            }.frame(width: 300, height: 600).scaleEffect(scale, anchor: .topLeading)
                .frame(width: 300 * scale, height: 600 * scale, alignment: .topLeading)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }
}

/// Smooth, connected regions; right/left are the patient's sides, reversed when viewed from behind.
struct BurnAnatomicalRegion: Shape {
    let part: String
    let back: Bool
    func path(in rect: CGRect) -> Path {
        var p = Path()
        func m(_ x: CGFloat, _ y: CGFloat) { p.move(to: CGPoint(x: x, y: y)) }
        func l(_ x: CGFloat, _ y: CGFloat) { p.addLine(to: CGPoint(x: x, y: y)) }
        func c(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ x: CGFloat, _ y: CGFloat) { p.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: x1, y: y1), control2: CGPoint(x: x2, y: y2)) }
        let base = part.components(separatedBy: "-").first ?? part
        switch base {
        case "head":
            m(126,36); c(126,15,136,6,150,6); c(168,6,177,19,175,40); l(173,54); c(170,66,165,73,158,77); l(142,77); c(131,71,127,62,126,52)
        case "neck":
            m(138,75); l(138,90); c(134,96,128,99,123,100); c(139,106,161,106,177,100); c(170,97,165,94,162,90); l(162,75)
        case "trunk":
            m(123,100); c(110,100,100,103,94,112); l(102,140); c(112,169,112,196,107,220); c(104,232,103,245,103,257); c(120,267,135,270,150,275); c(166,270,183,266,197,257); c(197,245,196,232,193,220); c(188,196,188,169,198,140); l(206,112); c(200,103,189,100,177,100); c(164,105,136,105,123,100)
        case "upper":
            m(94,112); c(85,107,80,118,78,135); l(64,202); c(70,208,77,211,86,209); l(101,154); c(106,139,103,123,94,112)
        case "fore":
            m(64,202); c(70,208,77,211,86,209); c(84,226,79,245,74,264); l(62,295); c(56,298,50,295,45,289); l(53,253); c(57,235,59,215,64,202)
        case "hand":
            m(45,289); l(62,295); l(61,303); c(67,305,68,310,65,313); c(62,315,59,311,58,311); l(53,335); c(51,341,47,339,46,335); l(45,324); l(42,343); c(41,347,36,345,36,341); l(37,323); l(32,340); c(30,344,26,341,27,337); l(30,319); l(25,333); c(23,337,19,333,20,329); l(26,306); c(30,300,37,297,45,289)
        case "genital":
            m(144,273); c(148,276,152,276,156,273); l(158,302); l(150,320); l(142,302)
        case "buttock":
            m(103,257); c(120,267,135,270,150,275); l(150,320); c(137,328,119,321,110,311); c(102,294,100,275,103,257)
        case "thigh":
            if back { m(110,311); c(119,321,137,328,150,320) }
            else { m(103,257); c(117,265,132,269,144,273); l(142,302); l(150,320) }
            l(144,399); c(135,405,125,404,116,399); c(109,366,103,335,101,304)
            if back { c(101,304,105,310,110,311) } else { c(100,280,101,265,103,257) }
        case "leg":
            m(116,399); c(125,404,135,405,144,399); l(143,417); c(146,446,139,479,135,505); l(133,548); c(128,552,122,552,117,548); l(116,509); c(110,480,106,453,112,429)
        case "foot":
            m(117,548); c(122,552,128,552,133,548); l(135,561); l(138,576); c(139,582,134,585,126,584); l(106,584); c(101,584,100,580,103,575); l(109,562)
        default: break
        }
        p.closeSubpath()
        if let suffix = part.components(separatedBy: "-").last, ["r","l"].contains(suffix) {
            let mirror = back ? suffix == "r" : suffix == "l"
            if mirror { p = p.applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 300, ty: 0)) }
        }
        return p.applying(CGAffineTransform(scaleX: rect.width / 300, y: rect.height / 600).translatedBy(x: rect.minX, y: rect.minY))
    }
}
struct BurnLandmarks: Shape {
    let back: Bool
    func path(in rect: CGRect) -> Path {
        var p = Path()
        if back {
            p.move(to: CGPoint(x: 150,y: 114)); p.addQuadCurve(to: CGPoint(x: 150,y: 250), control: CGPoint(x: 146,y: 185))
            p.move(to: CGPoint(x: 115,y: 128)); p.addQuadCurve(to: CGPoint(x: 133,y: 175), control: CGPoint(x: 138,y: 141))
            p.move(to: CGPoint(x: 185,y: 128)); p.addQuadCurve(to: CGPoint(x: 167,y: 175), control: CGPoint(x: 162,y: 141))
        } else {
            p.move(to: CGPoint(x: 112,y: 116)); p.addQuadCurve(to: CGPoint(x: 143,y: 121), control: CGPoint(x: 127,y: 114))
            p.move(to: CGPoint(x: 188,y: 116)); p.addQuadCurve(to: CGPoint(x: 157,y: 121), control: CGPoint(x: 173,y: 114))
            p.addEllipse(in: CGRect(x: 148.5,y: 223,width: 3,height: 4))
            p.move(to: CGPoint(x: 149,y: 42)); p.addLine(to: CGPoint(x: 147,y: 53)); p.addLine(to: CGPoint(x: 152,y: 53))
            p.move(to: CGPoint(x: 143,y: 63)); p.addQuadCurve(to: CGPoint(x: 157,y: 63), control: CGPoint(x: 150,y: 66))
        }
        return p.applying(CGAffineTransform(scaleX: rect.width / 300, y: rect.height / 600))
    }
}
