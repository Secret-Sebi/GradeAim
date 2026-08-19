import Foundation

struct HalbjahrRecord: Identifiable, Codable, Equatable {
    var id: Int
    var targetPoints: Double
    var achievedPoints: Double?
    var isCompleted: Bool

    var title: String { "\(id). Halbjahr" }

    var statusText: String {
        guard isCompleted, let achievedPoints else { return "Noch nicht abgeschlossen" }
        let diff = achievedPoints - targetPoints
        if abs(diff) < 0.05 { return "Ziel erreicht" }
        if diff > 0 { return "Ziel um \(GradeCalculator.formatAverage(diff)) übertroffen" }
        return "Ziel um \(GradeCalculator.formatAverage(abs(diff))) verfehlt"
    }

    static func defaultRecords(defaultTarget: Double = 12.0) -> [HalbjahrRecord] {
        (1...4).map { HalbjahrRecord(id: $0, targetPoints: defaultTarget, achievedPoints: nil, isCompleted: false) }
    }
}
