import Foundation

enum SubjectGradingRule: Equatable {
    case standard
    case smallOnly

    static func rule(for subjectName: String) -> SubjectGradingRule {
        let name = subjectName.lowercased()
        if isSport(name) { return .smallOnly }
        if name.contains("w-seminar") || name.contains("w seminar") || name.contains("wseminar") {
            return .smallOnly
        }
        return .standard
    }

    static func isSport(_ name: String) -> Bool {
        name.lowercased().contains("sport")
    }
}
