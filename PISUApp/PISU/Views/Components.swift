import SwiftUI
import PDFKit

// MARK: - Visionneuse PDF (PDFKit, zoom + défilement natifs)

struct PDFViewer: UIViewRepresentable {
    let url: URL
    var continuous = true
    var variant: ProtocolVariant? = nil
    var initialPage: Int? = nil
    var onTarget: ((DocumentTarget) -> Void)? = nil
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.backgroundColor = .systemGray5
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped(_:)))
        tap.cancelsTouchesInView = false; tap.delegate = context.coordinator; view.addGestureRecognizer(tap)
        context.coordinator.view = view
        return view
    }
    func updateUIView(_ view: PDFView, context: Context) {
        context.coordinator.parent = self
        view.displayMode = continuous ? .singlePageContinuous : .singlePage
        if view.document?.documentURL != url {
            view.document = PDFDocument(url: url)
            if let number = initialPage { let index = variant?.pages.firstIndex(of: number) ?? (number - 1); if let page = view.document?.page(at: index) { view.go(to: page) } }
        }
    }
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: PDFViewer
        weak var view: PDFView?
        init(_ parent: PDFViewer) { self.parent = parent }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { true }
        @objc func tapped(_ tap: UITapGestureRecognizer) {
            guard let view, let variant = parent.variant, let document = view.document, let page = view.page(for: tap.location(in: view), nearest: false) else { return }
            let index = document.index(for: page)
            guard variant.pages.indices.contains(index) else { return }
            let number = variant.pages[index], point = view.convert(tap.location(in: view), to: page), bounds = page.bounds(for: .mediaBox)
            let hits = DataStore.shared.hotspots.filter { $0.sourcePage == number && $0.sourceVariant == variant.key && $0.rect.count == 4 }
            let matches = hits.filter { h in CGRect(x: h.rect[0], y: Double(bounds.maxY) - h.rect[3], width: h.rect[2]-h.rect[0], height: h.rect[3]-h.rect[1]).contains(point) }
            if let hit = matches.min(by: { ($0.rect[2]-$0.rect[0])*($0.rect[3]-$0.rect[1]) < ($1.rect[2]-$1.rect[0])*($1.rect[3]-$1.rect[1]) }) { parent.onTarget?(hit.target) }
        }
    }
}

struct PDFPageView: View {
    let url: URL
    var body: some View {
        PDFViewer(url: url)
            .ignoresSafeArea(edges: .bottom)
    }
}

// MARK: - Placeholder (compatible iOS 16)

struct PlaceholderView: View {
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }
    let systemImage: String
    let title: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage).font(.largeTitle).foregroundStyle(theme.muted)
            Text(title).scaled(.body, weight: .semibold).foregroundStyle(theme.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.bg.ignoresSafeArea())
    }
}

// MARK: - Lignes réutilisables

struct RowView: View {
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }
    let title: String
    let subtitle: String?
    let code: String?
    let colorCode: Color?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).scaled(.body, weight: .semibold).foregroundStyle(theme.ink)
                    if let subtitle { Text(subtitle).scaled(.caption).foregroundStyle(theme.muted) }
                }
                Spacer()
                if let code {
                    Text(code).scaled(.caption, weight: .bold).foregroundStyle(colorCode ?? theme.accent)
                }
                Image(systemName: "chevron.right").foregroundStyle(theme.muted)
            }
            .padding(12)
            .frame(minHeight: 60)
            .background(theme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.line))
        }
        .buttonStyle(FullSurfaceButtonStyle())
    }
}

struct SectionHeader: View {
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }
    let title: String
    var body: some View {
        Text(title.uppercased())
            .scaled(.caption, weight: .bold)
            .foregroundStyle(theme.muted)
            .padding(.top, 18)
            .padding(.bottom, 6)
    }
}

// MARK: - Sélecteur Adulte / Enfant

struct PopulationPicker: View {
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }
    @Binding var child: Bool
    var hasChild: Bool = true

    var body: some View {
        HStack(spacing: 0) {
            popButton(title: "Adulte · ≥ 15 ans", selected: !child, isChild: false) { child = false }
            if hasChild {
                popButton(title: "Enfant · < 15 ans", selected: child, isChild: true) { child = true }
            }
        }
        .padding(4)
        .background(theme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 13))
        .overlay(RoundedRectangle(cornerRadius: 13).stroke(theme.line))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func popButton(title: String, selected: Bool, isChild: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .scaled(.footnote, weight: .bold)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
                .foregroundStyle(selected ? theme.onAccent : (isChild ? theme.childAccent : theme.muted))
                .background(selected ? (isChild ? theme.childAccent : theme.accent) : .clear)
                .clipShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(FullSurfaceButtonStyle())
    }
}

// MARK: - En-tête d'écran avec retour + actions

struct ScreenHeader: View {
    @EnvironmentObject var settings: AppSettings
    var theme: Theme { Theme(settings: settings) }
    let title: String
    let subtitle: String?
    var onBack: (() -> Void)?
    var trailing: [HeaderAction] = []

    struct HeaderAction: Identifiable {
        let id = UUID()
        let systemImage: String
        let label: String
        let action: () -> Void
    }

    var body: some View {
        HStack(spacing: 4) {
            if let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.title3.weight(.semibold))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(FullSurfaceButtonStyle())
                .foregroundStyle(theme.accent)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).scaled(.headline, weight: .bold).foregroundStyle(theme.ink)
                    .lineLimit(2)
                if let subtitle {
                    Text(subtitle).scaled(.caption2).foregroundStyle(theme.muted)
                }
            }
            Spacer()
            ForEach(trailing) { a in
                Button(action: a.action) {
                    Image(systemName: a.systemImage)
                        .font(.title3)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(FullSurfaceButtonStyle())
                .foregroundStyle(theme.accent)
                .accessibilityLabel(a.label)
            }
            Button(action: { settings.night.toggle() }) {
                Image(systemName: settings.night ? "sun.max.fill" : "moon.fill")
                    .font(.title3)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(FullSurfaceButtonStyle())
            .foregroundStyle(theme.accent)
            .accessibilityLabel("Basculer le mode jour/nuit")
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
    }
}

/// Make transparent space inside every label participate in hit testing.
struct FullSurfaceButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
            .opacity(!isEnabled ? 0.45 : configuration.isPressed ? 0.7 : 1)
    }
}

struct HomeButton: View {
    @EnvironmentObject var router: Router
    var body: some View {
        Button { router.openHome() } label: { Image(systemName: "house").frame(width: 44, height: 44).contentShape(Rectangle()) }.accessibilityLabel("Accueil")
    }
}

struct AppTabBar: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var settings: AppSettings
    @Environment(\.dismiss) var dismiss
    var theme: Theme { Theme(settings: settings) }
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array([("AMU", "waveform.path.ecg"), ("SSO", "cross.case.fill"), ("Bilans", "doc.text"), ("Fiches", "folder"), ("Plus", "ellipsis")].enumerated()), id: \.offset) { index, item in
                Button {
                    if index == 4 && router.tab == 4 { router.plusReset += 1 }
                    if index == 0 { router.openAMU() } else { router.showDashboard = false; router.tab = index; router.closeTools() }
                    dismiss()
                } label: {
                    VStack(spacing: 4) { Image(systemName: item.1); Text(item.0).font(.caption2) }.frame(maxWidth: .infinity, minHeight: 56).contentShape(Rectangle())
                }.buttonStyle(FullSurfaceButtonStyle()).foregroundStyle(router.tab == index && !router.showDashboard ? theme.accent : theme.muted)
            }
        }.padding(.horizontal, 6).background(theme.panel).overlay(alignment: .top) { Rectangle().fill(theme.line).frame(height: 0.5) }
    }
}

struct AppSheet<Content: View>: View {
    @EnvironmentObject var settings: AppSettings
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(spacing: 0) {
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
            AppTabBar()
        }.background(Theme(settings: settings).bg).pisuAppearance().edgeSwipeBack()
    }
}

/// Zone étroite au bord gauche, pour conserver les gestes horizontaux du contenu (PDF, listes).
private struct EdgeSwipeBackModifier: ViewModifier {
    @Environment(\.dismiss) private var dismiss
    func body(content: Content) -> some View {
        content.overlay(alignment: .leading) {
            Color.clear
                .frame(width: 20)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 35).onEnded { value in
                    guard value.translation.width > 70,
                          abs(value.translation.height) < value.translation.width * 0.6 else { return }
                    dismiss()
                })
                .accessibilityHidden(true)
        }
    }
}

extension View {
    func edgeSwipeBack() -> some View { modifier(EdgeSwipeBackModifier()) }
}
