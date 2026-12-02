import SwiftUI

/// Routeur simple pour la navigation depuis la recherche globale.
final class Router: ObservableObject {
    static let shared = Router()
    @Published var amuReset = 0
    @Published var plusReset = 0
    func openAMU() {
        selectedProtocol = nil; selectedChild = false
        showDashboard = false; tab = 0; amuReset += 1
        closeTools()
    }
    func openHome() { showDashboard = true; tab = 0; closeTools() }
    func closeTools() { showBurn = false; showChrono = false; showACR = false; showCalculator = false; showFavorites = false; showSettings = false; showAbout = false; showRevisions = false }
    @Published var tab: Int = 0
    @Published var selectedProtocol: Protocol?
    @Published var selectedChild = false
    @Published var acrChild = false
    @Published var showDashboard = true
    @Published var bilan: Bilan?
    @Published var fiche: FicheTechnique?
    @Published var reference: ReferenceItem?
    @Published var showBurn = false
    @Published var showChrono = false
    @Published var showACR = false
    @Published var showRevisions = false
    @Published var showCalculator = false
    @Published var showFavorites = false
    @Published var showSettings = false
    @Published var showAbout = false
}

@main
struct PISUApp: App {
    @StateObject var settings = AppSettings.shared
    @StateObject var store = DataStore.shared
    @StateObject var router = Router.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(store)
                .environmentObject(router)
                .environment(\.colorScheme, settings.night ? .dark : .light)
                .preferredColorScheme(settings.night ? .dark : .light)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var settings: AppSettings
    @State private var didOpen = false
    var theme: Theme { Theme(settings: settings) }

    var body: some View {
        TabView(selection: $router.tab) {
            Group { if router.showDashboard { DashboardView() } else { ProtocolsTabView(section: "AMU") } }
                .tabItem { Label("AMU", systemImage: "waveform.path.ecg") }.tag(0)
            ProtocolsTabView(section: "SSO")
                .tabItem { Label("SSO", systemImage: "cross.case.fill") }.tag(1)
            BilansTabView()
                .tabItem { Label("Bilans", systemImage: "doc.text.fill") }
                .tag(2)
            FichesTabView()
                .tabItem { Label("Fiches", systemImage: "folder.fill") }
                .tag(3)
            PlusView()
                .id(router.plusReset)
                .tabItem { Label("Plus", systemImage: "ellipsis.circle.fill") }
                .tag(4)
        }
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom, spacing: 0) { AppTabBar() }
        .tint(theme.accent)
        .buttonStyle(FullSurfaceButtonStyle())
        .sheet(isPresented: $router.showBurn) { AppSheet { BurnToolView() } }
        .sheet(isPresented: $router.showChrono) { AppSheet { ChronoView() } }
        .sheet(isPresented: $router.showACR) { AppSheet { ACRMonitorView(initialChild: router.acrChild) } }
        .sheet(isPresented: $router.showCalculator) { AppSheet { StandardCalculatorView() } }
        .sheet(isPresented: $router.showFavorites) { AppSheet { FavoritesView() } }
        .sheet(isPresented: $router.showSettings) { AppSheet { SettingsView() } }
        .sheet(isPresented: $router.showAbout) { AppSheet { AboutView() } }
        .sheet(isPresented: $router.showRevisions) { AppSheet { RevisionsView() } }
        .pisuAppearance()
        .onAppear {
            guard !didOpen else { return }; didOpen = true
            #if DEBUG
            let args = ProcessInfo.processInfo.arguments
            if args.contains("--preview-night") { settings.night = true }
            if args.contains("--preview-day") { settings.night = false }
            if args.contains("--preview-burn") { router.showDashboard = true; DispatchQueue.main.async { router.showBurn = true }; return }
            if args.contains("--preview-settings") { router.tab = 4; DispatchQueue.main.async { router.showSettings = true }; return }
            if args.contains("--preview-dsa") { router.tab = 0; DispatchQueue.main.async { router.showACR = true }; return }
            if let index = args.firstIndex(of: "--preview-reference"), args.indices.contains(index + 1), let reference = DataStore.shared.references.first(where: { $0.id == args[index+1] }) {
                router.tab = 4
                DispatchQueue.main.async { router.reference = reference }; return
            }
            if args.contains("--preview-dashboard") { router.showDashboard = true; return }
            if let index = args.firstIndex(of: "--preview-protocol"), args.indices.contains(index + 1), let p = DataStore.shared.protocols.first(where: { $0.id == args[index + 1] }) {
                let child = args.contains("--preview-child")
                router.selectedChild = child; router.tab = p.section == "SSO" ? 1 : 0
                DispatchQueue.main.async { router.selectedProtocol = p }
                return
            }
            #endif
            router.showDashboard = true
            router.tab = 0
        }
        .transaction { if settings.reduceMotion { $0.animation = nil; $0.disablesAnimations = true } }
    }
}
