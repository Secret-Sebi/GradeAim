import Foundation

enum SchoolType: String, Codable, Equatable, CaseIterable, Identifiable {
    case gymnasium
    case realschule

    var id: String { rawValue }

    func localizedLabel(language: AppLanguage) -> String {
        switch self {
        case .gymnasium:
            return LocalizationCatalog.localized("schoolType.gymnasium", language: language)
        case .realschule:
            return LocalizationCatalog.localized("schoolType.realschule", language: language)
        }
    }
}

enum AppMode: String, Codable, Equatable {
    case regular
    case abitur
}

enum SchoolModel: String, Codable, Equatable, CaseIterable, Identifiable {
    case g8
    case g9

    var id: String { rawValue }

    func localizedLabel(language: AppLanguage) -> String {
        switch self {
        case .g8: return LocalizationCatalog.localized("schoolModel.g8", language: language)
        case .g9: return LocalizationCatalog.localized("schoolModel.g9", language: language)
        }
    }
}

enum GradeLevelSelection: Codable, Equatable, Hashable, Identifiable {
    case regular(Int)
    case abitur

    var id: String {
        switch self {
        case .regular(let grade): return "regular-\(grade)"
        case .abitur: return "abitur"
        }
    }

    var mode: AppMode {
        switch self {
        case .abitur: return .abitur
        case .regular: return .regular
        }
    }

    func localizedLabel(language: AppLanguage) -> String {
        switch self {
        case .regular(let grade):
            return LocalizationCatalog.localized("gradeLevel.classN", language: language, [grade])
        case .abitur:
            return LocalizationCatalog.localized("gradeLevel.abitur", language: language)
        }
    }

    private enum CodingKeys: String, CodingKey {
        case kind, value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(String.self, forKey: .kind)
        switch kind {
        case "abitur":
            self = .abitur
        case "regular":
            self = .regular(try container.decode(Int.self, forKey: .value))
        default:
            self = .abitur
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .abitur:
            try container.encode("abitur", forKey: .kind)
        case .regular(let value):
            try container.encode("regular", forKey: .kind)
            try container.encode(value, forKey: .value)
        }
    }
}

enum SchoolSystemConfig {
    static func availableModels(for bundesland: Bundesland) -> [SchoolModel] {
        switch bundesland {
        case .bayern, .berlin, .brandenburg, .mecklenburgVorpommern, .sachsen, .sachsenAnhalt, .thueringen:
            return [.g9]
        default:
            return [.g8, .g9]
        }
    }

    static func requiresModelSelection(for bundesland: Bundesland) -> Bool {
        availableModels(for: bundesland).count > 1
    }

    static func defaultModel(for bundesland: Bundesland) -> SchoolModel {
        let models = availableModels(for: bundesland)
        if models.count == 1 { return models[0] }
        return bundesland.gymnasiumYears == 12 ? .g8 : .g9
    }

    static func gradeOptions(for model: SchoolModel) -> [GradeLevelSelection] {
        let classes: [Int]
        switch model {
        case .g9: classes = [5, 6, 7, 8, 9, 10, 11]
        case .g8: classes = [5, 6, 7, 8, 9, 10]
        }
        return classes.map { .regular($0) } + [.abitur]
    }

    static func resolvedModel(_ stored: SchoolModel?, bundesland: Bundesland) -> SchoolModel {
        stored ?? defaultModel(for: bundesland)
    }

    static func jahrgangsstufeLabel(for gradeLevel: GradeLevelSelection) -> String {
        switch gradeLevel {
        case .abitur: return "Q1"
        case .regular(let grade): return "\(grade)"
        }
    }
}

struct SubjectPerformanceWeights: Codable, Equatable {
    var schulaufgabe: Double
    var kleinerTest: Double
    var referat: Double

    static let `default` = SubjectPerformanceWeights(schulaufgabe: 2, kleinerTest: 1, referat: 0)

    static let schulaufgabeOptions: [Double] = [0.5, 1, 2, 3]
    static let kleinerTestOptions: [Double] = [0.5, 1, 2, 3]

    var isValid: Bool {
        schulaufgabe > 0 && kleinerTest > 0
    }

    static func formatMultiplier(_ value: Double) -> String {
        if abs(value - value.rounded()) < 0.001 {
            return String(format: "%.0f", value.rounded())
        }
        return String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",")
    }
}

struct GradingScale: Equatable {
    let min: Double
    let max: Double
    let step: Double
    let higherIsBetter: Bool

    static let abitur = GradingScale(min: 0, max: 15, step: 0.5, higherIsBetter: true)
    static let regular = GradingScale(min: 1, max: 6, step: 0.5, higherIsBetter: false)

    static func forMode(_ mode: AppMode) -> GradingScale {
        mode == .abitur ? .abitur : .regular
    }

    func clamp(_ value: Double) -> Double {
        Swift.min(max, Swift.max(min, value))
    }

    func clampInt(_ value: Int) -> Int {
        Int(clamp(Double(value)).rounded())
    }

    var pickerValues: [Int] {
        Array(Int(min)...Int(max))
    }

    /// Zahlenbox Regular Mode: 6 oben links → 1 unten rechts.
    var regularPickerGridValues: [Int] {
        [6, 5, 4, 3, 2, 1]
    }

    /// Zentrale GradeAim-Notenstufe für Anzeige und Zielerreichung (Unterstufe).
    /// Grenzen: ≤1,50→1, ≤2,50→2, ≤3,50→3, ≤4,50→4, ≤5,50→5, >5,50→6
    func displayGradeForHome(_ value: Double) -> Double {
        if higherIsBetter { return value }
        let clamped = clamp(value)
        return clamp(Double(Int(ceil(clamped - 0.5 - 1e-9))))
    }

    func isGoalReached(current: Double, target: Double) -> Bool {
        if higherIsBetter {
            return GradeCalculator.isGoalReached(current: current, target: target)
        }
        return displayGradeForHome(current) <= target + 0.000_001
    }

    func isGoalReachable(maxAchievable: Double, target: Double) -> Bool {
        if higherIsBetter {
            return GradeCalculator.isGoalReachable(maxAchievable: maxAchievable, target: target)
        }
        return displayGradeForHome(maxAchievable) <= target + 0.000_001
    }

    func normalizedRadius(for value: Double) -> Double {
        Double(TargetBoardMath.normalizedRadius(for: value, scale: self))
    }

    func isPerfectHit(_ value: Double) -> Bool {
        TargetBoardMath.isPerfectHit(value, scale: self)
    }

    func formatGradeAverage(_ value: Double) -> String {
        let roundedHundredths = (value * 100).rounded() / 100
        if abs(roundedHundredths - roundedHundredths.rounded()) < 0.001 {
            return String(format: "%.0f", roundedHundredths.rounded())
        }

        var formatted = String(format: "%.2f", roundedHundredths).replacingOccurrences(of: ".", with: ",")
        while formatted.contains(",") {
            if formatted.hasSuffix("0") {
                formatted.removeLast()
            } else if formatted.hasSuffix(",") {
                break
            } else {
                break
            }
        }
        return formatted
    }

    func baselineSuggestion(for target: Double) -> Int {
        clampInt(Int(target.rounded()))
    }

    func formatAverage(_ value: Double) -> String {
        if higherIsBetter {
            return GradeCalculator.formatAverage(value)
        }
        return formatGradeAverage(value)
    }

    func formatScoreDisplay(_ value: Double) -> String {
        if higherIsBetter {
            return GradeCalculator.formatScoreDisplay(value)
        }
        return formatGradeAverage(value)
    }

    func formatDetailedScore(_ value: Double) -> String {
        if higherIsBetter {
            return GradeCalculator.formatDetailedScore(value)
        }
        return formatGradeAverage(value)
    }

    func formatYearAverage(_ value: Double) -> String {
        GradeCalculator.formatPreciseDecimal(value)
    }
}

enum AssessmentTerminology {
    static func mainAssessmentTitle(language: AppLanguage, mode: AppMode) -> String {
        switch mode {
        case .abitur:
            return LocalizationCatalog.localized("subject.exam", language: language)
        case .regular:
            return LocalizationCatalog.localized("subject.schoolAssignment", language: language)
        }
    }

    static func smallPerformancesTitle(language: AppLanguage, mode: AppMode) -> String {
        switch mode {
        case .abitur:
            return LocalizationCatalog.localized("subject.smallPerformances", language: language)
        case .regular:
            return LocalizationCatalog.localized("subject.smallTests", language: language)
        }
    }

    static func smallPerformanceTitle(language: AppLanguage, mode: AppMode, index: Int) -> String {
        switch mode {
        case .abitur:
            return LocalizationCatalog.localized("subject.smallPerformanceN", language: language, [index])
        case .regular:
            return LocalizationCatalog.localized("subject.smallTestN", language: language, [index])
        }
    }

    static func currentScoreTitle(language: AppLanguage, mode: AppMode) -> String {
        switch mode {
        case .abitur:
            return LocalizationCatalog.localized("subject.note", language: language)
        case .regular:
            return LocalizationCatalog.localized("subject.currentGrade", language: language)
        }
    }

    static func targetScoreTitle(language: AppLanguage, mode: AppMode) -> String {
        switch mode {
        case .abitur:
            return LocalizationCatalog.localized("subject.targetGrade", language: language)
        case .regular:
            return LocalizationCatalog.localized("subject.targetGradeRegular", language: language)
        }
    }
}
