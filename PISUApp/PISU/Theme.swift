import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// État global de l'interface : mode nuit, taille de texte, options d'accessibilité.
final class AppSettings: ObservableObject {
    static let shared = AppSettings()
    /// Première installation : niveau 1. Un choix explicite est conservé aux lancements suivants.
    @Published var level = (1...3).contains(UserDefaults.standard.integer(forKey: "pisu-level"))
        ? UserDefaults.standard.integer(forKey: "pisu-level") : 1 {
        didSet { UserDefaults.standard.set(level, forKey: "pisu-level"); if level != oldValue { InterventionStore.shared.clearCalculations(); DataStore.shared.reloadLevel() } }
    }
    @Published var night = UserDefaults.standard.bool(forKey: "pisu-night") { didSet { UserDefaults.standard.set(night, forKey: "pisu-night") } }
    @Published var textScale = UserDefaults.standard.object(forKey: "pisu-text-scale") as? Double ?? 1 { didSet { UserDefaults.standard.set(textScale, forKey: "pisu-text-scale") } }
    @Published var colorBlind = UserDefaults.standard.bool(forKey: "pisu-colorblind") { didSet { UserDefaults.standard.set(colorBlind, forKey: "pisu-colorblind") } }
    @Published var largeTargets = UserDefaults.standard.bool(forKey: "pisu-targets") { didSet { UserDefaults.standard.set(largeTargets, forKey: "pisu-targets") } }
    @Published var reduceMotion = UserDefaults.standard.bool(forKey: "pisu-motion") { didSet { UserDefaults.standard.set(reduceMotion, forKey: "pisu-motion") } }

}

struct Theme {
    @ObservedObject var settings = AppSettings.shared

    var bg: Color { settings.night ? Color(hex: 0x122127) : Color(hex: 0xF3F5F5) }
    var panel: Color { settings.night ? Color(hex: 0x1C3038) : .white }
    var ink: Color { settings.night ? Color(hex: 0xEEF4F4) : Color(hex: 0x172B35) }
    var muted: Color { settings.night ? Color(hex: 0xA4BAC1) : Color(hex: 0x60727A) }
    var line: Color { settings.night ? Color(hex: 0x34505A) : Color(hex: 0xDCE4E6) }
    var accent: Color { settings.night ? Color(hex: 0x91D9D5) : Color(hex: 0x086C70) }
    var soft: Color { settings.night ? Color(hex: 0x233F46) : Color(hex: 0xE2EEEE) }
    var childAccent: Color { settings.night ? Color(hex: 0xFFB5D8) : Color(hex: 0xAB326C) }
    var childSoft: Color { settings.night ? Color(hex: 0x4A293C) : Color(hex: 0xFFF1F7) }
    var adultRed: Color { settings.colorBlind ? Color(hex: 0x164A68) : Color(hex: 0xB52D3A) }
    var childPink: Color { settings.colorBlind ? Color(hex: 0x164A68) : Color(hex: 0xF6CADE) }

    var onAccent: Color { settings.night ? Color(hex: 0x122127) : .white }
    var minTouch: CGFloat { settings.largeTargets ? 56 : 48 }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}

/// Couleur de la lettre XABCDE.
func stepColor(_ letter: String) -> Color {
    switch letter {
    case "X": return Color(hex: 0x8A2B3B)
    case "A": return Color(hex: 0x238450)
    case "B": return Color(hex: 0x2266B2)
    case "C": return Color(hex: 0xC73C43)
    case "D": return Color(hex: 0x171717)
    case "E": return Color(hex: 0xF4D34F)
    default: return .gray
    }
}

struct ScaledFont: ViewModifier {
    @EnvironmentObject var settings: AppSettings
    let style: Font.TextStyle
    let weight: Font.Weight
    func body(content: Content) -> some View {
        #if canImport(UIKit)
        let uiStyle: UIFont.TextStyle
        switch style {
        case .largeTitle: uiStyle = .largeTitle
        case .title: uiStyle = .title1
        case .title2: uiStyle = .title2
        case .title3: uiStyle = .title3
        case .headline: uiStyle = .headline
        case .subheadline: uiStyle = .subheadline
        case .callout: uiStyle = .callout
        case .footnote: uiStyle = .footnote
        case .caption: uiStyle = .caption1
        case .caption2: uiStyle = .caption2
        default: uiStyle = .body
        }
        let base = UIFont.preferredFont(forTextStyle: uiStyle).pointSize
        #else
        let base: CGFloat = 17
        #endif
        return content.font(.system(size: base * settings.textScale, weight: weight))
    }
}
extension View {
    func scaled(_ style: Font.TextStyle = .body, weight: Font.Weight = .regular) -> some View {
        modifier(ScaledFont(style: style, weight: weight))
    }
    func scaledFont(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> some View {
        modifier(ScaledSizeFont(size: size, weight: weight, design: design))
    }
}

struct ScaledSizeFont: ViewModifier {
    @EnvironmentObject var settings: AppSettings
    let size: CGFloat
    let weight: Font.Weight
    let design: Font.Design
    func body(content: Content) -> some View {
        content.font(.system(size: size * settings.textScale, weight: weight, design: design))
    }
}

/// Formatage compact des nombres (évite les interpolations `specifier:`).
func fmt(_ v: Double) -> String {
    let f = NumberFormatter()
    f.locale = Locale(identifier: "fr_FR")
    f.maximumFractionDigits = 10
    f.minimumFractionDigits = 0
    return f.string(from: NSNumber(value: v)) ?? "\(v)"
}

struct PISUAppearance: ViewModifier {
    @EnvironmentObject var settings: AppSettings
    func body(content: Content) -> some View {
        let theme = Theme(settings: settings)
        content
            .environment(\.colorScheme, settings.night ? .dark : .light)
            .preferredColorScheme(settings.night ? .dark : .light)
            .foregroundStyle(theme.ink)
            .tint(theme.accent)
            .presentationBackground(theme.bg)
    }
}
extension View { func pisuAppearance() -> some View { modifier(PISUAppearance()) } }
