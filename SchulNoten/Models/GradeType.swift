import Foundation

enum GradeType: String, Codable, CaseIterable, Identifiable {
    case klausur = "Klausur"
    case test = "Test"
    case referat = "Referat"
    case muendlich = "Mündliche Leistung"
    case sonstige = "Sonstige"

    var id: String { rawValue }

    var defaultWeight: Double {
        switch self {
        case .klausur: return 2.0
        case .test: return 1.0
        case .referat: return 1.0
        case .muendlich: return 1.0
        case .sonstige: return 1.0
        }
    }
}

struct PlannedPerformance: Identifiable, Codable, Equatable {
    var id: UUID
    var type: GradeType
    var count: Int

    init(id: UUID = UUID(), type: GradeType, count: Int) {
        self.id = id
        self.type = type
        self.count = max(0, count)
    }
}
