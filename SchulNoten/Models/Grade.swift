import Foundation

struct Grade: Identifiable, Codable, Equatable {
    var id: UUID
    var subjectId: UUID
    var points: Int
    var type: GradeType
    var date: Date
    var halbjahr: Int?
    var customWeight: Double?

    init(
        id: UUID = UUID(),
        subjectId: UUID,
        points: Int,
        type: GradeType,
        date: Date = Date(),
        halbjahr: Int? = nil,
        customWeight: Double? = nil
    ) {
        self.id = id
        self.subjectId = subjectId
        self.points = min(15, max(0, points))
        self.type = type
        self.date = date
        self.halbjahr = halbjahr
        self.customWeight = customWeight
    }

    func effectiveWeight(using weights: [GradeType: Double]) -> Double {
        customWeight ?? weights[type] ?? type.defaultWeight
    }
}
