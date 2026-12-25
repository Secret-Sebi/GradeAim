import Foundation

struct HalbjahrRecord: Identifiable, Codable, Equatable {
    var id: Int
    var targetPoints: Double
    var achievedPoints: Double?
    var isCompleted: Bool

    var title: String {
        switch id {
        case 1: return "12/1"
        case 2: return "12/2"
        case 3: return "13/1"
        case 4: return "13/2"
        default: return "\(id). Halbjahr"
        }
    }

    func statusText(language: AppLanguage) -> String {
        guard isCompleted, let achievedPoints else {
            return LocalizationCatalog.localized("halbjahr.notCompleted", language: language)
        }
        if GradeCalculator.isGoalReached(current: achievedPoints, target: targetPoints) {
            return LocalizationCatalog.localized("halbjahr.goalReached", language: language)
        }
        let diff = achievedPoints - targetPoints
        if diff > 0 {
            return LocalizationCatalog.localized(
                "halbjahr.goalExceeded",
                language: language,
                [GradeCalculator.formatAverage(diff)]
            )
        }
        return LocalizationCatalog.localized(
            "halbjahr.goalMissed",
            language: language,
            [GradeCalculator.formatAverage(abs(diff))]
        )
    }

    static func defaultRecords(defaultTarget: Double = 12.0) -> [HalbjahrRecord] {
        (1...4).map { HalbjahrRecord(id: $0, targetPoints: defaultTarget, achievedPoints: nil, isCompleted: false) }
    }
}

struct HalbjahrCompleteness: Equatable {
    let isComplete: Bool
    let missingSubjects: [String]
    let missingDetails: [String]

    var message: String? {
        guard !isComplete else { return nil }
        if !missingDetails.isEmpty {
            return LocalizationCatalog.localized(
                "halbjahr.incompleteDetails",
                language: .de,
                [missingDetails.joined(separator: ", ")]
            )
        }
        if !missingSubjects.isEmpty {
            return LocalizationCatalog.localized(
                "halbjahr.incompleteSubjects",
                language: .de,
                [missingSubjects.joined(separator: ", ")]
            )
        }
        return LocalizationCatalog.localized("halbjahr.incompleteGeneric", language: .de)
    }

    func localizedMessage(language: AppLanguage) -> String? {
        guard !isComplete else { return nil }
        if !missingDetails.isEmpty {
            return LocalizationCatalog.localized(
                "halbjahr.incompleteDetails",
                language: language,
                [missingDetails.joined(separator: ", ")]
            )
        }
        if !missingSubjects.isEmpty {
            return LocalizationCatalog.localized(
                "halbjahr.incompleteSubjects",
                language: language,
                [missingSubjects.joined(separator: ", ")]
            )
        }
        return LocalizationCatalog.localized("halbjahr.incompleteGeneric", language: language)
    }
}

enum HalbjahrCompletionResult: Equatable {
    case success
    case incomplete(String)
}
