import Foundation

struct ScannedGradeRow: Identifiable, Equatable {
    let id = UUID()
    var subjectName: String
    var matchedSubjectId: UUID?
    var points: Int?
    var halbjahrLabel: String?
    var halbjahrId: Int?
    var confidence: ScanConfidence
    var isSelected: Bool

    enum ScanConfidence: String {
        case high, medium, low
    }
}

struct ZeugnisScanResult: Equatable {
    var rows: [ScannedGradeRow]
    var detectedHalbjahrLabel: String?
}
