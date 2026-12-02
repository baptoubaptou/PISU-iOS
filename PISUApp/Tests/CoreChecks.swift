import Foundation

final class MemoryDefaults: UserDefaults {
    var memory: [String: Any] = [:]
    override func data(forKey defaultName: String) -> Data? { memory[defaultName] as? Data }
    override func set(_ value: Any?, forKey defaultName: String) { memory[defaultName] = value }
}
@main struct CoreChecks {
    static func main() throws {
        let base = URL(fileURLWithPath: CommandLine.arguments[1])
        let decoder = JSONDecoder()
        var indexes: [Int: CalcIndex] = [:]
        for level in 1...3 {
            let index = try decoder.decode(CalcIndex.self, from: Data(contentsOf: base.appendingPathComponent("amu-calculators-level-\(level).json")))
            indexes[level] = index
            assert(index.count == 39)
            _ = try decoder.decode([DocumentHotspot].self, from: Data(contentsOf: base.appendingPathComponent("protocol-links-level-\(level).json")))
            _ = try decoder.decode([ReferenceItem].self, from: Data(contentsOf: base.appendingPathComponent("references-level-\(level).json")))
            for (_, entry) in index { for drug in entry.drugs { for rule in drug.rules {
                let result = CalculationEngine.evaluate(rule, drug: drug, weight: 70, age: 480, scb: 30, concentration: nil, given: 0)
                if let v = result.dose { assert(v.isFinite && v >= 0) }
                if let v = result.hourly { assert(v.isFinite && v >= 0) }
                if rule.kind == "perkg" { assert(CalculationEngine.evaluate(rule, drug: drug, weight: nil, age: 480, scb: 30, concentration: nil, given: 0).dose == nil) }
            } } }
        }
        func evaluate(_ key: String, _ id: String, _ position: Int = 0, level: Int = 1, weight: Double? = 70, age: Double? = 480, scb: Double? = 30, given: Double? = 0) -> CalculationResult {
            let drug = indexes[level]![key]!.drugs.first { $0.id == id }!
            return CalculationEngine.evaluate(drug.rules[position], drug: drug, weight: weight, age: age, scb: scb, concentration: nil, given: given)
        }
        let drops = CalculationEngine.drops(hourly: 60)
        assert(drops.minute == 20 && abs(drops.second - 1.0/3) < 0.000001)
        assert(CalculationEngine.number("12,5") == 12.5)
        assert(CalculationEngine.number("NaN") == nil)
        assert(evaluate("hypoglycemie|child", "glucose30", weight: 20).dose == 20)
        assert(evaluate("hypoglycemie|child", "glucose10", weight: 12).hourly == 60)
        assert(evaluate("hypoglycemie|child", "glucose30", weight: 0).dose == nil)
        assert(evaluate("respiratoire|child", "ipratropium", weight: nil).dose == nil)
        assert(evaluate("respiratoire|child", "ipratropium", weight: 20).dose == nil)
        assert(evaluate("respiratoire|child", "ipratropium", 1, weight: 20).dose == 0.5)
        assert(evaluate("brulure|child", "nacl", weight: 10, age: 12).dose == nil)
        assert(evaluate("brulure|child", "nacl", weight: 10, age: 6, scb: 11).dose == 200)
        assert(evaluate("douleur-traumatique|adult", "morphine", given: nil).dose == nil)
        assert(evaluate("douleur-traumatique|adult", "morphine", given: 19).dose == nil)
        assert(indexes[1]!["douleur-traumatique|adult"]!.drugs.allSatisfy { $0.id != "ketamine" })
        for pop in ["adult", "child"] {
            assert(evaluate("douleur-traumatique|\(pop)", "ketamine", level: 2, weight: 40).dose == 12)
            assert(evaluate("douleur-traumatique|\(pop)", "ketamine", level: 3, weight: 40).dose == 10)
            assert(evaluate("douleur-traumatique|\(pop)", "ketamine", level: 3, weight: 350).dose == 50)
        }
        assert(abs(evaluate("douleur-traumatique|adult", "midazolam", level: 2, age: 720).dose! - 1.4) < 1e-9)
        assert(evaluate("douleur-traumatique|adult", "midazolam", level: 2, age: 721).dose == nil)
        assert(abs(evaluate("douleur-traumatique|adult", "midazolam", 1, level: 2, age: 721).dose! - 0.7) < 1e-9)
        assert(evaluate("acr|child", "amiodarone", weight: 100).dose == 300)
        assert(evaluate("acr|child", "amiodarone", 1, weight: 100).dose == 150)
        for level in 1...3 {
            let references = try decoder.decode([ReferenceItem].self, from: Data(contentsOf: base.appendingPathComponent("references-level-\(level).json")))
            let definitions = references.compactMap(ScoreDefinition.from)
            assert(definitions.count == 6)
            for definition in definitions {
                assert(definition.total([:]) == nil)
                let low = Dictionary(uniqueKeysWithValues: definition.criteria.map { ($0.id, $0.options.map(\.points).min()!) })
                let high = Dictionary(uniqueKeysWithValues: definition.criteria.map { ($0.id, $0.options.map(\.points).max()!) })
                assert(definition.total(low) == definition.minimum)
                assert(definition.total(high) == definition.maximum)
                var invalid = high; invalid[definition.criteria[0].id] = 99
                assert(definition.total(invalid) == nil)
                var partial = high; partial.removeValue(forKey: definition.criteria.last!.id)
                assert(definition.total(partial) == nil)
                if definition.id.hasPrefix("glasgow") { assert(definition.minimum == 3 && definition.maximum == 15) }
                else { assert(definition.minimum == 0 && definition.maximum == 10) }
                if definition.id == "apgar" { assert(definition.observationMinutes == [1,3,5,10]); assert(definition.total(low) == 0) }
                if definition.id == "visages" { assert(definition.criteria[0].options.map(\.points) == [0,2,4,6,8,10]) }
            }
            let gcs = definitions.first { $0.id == "glasgow" }!
            assert(gcs.total(["criterion-1":4,"criterion-2":1,"criterion-3":6]) == 11)
        }
        let defaults = MemoryDefaults(suiteName: "pisu-tests")!
        let store = InterventionStore(defaults: defaults)
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        store.snapshot.protocolId = "acr"
        store.snapshot.chronoSince = start
        store.snapshot.chronoElapsed = 15
        store.snapshot.chronoExpanded = false
        store.setField("level-2|weight", "12,5")
        store.update(child: false) { s in s.startedAt = start; s.priorAnalyses = 3; s.events = [ACREvent(action: "dsa", label: "Analyse n° 4 (ISP présent n° 1)", at: start, elapsed: 0, cancelledAt: start.addingTimeInterval(2), result: "shock")] }
        let restored = InterventionStore(defaults: defaults)
        assert(restored.restored)
        assert(restored.snapshot.adult.priorAnalyses == 3)
        assert(restored.snapshot.adult.events[0].cancelledAt != nil)
        assert(restored.snapshot.child.events.isEmpty)
        assert(restored.snapshot.adult.elapsed(at: start.addingTimeInterval(120)) == 120)
        assert(restored.field("level-2|weight") == "12,5")
        let chrono = ChronoModel(store: restored)
        assert(chrono.elapsed(at: start.addingTimeInterval(120)) == 135)
        restored.snapshot.chronoSince = nil
        assert(chrono.elapsed(at: start.addingTimeInterval(999)) == 15)
        restored.clearCalculations(); assert(restored.snapshot.fields.isEmpty)
        assert(!restored.snapshot.adult.events.isEmpty)
        restored.clear(); assert(restored.snapshot.adult.events.isEmpty)
        print("OK — 117 variantes de calcul, six scores sur trois niveaux, données manquantes/zéro, seuils/plafonds/cumuls, kétamine N2/N3, gouttes et restauration.")
    }
}
