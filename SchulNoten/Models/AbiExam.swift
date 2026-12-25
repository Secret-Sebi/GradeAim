import Foundation
import SwiftUI

enum AbiExamFormat: String, Codable, CaseIterable, Identifiable {
    case schriftlich = "Schriftlich"
    case muendlich = "Mündlich"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .schriftlich: return "S"
        case .muendlich: return "M"
        }
    }
}

struct AbiExamSlot: Identifiable, Codable, Equatable {
    var id: String
    var category: AbiExamCategory
    var subjectId: UUID?
    var format: AbiExamFormat?
    var componentSubtype: AbiComponentSubtype?
    var points: Int?
    var isUngraded: Bool
    var colorHex: String?
    var syncUpdatedAt: Date?

    init(
        id: String,
        category: AbiExamCategory = .regularExam,
        subjectId: UUID? = nil,
        format: AbiExamFormat? = nil,
        componentSubtype: AbiComponentSubtype? = nil,
        points: Int? = nil,
        isUngraded: Bool = false,
        colorHex: String? = nil
    ) {
        self.id = id
        self.category = category
        self.subjectId = subjectId
        self.format = format
        self.componentSubtype = componentSubtype
        self.points = points
        self.isUngraded = isUngraded
        self.colorHex = colorHex
    }

    var hasSubject: Bool {
        subjectId != nil
    }

    var hasScoredPoints: Bool {
        points != nil && !isUngraded
    }

    var isComplete: Bool {
        guard hasSubject else { return false }
        if category == .regularExam {
            return format != nil && hasScoredPoints
        }
        if !componentSubtypeAllowedCategories.isEmpty {
            return componentSubtype != nil && hasScoredPoints
        }
        return hasScoredPoints
    }

    var usesWrittenOralFormat: Bool {
        category == .regularExam
    }

    private var componentSubtypeAllowedCategories: Set<AbiExamCategory> {
        [.presentationExam]
    }

    func displayColor(subjects: [Subject]) -> Color {
        if let colorHex, let color = Color(hex: colorHex) {
            return color
        }
        if let subjectId,
           let subject = subjects.first(where: { $0.id == subjectId }) {
            return subject.color
        }
        return AppTheme.secondaryText.opacity(0.35)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let stringId = try? container.decode(String.self, forKey: .id) {
            id = stringId
        } else if let intId = try? container.decode(Int.self, forKey: .id) {
            id = "regular-\(intId)"
        } else {
            id = UUID().uuidString
        }
        category = try container.decodeIfPresent(AbiExamCategory.self, forKey: .category) ?? .regularExam
        subjectId = try container.decodeIfPresent(UUID.self, forKey: .subjectId)
        format = try container.decodeIfPresent(AbiExamFormat.self, forKey: .format)
        componentSubtype = try container.decodeIfPresent(AbiComponentSubtype.self, forKey: .componentSubtype)
        points = try container.decodeIfPresent(Int.self, forKey: .points)
        isUngraded = try container.decodeIfPresent(Bool.self, forKey: .isUngraded) ?? false
        colorHex = try container.decodeIfPresent(String.self, forKey: .colorHex)
    }

    enum CodingKeys: String, CodingKey {
        case id, category, subjectId, format, componentSubtype, points, isUngraded, colorHex
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(category, forKey: .category)
        try container.encodeIfPresent(subjectId, forKey: .subjectId)
        try container.encodeIfPresent(format, forKey: .format)
        try container.encodeIfPresent(componentSubtype, forKey: .componentSubtype)
        try container.encodeIfPresent(points, forKey: .points)
        try container.encode(isUngraded, forKey: .isUngraded)
        try container.encodeIfPresent(colorHex, forKey: .colorHex)
    }
}

enum AbiCalculator {
    struct EinbringungEntry: Equatable {
        let subject: Subject
        let halbjahr: Int
        let average: Double
    }

    static func validEinbringungen(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double]
    ) -> [EinbringungEntry] {
        var entries: [EinbringungEntry] = []
        for halbjahr in 1...4 {
            for subject in subjects {
                guard subject.isIncludedInOverall(for: halbjahr) else { continue }
                guard let average = GradeCalculator.subjectAverage(
                    for: subject,
                    grades: grades,
                    halbjahr: halbjahr
                ) else { continue }
                entries.append(EinbringungEntry(subject: subject, halbjahr: halbjahr, average: average))
            }
        }
        return entries
    }

    static func einbringungCount(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double]
    ) -> Int {
        validEinbringungen(subjects: subjects, grades: grades, weights: weights).count
    }

    static func regularExams(from all: [AbiExamSlot]) -> [AbiExamSlot] {
        all.filter { $0.category == .regularExam }
    }

    static func supplementaryExams(from all: [AbiExamSlot]) -> [AbiExamSlot] {
        all.filter { !$0.category.isRegular }
    }

    static func scoredPoints(from slots: [AbiExamSlot]) -> [Int] {
        slots.compactMap { slot in
            guard slot.category.isRegular, let points = slot.points, !slot.isUngraded else { return nil }
            return points
        }
    }

    static func average(from slots: [AbiExamSlot], rules: AbiRulesConfiguration) -> Double? {
        let regular = regularExams(from: slots)
        let scored = scoredPoints(from: regular).map(Double.init)
        guard !scored.isEmpty else { return nil }
        return scored.reduce(0, +) / Double(scored.count)
    }

    static func allComplete(_ slots: [AbiExamSlot], rules: AbiRulesConfiguration) -> Bool {
        let regular = regularExams(from: slots)
        guard regular.count == rules.regularExamCount else { return false }
        return regular.allSatisfy(\.isComplete)
    }

    static func boardMarks(
        from slots: [AbiExamSlot],
        subjects: [Subject],
        rules: AbiRulesConfiguration
    ) -> [AbiBoardMark] {
        let subjectNames = subjects.map(\.name)
        var marks: [AbiBoardMark] = []
        for slot in slots where slot.category.isRegular && slot.hasScoredPoints {
            guard let points = slot.points else { continue }
            let name = slot.subjectId
                .flatMap { id in subjects.first(where: { $0.id == id })?.name }
                ?? ""
            let abbreviation = SubjectAbbreviation.label(for: name, among: subjectNames)
            marks.append(
                AbiBoardMark(
                    id: "abi.\(slot.id)",
                    points: Double(points),
                    abbreviation: abbreviation,
                    isGolden: false
                )
            )
        }
        if allComplete(slots, rules: rules), let average = average(from: slots, rules: rules) {
            marks.append(
                AbiBoardMark(
                    id: "abi.golden",
                    points: average,
                    abbreviation: nil,
                    isGolden: true
                )
            )
        }
        return marks
    }

    static func fourHalbjahreAverage(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double]
    ) -> Double? {
        let entries = validEinbringungen(subjects: subjects, grades: grades, weights: weights)
        guard !entries.isEmpty else { return nil }
        let sum = entries.reduce(0.0) { $0 + $1.average }
        return sum / Double(entries.count)
    }

    static func overallScore(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double],
        exams: [AbiExamSlot],
        rules: AbiRulesConfiguration
    ) -> Double? {
        guard let blockI = fourHalbjahreAverage(subjects: subjects, grades: grades, weights: weights) else {
            return nil
        }
        guard let blockII = average(from: exams, rules: rules) else { return nil }
        return rules.combinedOverallPoints(blockI: blockI, blockII: blockII)
    }
}

enum SubjectAbbreviation {
    static func label(for name: String, among names: [String]) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let firstChar = trimmed.first else { return "?" }
        let first = String(firstChar).uppercased()
        let conflicting = names.contains { other in
            guard other != name else { return false }
            let otherTrimmed = other.trimmingCharacters(in: .whitespacesAndNewlines)
            return otherTrimmed.uppercased().hasPrefix(first)
        }
        guard conflicting, trimmed.count >= 2 else { return first }
        let second = trimmed[trimmed.index(after: trimmed.startIndex)]
        return first + String(second).lowercased()
    }
}
