import Foundation

struct GoalValidationResult {
    let projectedOverall: Double?
    let overallTarget: Double
    let isAchievable: Bool
    let message: String
    let suggestions: [GoalSuggestion]
    let realisticBestCase: Double?
    let suggestedNewTarget: Double?
}

struct GoalSuggestion: Identifiable {
    let id = UUID()
    let subjectName: String
    let currentTarget: Double
    let suggestedTarget: Double
    let message: String
}

enum GoalValidationService {

    static func validate(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double],
        overallTarget: Double
    ) -> GoalValidationResult {
        let subjectTargets = subjects.compactMap { subject -> (Subject, Double)? in
            guard let target = subject.targetPoints else { return nil }
            return (subject, target)
        }

        guard !subjectTargets.isEmpty else {
            let current = GradeCalculator.overallAverage(subjects: subjects, grades: grades, weights: weights)
            return GoalValidationResult(
                projectedOverall: current,
                overallTarget: overallTarget,
                isAchievable: true,
                message: "Lege Fachziele fest, um eine Prognose zu erhalten.",
                suggestions: [],
                realisticBestCase: nil,
                suggestedNewTarget: nil
            )
        }

        let projected = subjectTargets.map(\.1).reduce(0, +) / Double(subjectTargets.count)
        let isAchievable = GradeCalculator.isGoalReached(current: projected, target: overallTarget)

        var message: String
        var suggestions: [GoalSuggestion] = []

        if isAchievable {
            message = "Deine aktuellen Fachziele ergeben voraussichtlich einen Gesamtschnitt von \(GradeCalculator.formatAverage(projected)). Dein Ziel von \(GradeCalculator.formatAverage(overallTarget)) ist damit erreichbar."
        } else {
            message = "Mit deinen aktuellen Fachzielen erreichst du voraussichtlich einen Gesamtschnitt von \(GradeCalculator.formatAverage(projected))."
            suggestions = buildSuggestions(
                subjects: subjects,
                grades: grades,
                weights: weights,
                overallTarget: overallTarget,
                projected: projected
            )
            if let first = suggestions.prefix(2).map(\.message).joined(separator: " ") as String?, !first.isEmpty {
                message += " Für dein Gesamtziel von \(GradeCalculator.formatAverage(overallTarget)) müsstest du z. B.: \(first)"
            }
        }

        let bestCase = computeRealisticBestCase(subjects: subjects, grades: grades, weights: weights)
        let unreachable = bestCase.map { !GradeCalculator.isGoalReachable(maxAchievable: $0, target: overallTarget) } ?? false

        return GoalValidationResult(
            projectedOverall: projected,
            overallTarget: overallTarget,
            isAchievable: isAchievable && !unreachable,
            message: message,
            suggestions: suggestions,
            realisticBestCase: bestCase,
            suggestedNewTarget: unreachable ? bestCase : nil
        )
    }

    private static func buildSuggestions(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double],
        overallTarget: Double,
        projected: Double
    ) -> [GoalSuggestion] {
        let needed = overallTarget - projected
        guard needed > 0 else { return [] }

        return subjects.compactMap { subject -> GoalSuggestion? in
            let current = subject.targetPoints ?? overallTarget
            let boost = min(needed * 2, 3.0)
            let suggested = min(current + boost, 15)
            guard suggested > current + 0.05 else { return nil }
            return GoalSuggestion(
                subjectName: subject.name,
                currentTarget: current,
                suggestedTarget: suggested,
                message: "\(subject.name) von \(GradeCalculator.formatAverage(current)) auf \(GradeCalculator.formatAverage(suggested)) Punkte"
            )
        }
        .sorted { $0.suggestedTarget - $0.currentTarget > $1.suggestedTarget - $1.currentTarget }
        .prefix(3)
        .map { $0 }
    }

    private static func computeRealisticBestCase(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double]
    ) -> Double? {
        let averages = subjects.compactMap { subject -> Double? in
            if let avg = GradeCalculator.subjectAverage(subjectId: subject.id, grades: grades, weights: weights) {
                return avg
            }
            return subject.targetPoints
        }
        guard !averages.isEmpty else { return nil }

        let improved = subjects.map { subject -> Double in
            let subjectGrades = grades.filter { $0.subjectId == subject.id }
            let current = GradeCalculator.subjectAverage(subjectId: subject.id, grades: grades, weights: weights)
                ?? subject.targetPoints
                ?? 12

            var remaining = 0
            if subject.gradingRule == .standard && !GradeCalculator.hasKlausur(subject: subject, halbjahr: 1, grades: grades) {
                remaining += 1
            }
            let smallCount = GradeCalculator.smallGrades(subject: subject, halbjahr: 1, grades: grades).count
            remaining += max(0, 2 - smallCount)

            guard remaining > 0 else { return current }
            let result = GradeCalculator.requiredFutureAverage(
                currentGrades: subjectGrades,
                weights: weights,
                targetAverage: 15,
                remainingCount: remaining
            )
            if let req = result.requiredAverage, req <= 15 {
                return min(current + 1.5, 15)
            }
            return current
        }
        return improved.reduce(0, +) / Double(improved.count)
    }
}
