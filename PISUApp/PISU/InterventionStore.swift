import Foundation
import Combine

struct ACREvent: Codable, Identifiable {
    var id = UUID()
    var action: String
    var label: String
    var at: Date
    var elapsed: TimeInterval
    var cancelledAt: Date?
    var result: String?
}
struct ACRSession: Codable {
    var startedAt: Date?
    var events: [ACREvent] = []
    var priorAnalyses: Int = 0
    var expanded: Set<String> = []
    var active: [ACREvent] { events.filter { $0.cancelledAt == nil } }
    func elapsed(at now: Date = Date()) -> TimeInterval { max(0, startedAt.map { now.timeIntervalSince($0) } ?? 0) }
}
struct InterventionSnapshot: Codable {
    var savedAt = Date()
    var adult = ACRSession()
    var child = ACRSession()
    var fields: [String: String] = [:]
    var chronoElapsed: TimeInterval = 0
    var chronoSince: Date?
    var chronoExpanded = false
    var protocolId: String?
    var pediatric = false
    var monitorOpen = false
}
final class InterventionStore: ObservableObject {
    static let shared = InterventionStore()
    @Published var snapshot: InterventionSnapshot { didSet { save() } }
    @Published var storageError = false
    let restored: Bool
    private let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: "pisu-intervention-v2"), let decoded = try? JSONDecoder().decode(InterventionSnapshot.self, from: data) {
            snapshot = decoded; restored = true
        } else { snapshot = InterventionSnapshot(); restored = false }
    }
    func save() {
        guard let data = try? JSONEncoder().encode(snapshot) else { storageError = true; return }
        defaults.set(data, forKey: "pisu-intervention-v2")
        storageError = defaults.data(forKey: "pisu-intervention-v2") != data
    }
    func session(child: Bool) -> ACRSession { child ? snapshot.child : snapshot.adult }
    func update(child: Bool, _ change: (inout ACRSession) -> Void) {
        if child { change(&snapshot.child) } else { change(&snapshot.adult) }
        snapshot.savedAt = Date()
    }
    func clearCalculations() { snapshot.fields = [:] }
    func clear() { snapshot = InterventionSnapshot() }
    func field(_ key: String) -> String { snapshot.fields[key] ?? "" }
    func setField(_ key: String, _ value: String) { snapshot.fields[key] = value }
}

/// The timer only refreshes the display; elapsed time always uses a timestamp.
final class ChronoModel: ObservableObject {
    static let shared = ChronoModel()
    @Published private var tick = Date()
    private var cancellable: AnyCancellable?
    private var observation: AnyCancellable?
    private let store: InterventionStore
    var elapsed: TimeInterval { elapsed(at: Date()) }
    var running: Bool { store.snapshot.chronoSince != nil }
    var expanded: Bool {
        get { store.snapshot.chronoExpanded }
        set { store.snapshot.chronoExpanded = newValue }
    }
    init(store: InterventionStore = .shared) {
        self.store = store
        cancellable = Timer.publish(every: 0.2, on: .main, in: .common).autoconnect().sink { [weak self] date in self?.tick = date }
        observation = store.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }
    }
    func elapsed(at now: Date) -> TimeInterval {
        store.snapshot.chronoElapsed + (store.snapshot.chronoSince.map { max(0, now.timeIntervalSince($0)) } ?? 0)
    }
    func start() { guard !running else { return }; store.snapshot.chronoSince = Date() }
    func stop() { let value = elapsed; store.snapshot.chronoElapsed = value; store.snapshot.chronoSince = nil }
    func reset() { store.snapshot.chronoSince = nil; store.snapshot.chronoElapsed = 0 }
    func format(_ t: TimeInterval) -> String { let v = max(0, Int(t)); return String(format: "%02d:%02d:%02d", v / 3600, v / 60 % 60, v % 60) }
}
