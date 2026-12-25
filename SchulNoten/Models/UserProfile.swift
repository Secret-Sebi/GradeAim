import Foundation

enum ScoreDisplayMode: String, Codable, CaseIterable, Identifiable {
    case germanGrades
    case points

    var id: String { rawValue }

    var title: String {
        switch self {
        case .germanGrades: return "Notenstufen"
        case .points: return "Punktestufen"
        }
    }

    func localizedTitle(language: AppLanguage) -> String {
        switch self {
        case .germanGrades: return LocalizationCatalog.localized("scoreDisplay.grades", language: language)
        case .points: return LocalizationCatalog.localized("scoreDisplay.points", language: language)
        }
    }

    var subtitle: String {
        switch self {
        case .germanGrades: return "1,0 – 6,0"
        case .points: return "0 – 15 Punkte"
        }
    }
}

struct UserProfile: Codable, Equatable {
    var bundesland: Bundesland
    var schule: String
    var jahrgangsstufe: String
    var schoolYearLabel: String
    var targetPoints: Double
    var personalGoal: String
    var hasCompletedOnboarding: Bool
    var abiturYear: Int?
    var homeScoreDisplayMode: ScoreDisplayMode
    var language: AppLanguage
    var mode: AppMode
    var schoolType: SchoolType
    var schoolModel: SchoolModel
    var gradeLevel: GradeLevelSelection
    var syncUpdatedAt: Date?

    static let `default` = UserProfile(
        bundesland: .bayern,
        schule: "",
        jahrgangsstufe: "Q1",
        schoolYearLabel: UserProfile.currentSchoolYearLabel(),
        targetPoints: 12.0,
        personalGoal: "",
        hasCompletedOnboarding: false,
        abiturYear: nil,
        homeScoreDisplayMode: .points,
        language: .de,
        mode: .abitur,
        schoolType: .gymnasium,
        schoolModel: .g9,
        gradeLevel: .abitur
    )

    var isAbiturMode: Bool { mode == .abitur }
    var isRealschule: Bool { schoolType == .realschule }
    var schoolContext: SchoolConfiguration.Context { SchoolConfiguration.Context(profile: self) }
    var gradingScale: GradingScale { GradingScale.forMode(mode) }

    var gymnasiumYears: Int {
        bundesland.gymnasiumYears
    }

    static func currentSchoolYearLabel(for date: Date = Date()) -> String {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        if month >= 8 {
            return "\(year)/\(String(year + 1).suffix(2))"
        } else {
            return "\(year - 1)/\(String(year).suffix(2))"
        }
    }

    static func selectableSchoolYearLabels(for date: Date = Date(), range: Int = 2) -> [String] {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        let startYear = month >= 8 ? year : year - 1
        return (-range...range).map { offset in
            let y = startYear + offset
            return "\(y)/\(String(y + 1).suffix(2))"
        }
    }

    enum CodingKeys: String, CodingKey {
        case bundesland, schule, jahrgangsstufe, schoolYearLabel, targetPoints
        case personalGoal, hasCompletedOnboarding, abiturYear, homeScoreDisplayMode, scoreDisplayMode, language
        case mode, schoolType, schoolModel, gradeLevel, syncUpdatedAt
    }

    init(
        bundesland: Bundesland,
        schule: String,
        jahrgangsstufe: String,
        schoolYearLabel: String,
        targetPoints: Double,
        personalGoal: String,
        hasCompletedOnboarding: Bool,
        abiturYear: Int?,
        homeScoreDisplayMode: ScoreDisplayMode = .points,
        language: AppLanguage = .de,
        mode: AppMode = .abitur,
        schoolType: SchoolType = .gymnasium,
        schoolModel: SchoolModel? = nil,
        gradeLevel: GradeLevelSelection = .abitur
    ) {
        self.bundesland = bundesland
        self.schule = schule
        self.jahrgangsstufe = jahrgangsstufe
        self.schoolYearLabel = schoolYearLabel
        self.targetPoints = targetPoints
        self.personalGoal = personalGoal
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.abiturYear = abiturYear
        self.homeScoreDisplayMode = homeScoreDisplayMode
        self.language = language
        self.mode = mode
        self.schoolType = schoolType
        self.schoolModel = schoolModel ?? SchoolSystemConfig.defaultModel(for: bundesland)
        self.gradeLevel = gradeLevel
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        bundesland = try container.decode(Bundesland.self, forKey: .bundesland)
        schule = try container.decode(String.self, forKey: .schule)
        jahrgangsstufe = try container.decode(String.self, forKey: .jahrgangsstufe)
        schoolYearLabel = try container.decode(String.self, forKey: .schoolYearLabel)
        targetPoints = try container.decode(Double.self, forKey: .targetPoints)
        personalGoal = try container.decode(String.self, forKey: .personalGoal)
        hasCompletedOnboarding = try container.decode(Bool.self, forKey: .hasCompletedOnboarding)
        abiturYear = try container.decodeIfPresent(Int.self, forKey: .abiturYear)
        if let stored = try container.decodeIfPresent(ScoreDisplayMode.self, forKey: .homeScoreDisplayMode) {
            homeScoreDisplayMode = stored
        } else {
            homeScoreDisplayMode = try container.decodeIfPresent(ScoreDisplayMode.self, forKey: .scoreDisplayMode) ?? .points
        }
        language = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .de
        mode = try container.decodeIfPresent(AppMode.self, forKey: .mode) ?? .abitur
        schoolType = try container.decodeIfPresent(SchoolType.self, forKey: .schoolType) ?? .gymnasium
        schoolModel = try container.decodeIfPresent(SchoolModel.self, forKey: .schoolModel)
            ?? SchoolSystemConfig.defaultModel(for: bundesland)
        gradeLevel = try container.decodeIfPresent(GradeLevelSelection.self, forKey: .gradeLevel) ?? .abitur
        syncUpdatedAt = try container.decodeIfPresent(Date.self, forKey: .syncUpdatedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(bundesland, forKey: .bundesland)
        try container.encode(schule, forKey: .schule)
        try container.encode(jahrgangsstufe, forKey: .jahrgangsstufe)
        try container.encode(schoolYearLabel, forKey: .schoolYearLabel)
        try container.encode(targetPoints, forKey: .targetPoints)
        try container.encode(personalGoal, forKey: .personalGoal)
        try container.encode(hasCompletedOnboarding, forKey: .hasCompletedOnboarding)
        try container.encodeIfPresent(abiturYear, forKey: .abiturYear)
        try container.encode(homeScoreDisplayMode, forKey: .homeScoreDisplayMode)
        try container.encode(language, forKey: .language)
        try container.encode(mode, forKey: .mode)
        try container.encode(schoolType, forKey: .schoolType)
        try container.encode(schoolModel, forKey: .schoolModel)
        try container.encode(gradeLevel, forKey: .gradeLevel)
        try container.encodeIfPresent(syncUpdatedAt, forKey: .syncUpdatedAt)
    }
}
