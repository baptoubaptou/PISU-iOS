import Foundation

struct CalculationResult {
    var message: String?
    var dose: Double?
    var volume: Double?
    var hourly: Double?
    var capped = false
    var remaining: Double?
}
enum CalculationEngine {
    static func number(_ raw: String) -> Double? {
        let s = raw.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard !s.isEmpty, let value = Double(s), value.isFinite else { return nil }
        return value
    }
    static func drops(hourly: Double) -> (minute: Double, second: Double) { (hourly * 20 / 60, hourly * 20 / 3600) }
    static func evaluate(_ rule: CalcRule, drug: CalcDrug, weight: Double?, age: Double?, scb: Double?, concentration: Double?, given: Double?) -> CalculationResult {
        func blocked(_ message: String) -> CalculationResult { CalculationResult(message: message) }
        guard rule.kind != "text", let value = rule.value else { return blocked(rule.note ?? "Consulter les conditions du protocole.") }
        let needsWeight = rule.kind == "perkg" || [rule.weightLt,rule.weightLte,rule.weightGt,rule.weightGte].contains { $0 != nil }
        if needsWeight && (weight == nil || weight! <= 0 || weight! > 350) { return blocked("Saisir un poids valide, supérieur à 0 et ≤ 350 kg.") }
        if [rule.ageLt,rule.ageLte,rule.ageGt,rule.ageGte].contains(where: { $0 != nil }) && (age == nil || age! < 0 || age! > 1440) { return blocked("Saisir l’âge en mois.") }
        if [rule.scbGt,rule.scbLte].contains(where: { $0 != nil }) && (scb == nil || scb! < 0 || scb! > 100) { return blocked("Saisir la surface brûlée entre 0 et 100 %.") }
        let checks: [(Double?, Double?, (Double, Double) -> Bool)] = [(weight,rule.weightLt,{ $0 < $1 }),(weight,rule.weightLte,{ $0 <= $1 }),(weight,rule.weightGt,{ $0 > $1 }),(weight,rule.weightGte,{ $0 >= $1 }),(age,rule.ageLt,{ $0 < $1 }),(age,rule.ageLte,{ $0 <= $1 }),(age,rule.ageGt,{ $0 > $1 }),(age,rule.ageGte,{ $0 >= $1 }),(scb,rule.scbGt,{ $0 > $1 }),(scb,rule.scbLte,{ $0 <= $1 })]
        for (input, limit, predicate) in checks { if let limit, let input, !predicate(input,limit) { return blocked("Hors des critères de cette situation.") } }
        let raw = value * (rule.kind == "perkg" ? weight! : 1)
        let dose = min(raw, rule.cap ?? raw)
        var result = CalculationResult(dose: dose, capped: raw > dose)
        if let cap = rule.cumulativeCap ?? drug.cumulativeCap {
            guard let given, given >= 0 else { return blocked("Saisir la quantité déjà administrée, même si elle est de 0.") }
            result.remaining = max(0,cap-given)
            if dose > result.remaining! { return CalculationResult(message: "Dose supérieure au reliquat disponible : \(result.remaining!) \(rule.unit). Vérifier le cumul.", remaining: result.remaining) }
        }
        if rule.unit == "mL" { result.volume = dose }
        else if let c = rule.concentration ?? concentration, c > 0, c.isFinite { result.volume = dose / c }
        else if let volume = rule.dilutionVolume { result.volume = volume }
        if let minutes = rule.minutes, minutes > 0, let volume = result.volume { result.hourly = volume * 60 / minutes }
        return result
    }
}
