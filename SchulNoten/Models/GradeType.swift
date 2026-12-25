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

    func localizedName(language: AppLanguage) -> String {
        switch self {
        case .klausur: return LocalizationCatalog.localized("gradeType.klausur", language: language)
        case .test: return LocalizationCatalog.localized("gradeType.test", language: language)
        case .referat: return LocalizationCatalog.localized("gradeType.referat", language: language)
        case .muendlich: return LocalizationCatalog.localized("gradeType.muendlich", language: language)
        case .sonstige: return LocalizationCatalog.localized("gradeType.sonstige", language: language)
        }
    }

    static func weightSettingsCases(for mode: AppMode) -> [GradeType] {
        switch mode {
        case .abitur:
            return [.klausur, .test]
        case .regular:
            return []
        }
    }

    func weightSettingsLabel(language: AppLanguage, mode: AppMode) -> String {
        if mode == .abitur && self == .test {
            return LocalizationCatalog.localized("subject.smallPerformances", language: language)
        }
        return localizedName(language: language)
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
