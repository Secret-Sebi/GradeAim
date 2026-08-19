import Foundation

struct UserProfile: Codable, Equatable {
    var bundesland: Bundesland
    var schule: String
    var jahrgangsstufe: String
    var schoolYearLabel: String
    var targetPoints: Double
    var personalGoal: String
    var hasCompletedOnboarding: Bool

    static let `default` = UserProfile(
        bundesland: .bayern,
        schule: "",
        jahrgangsstufe: "Q1",
        schoolYearLabel: UserProfile.currentSchoolYearLabel(),
        targetPoints: 12.0,
        personalGoal: "",
        hasCompletedOnboarding: false
    )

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
}
