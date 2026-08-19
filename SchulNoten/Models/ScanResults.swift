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

struct ScannedExamRow: Identifiable, Equatable {
    let id = UUID()
    var title: String
    var subjectName: String
    var matchedSubjectId: UUID?
    var date: Date?
    var kind: CalendarEventKind
    var colorHex: String
    var confidence: ScannedGradeRow.ScanConfidence
    var isSelected: Bool
}

struct ZeugnisScanResult: Equatable {
    var rows: [ScannedGradeRow]
    var detectedHalbjahrLabel: String?
}

struct ExamPlanScanResult: Equatable {
    var rows: [ScannedExamRow]
}
