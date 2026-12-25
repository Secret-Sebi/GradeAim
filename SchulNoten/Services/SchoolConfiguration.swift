import Foundation

/// Zentrale Schulart-Konfiguration – UI und AppState lesen hier statt verstreuter Sonderfälle.
enum SchoolConfiguration {

    struct Context: Equatable {
        var schoolType: SchoolType
        var bundesland: Bundesland
        var schoolModel: SchoolModel
        var gradeLevel: GradeLevelSelection

        init(schoolType: SchoolType, bundesland: Bundesland, schoolModel: SchoolModel, gradeLevel: GradeLevelSelection) {
            self.schoolType = schoolType
            self.bundesland = bundesland
            self.schoolModel = schoolModel
            self.gradeLevel = gradeLevel
        }

        init(profile: UserProfile) {
            schoolType = profile.schoolType
            bundesland = profile.bundesland
            schoolModel = profile.schoolModel
            gradeLevel = profile.gradeLevel
        }
    }

    static func requiresGymnasiumModelSelection(context: Context) -> Bool {
        guard context.schoolType == .gymnasium else { return false }
        return SchoolSystemConfig.requiresModelSelection(for: context.bundesland)
    }

    static func gradeOptions(context: Context) -> [GradeLevelSelection] {
        switch context.schoolType {
        case .gymnasium:
            return SchoolSystemConfig.gradeOptions(for: context.schoolModel)
        case .realschule:
            return (5...10).map { .regular($0) }
        }
    }

    static func allowsAbiturMode(context: Context) -> Bool {
        context.schoolType == .gymnasium
    }

    static func showsFinalExamsTab(context: Context, schoolYearLabel: String) -> Bool {
        guard context.schoolType == .realschule else { return false }
        return RealschuleGraduationExamProvider.resolve(
            bundesland: context.bundesland,
            schoolYearLabel: schoolYearLabel,
            gradeLevel: context.gradeLevel
        ).showsExamsNavigation
    }

    static func defaultOnboardingSubjects(context: Context) -> [String] {
        switch (context.schoolType, context.bundesland) {
        case (.realschule, .bayern):
            return RealschuleSubjectCatalog.bayernDefaultSubjectNames
        case (.realschule, _):
            return RealschuleSubjectCatalog.genericDefaultSubjectNames
        default:
            return ["Mathematik", "Deutsch", "Englisch"]
        }
    }

    static func workspaceKey(for gradeLevel: GradeLevelSelection, schoolType: SchoolType) -> String {
        switch gradeLevel {
        case .regular(let grade):
            return "workspace:\(schoolType.rawValue):regular:\(grade)"
        case .abitur:
            return "workspace:\(schoolType.rawValue):abitur"
        }
    }

    /// Alte Workspace-Keys vor Einführung von `schoolType` (Migration).
    static func legacyWorkspaceKey(for gradeLevel: GradeLevelSelection) -> String {
        switch gradeLevel {
        case .regular(let grade):
            return "workspace:regular:\(grade)"
        case .abitur:
            return "workspace:abitur"
        }
    }

    static func archiveIdentityKey(
        gradeLevel: GradeLevelSelection,
        schoolYearLabel: String,
        schoolType: SchoolType
    ) -> String {
        switch gradeLevel {
        case .regular(let grade):
            return "\(schoolType.rawValue):regular:\(grade):\(schoolYearLabel)"
        case .abitur:
            return "\(schoolType.rawValue):abitur:\(schoolYearLabel)"
        }
    }

    static func normalizedTarget(_ value: Double, context: Context) -> Double {
        GradingScale.forMode(context.gradeLevel.mode).clamp(value)
    }
}

enum RealschuleSubjectCatalog {
    static let genericDefaultSubjectNames = [
        "Deutsch",
        "Mathematik",
        "Englisch",
        "Physik",
        "Chemie",
        "Biologie",
        "Geschichte",
        "Geographie",
        "Sport"
    ]

    static let bayernDefaultSubjectNames = [
        "Deutsch",
        "Mathematik",
        "Englisch",
        "Physik",
        "Chemie",
        "Biologie",
        "Geschichte und Politik",
        "Geographie",
        "Sport",
        "Wirtschaft und Arbeitswelt"
    ]

    static func profileExamCandidateSubjects(from subjects: [Subject], bundesland: Bundesland) -> [Subject] {
        let fixed = Set(["Deutsch", "Mathematik", "Englisch"].map { $0.lowercased() })
        return subjects.filter { !fixed.contains($0.name.lowercased()) }
    }
}
