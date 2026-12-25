import Foundation

// MARK: - Result Types

struct WeightedAverageResult {
    let average: Double?
    let totalWeight: Double
    let gradeCount: Int
}

struct RequiredGradeResult {
    let requiredAverage: Double?
    let isAchievable: Bool
    let message: String
}

struct SimulationResult {
    let newAverage: Double?
    let previousAverage: Double?
    let difference: Double?
}

struct SubjectImpact {
    let subject: Subject
    let average: Double
    let impact: Double
    let isPositive: Bool
}

struct MonthlyAverage {
    let month: Date
    let label: String
    let average: Double
}

struct HalbjahrAnalysis {
    let halbjahr: HalbjahrRecord
    let negativeSubjects: [SubjectImpact]
    let recommendation: String?
}

struct SubjectGoalAdvice {
    let goalMet: Bool
    let isUnreachable: Bool
    let maxAchievable: Double
    let suggestedKlausur: Int?
    let suggestedSmall: Int?
    let hasOpenPerformances: Bool
    let suggestedByGradeId: [UUID: Int]

    var shouldShowWarning: Bool {
        !goalMet && hasOpenPerformances
    }

    func suggestedGrade(for gradeId: UUID) -> Int? {
        suggestedByGradeId[gradeId]
    }
}

private extension GradeCalculator {
    static func makeSubjectGoalAdvice(
        goalMet: Bool,
        isUnreachable: Bool,
        maxAchievable: Double,
        hasOpenPerformances: Bool,
        suggestedKlausur: Int? = nil,
        suggestedSmall: Int? = nil,
        suggestedByGradeId: [UUID: Int] = [:]
    ) -> SubjectGoalAdvice {
        SubjectGoalAdvice(
            goalMet: goalMet,
            isUnreachable: isUnreachable,
            maxAchievable: maxAchievable,
            suggestedKlausur: suggestedKlausur,
            suggestedSmall: suggestedSmall,
            hasOpenPerformances: hasOpenPerformances,
            suggestedByGradeId: suggestedByGradeId
        )
    }
}

// MARK: - Grade Calculator (0–15 Punkte)

enum GradeCalculator {
    static let minPoints = 0
    static let maxPoints = 15

    static let smallGradeTypes: [GradeType] = [.test, .muendlich, .referat, .sonstige]

    // MARK: - Halbjahr Formula

    static func usesSportAreaMarks(subject: Subject, grades: [Grade], halbjahr: Int) -> Bool {
        grades.contains {
            $0.subjectId == subject.id
                && ($0.halbjahr ?? halbjahr) == halbjahr
                && $0.sportArea != nil
        }
    }

    static func averagePoints(_ grades: [Grade]) -> Double {
        let scored = grades.compactMap(\.points)
        guard !scored.isEmpty else { return 0 }
        return Double(scored.reduce(0, +)) / Double(scored.count)
    }

    static func subjectHalbjahrAverage(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int? = nil,
        mode: AppMode = .abitur,
        profile: UserProfile? = nil
    ) -> Double? {
        if let profile, let halbjahr,
           SportLeistungsfachPolicy.applies(subject: subject, profile: profile, halbjahr: halbjahr),
           usesSportAreaMarks(subject: subject, grades: grades, halbjahr: halbjahr) {
            return SportLeistungsfachCalculator.semesterPoints(
                subjectId: subject.id,
                grades: grades,
                halbjahr: halbjahr,
                profile: profile
            ).map(Double.init)
        }

        if mode == .regular {
            guard let halbjahr else {
                return regularSubjectHalbjahrAverage(subject: subject, grades: grades, halbjahr: nil)
            }
            return regularSubjectHalbjahrAverage(subject: subject, grades: grades, halbjahr: halbjahr)
        }

        var subjectGrades = grades.filter { $0.subjectId == subject.id && $0.sportArea == nil }
        if let halbjahr {
            subjectGrades = subjectGrades.filter { ($0.halbjahr ?? halbjahr) == halbjahr }
        }
        guard !subjectGrades.isEmpty else { return nil }

        switch subject.gradingRule {
        case .smallOnly:
            let small = subjectGrades.filter { smallGradeTypes.contains($0.type) && $0.points != nil }
            let relevant = small.isEmpty ? subjectGrades.filter { $0.points != nil } : small
            guard !relevant.isEmpty else { return nil }
            return averagePoints(relevant)
        case .standard:
            let klausuren = subjectGrades.filter { $0.type == .klausur && $0.points != nil }
            let small = subjectGrades.filter { smallGradeTypes.contains($0.type) && $0.points != nil }
            let klausurAvg = klausuren.isEmpty ? nil : averagePoints(klausuren)
            let smallAvg = small.isEmpty ? nil : averagePoints(small)

            switch (klausurAvg, smallAvg) {
            case let (k?, s?): return (k + s) / 2
            case let (k?, nil): return k
            case let (nil, s?): return s
            case (nil, nil): return nil
            }
        }
    }

    static let regularKleinerTestTypes: Set<GradeType> = [.test, .muendlich, .sonstige]

    static func regularSubjectHalbjahrAverage(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int?
    ) -> Double? {
        guard let halbjahr else {
            return regularSubjectAverageFromAllHalbjahre(subject: subject, grades: grades)
        }
        return regularSubjectAverageFromGrades(subject: subject, grades: grades, halbjahr: halbjahr)
    }

    private static func regularSubjectAverageFromAllHalbjahre(subject: Subject, grades: [Grade]) -> Double? {
        let subjectGrades = grades.filter { $0.subjectId == subject.id && $0.points != nil && $0.sportArea == nil }
        guard !subjectGrades.isEmpty else { return nil }

        let schulaufgaben = subject.regularSubjectType == .main
            ? subjectGrades.filter { $0.type == .klausur }
            : []
        let kleineTests = subjectGrades.filter { regularKleinerTestTypes.contains($0.type) }

        return regularWeightedSubjectAverage(
            schulaufgabenAverage: regularAverageGrade(schulaufgaben),
            kleineTestsAverage: regularAverageGrade(kleineTests),
            weights: subject.performanceWeights
        )
    }

    static func regularOverallAverage(
        subjects: [Subject],
        grades: [Grade],
        halbjahr: Int?
    ) -> Double? {
        let scale = GradingScale.regular
        let flooredAverages = subjects.compactMap { subject -> Double? in
            guard let average = subjectHalbjahrAverage(
                subject: subject,
                grades: grades,
                halbjahr: halbjahr,
                mode: .regular
            ) else { return nil }
            return scale.displayGradeForHome(average)
        }
        guard !flooredAverages.isEmpty else { return nil }
        return flooredAverages.reduce(0, +) / Double(flooredAverages.count)
    }

    static func maxAchievableSubjectAverage(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int,
        mode: AppMode = .abitur
    ) -> Double {
        if mode == .regular {
            return regularMaxAchievableSubjectAverage(subject: subject, grades: grades, halbjahr: halbjahr)
        }
        let filled = gradesWithBestCaseFill(subject: subject, grades: grades, halbjahr: halbjahr)
        return subjectHalbjahrAverage(subject: subject, grades: filled, halbjahr: halbjahr, mode: mode) ?? 0
    }

    static func hasOpenPerformances(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int,
        mode: AppMode
    ) -> Bool {
        if mode == .regular {
            return !openRegularSchulaufgabenPlaceholders(subject: subject, halbjahr: halbjahr, grades: grades).isEmpty
                || !openRegularKleineTestPlaceholders(subject: subject, halbjahr: halbjahr, grades: grades).isEmpty
        }
        return abiturHasOpenPerformances(subject: subject, grades: grades, halbjahr: halbjahr)
    }

    static func abiturHasOpenPerformances(subject: Subject, grades: [Grade], halbjahr: Int) -> Bool {
        if subject.gradingRule == .standard {
            guard let klausur = klausurGrade(subject: subject, halbjahr: halbjahr, grades: grades) else {
                return true
            }
            if klausur.isEmptyPlaceholder {
                return true
            }
        }

        return !openSmallPlaceholderGrades(subject: subject, grades: grades, halbjahr: halbjahr).isEmpty
    }

    static func subjectGoalAdvice(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int,
        target: Double,
        mode: AppMode = .abitur,
        profile: UserProfile? = nil
    ) -> SubjectGoalAdvice {
        if let profile, SportLeistungsfachPolicy.applies(subject: subject, profile: profile, halbjahr: halbjahr),
           usesSportAreaMarks(subject: subject, grades: grades, halbjahr: halbjahr) {
            let evaluation = SportLeistungsfachCalculator.evaluate(
                subjectId: subject.id,
                grades: grades,
                halbjahr: halbjahr
            )
            if let points = evaluation.semesterPoints {
                let current = Double(points)
                return makeSubjectGoalAdvice(
                    goalMet: isGoalReached(current: current, target: target),
                    isUnreachable: false,
                    maxAchievable: current,
                    hasOpenPerformances: false
                )
            }
            return makeSubjectGoalAdvice(
                goalMet: false,
                isUnreachable: false,
                maxAchievable: target,
                hasOpenPerformances: true
            )
        }

        if mode == .regular {
            return regularSubjectGoalAdvice(
                subject: subject,
                grades: grades,
                halbjahr: halbjahr,
                target: target
            )
        }

        let openPerformances = hasOpenPerformances(
            subject: subject,
            grades: grades,
            halbjahr: halbjahr,
            mode: .abitur
        )
        let maxAchievable = maxAchievableSubjectAverage(
            subject: subject,
            grades: grades,
            halbjahr: halbjahr,
            mode: .abitur
        )
        let current = subjectHalbjahrAverage(subject: subject, grades: grades, halbjahr: halbjahr, mode: .abitur)

        if let current, isGoalReached(current: current, target: target) {
            return makeSubjectGoalAdvice(
                goalMet: true,
                isUnreachable: false,
                maxAchievable: maxAchievable,
                hasOpenPerformances: openPerformances
            )
        }

        if openPerformances, !isGoalReachable(maxAchievable: maxAchievable, target: target) {
            return makeSubjectGoalAdvice(
                goalMet: false,
                isUnreachable: true,
                maxAchievable: maxAchievable,
                hasOpenPerformances: true
            )
        }

        if !openPerformances {
            return makeSubjectGoalAdvice(
                goalMet: false,
                isUnreachable: false,
                maxAchievable: maxAchievable,
                hasOpenPerformances: false
            )
        }

        let klausurOpen = klausurNeedsScore(subject: subject, grades: grades, halbjahr: halbjahr)
        let smallOpen = !openSmallPlaceholderGrades(subject: subject, grades: grades, halbjahr: halbjahr).isEmpty

        if !hasConfiguredPerformances(subject: subject, grades: grades, halbjahr: halbjahr) {
            let baseline = baselineSuggestion(for: target)
            return makeSubjectGoalAdvice(
                goalMet: false,
                isUnreachable: false,
                maxAchievable: maxAchievable,
                hasOpenPerformances: true,
                suggestedKlausur: klausurOpen ? baseline : nil,
                suggestedSmall: smallOpen ? baseline : nil
            )
        }

        var suggestedKlausur: Int?
        var suggestedSmall: Int?

        if klausurOpen && smallOpen {
            searchLoop: for points in 0...maxPoints {
                for smallPoints in 0...maxPoints {
                    guard let projected = projectedSubjectAverage(
                        subject: subject,
                        grades: grades,
                        halbjahr: halbjahr,
                        fillKlausurWith: points,
                        fillSmallPlaceholdersWith: smallPoints
                    ), isGoalReached(current: projected, target: target) else { continue }
                    suggestedKlausur = points
                    suggestedSmall = smallPoints
                    break searchLoop
                }
            }
        } else if klausurOpen {
            for points in 0...maxPoints {
                guard let projected = projectedSubjectAverage(
                    subject: subject,
                    grades: grades,
                    halbjahr: halbjahr,
                    fillKlausurWith: points,
                    fillSmallPlaceholdersWith: nil
                ), isGoalReached(current: projected, target: target) else { continue }
                suggestedKlausur = points
                break
            }
        } else if smallOpen {
            for points in 0...maxPoints {
                guard let projected = projectedSubjectAverage(
                    subject: subject,
                    grades: grades,
                    halbjahr: halbjahr,
                    fillKlausurWith: nil,
                    fillSmallPlaceholdersWith: points
                ), isGoalReached(current: projected, target: target) else { continue }
                suggestedSmall = points
                break
            }
        }

        return makeSubjectGoalAdvice(
            goalMet: false,
            isUnreachable: false,
            maxAchievable: maxAchievable,
            hasOpenPerformances: true,
            suggestedKlausur: suggestedKlausur,
            suggestedSmall: suggestedSmall
        )
    }

    static func klausurNeedsScore(subject: Subject, grades: [Grade], halbjahr: Int) -> Bool {
        guard subject.gradingRule == .standard else { return false }
        guard let klausur = klausurGrade(subject: subject, halbjahr: halbjahr, grades: grades) else {
            return true
        }
        return klausur.isEmptyPlaceholder
    }

    static func openSmallPlaceholderGrades(subject: Subject, grades: [Grade], halbjahr: Int) -> [Grade] {
        smallGrades(subject: subject, halbjahr: halbjahr, grades: grades).filter(\.isEmptyPlaceholder)
    }

    static func gradesWithBestCaseFill(subject: Subject, grades: [Grade], halbjahr: Int) -> [Grade] {
        var copy = gradesForSubject(subject, halbjahr: halbjahr, in: grades)

        switch subject.gradingRule {
        case .standard:
            if let index = copy.firstIndex(where: { $0.type == .klausur }) {
                if copy[index].isEmptyPlaceholder {
                    copy[index].points = maxPoints
                }
            } else {
                copy.append(Grade(subjectId: subject.id, points: maxPoints, type: .klausur, halbjahr: halbjahr))
            }
            for index in copy.indices where smallGradeTypes.contains(copy[index].type) && copy[index].isEmptyPlaceholder {
                copy[index].points = maxPoints
            }
        case .smallOnly:
            for index in copy.indices where smallGradeTypes.contains(copy[index].type) && copy[index].isEmptyPlaceholder {
                copy[index].points = maxPoints
            }
        }

        return copy
    }

    private static func projectedSubjectAverage(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int,
        fillKlausurWith: Int?,
        fillSmallPlaceholdersWith: Int?,
        mode: AppMode = .abitur
    ) -> Double? {
        if mode == .regular {
            return projectedRegularSubjectAverage(
                subject: subject,
                grades: grades,
                halbjahr: halbjahr,
                fillOpenSchulaufgabenWith: fillKlausurWith,
                fillOpenKleineTestsWith: fillSmallPlaceholdersWith
            )
        }

        var copy = gradesForSubject(subject, halbjahr: halbjahr, in: grades)

        switch subject.gradingRule {
        case .standard:
            if let fillKlausurWith {
                if let index = copy.firstIndex(where: { $0.type == .klausur }) {
                    if copy[index].isEmptyPlaceholder {
                        copy[index].points = fillKlausurWith
                    }
                } else {
                    copy.append(
                        Grade(
                            subjectId: subject.id,
                            points: fillKlausurWith,
                            type: .klausur,
                            halbjahr: halbjahr
                        )
                    )
                }
            }
            if let fillSmallPlaceholdersWith {
                for index in copy.indices where smallGradeTypes.contains(copy[index].type) && copy[index].isEmptyPlaceholder {
                    copy[index].points = fillSmallPlaceholdersWith
                }
            }
        case .smallOnly:
            if let fillSmallPlaceholdersWith {
                for index in copy.indices where smallGradeTypes.contains(copy[index].type) && copy[index].isEmptyPlaceholder {
                    copy[index].points = fillSmallPlaceholdersWith
                }
            }
        }

        return subjectHalbjahrAverage(subject: subject, grades: copy, halbjahr: halbjahr, mode: mode)
    }

    static func maxAchievableOverall(
        subjects: [Subject],
        grades: [Grade],
        halbjahr: Int
    ) -> Double? {
        guard !subjects.isEmpty else { return nil }
        let values = subjects.map { maxAchievableSubjectAverage(subject: $0, grades: grades, halbjahr: halbjahr) }
        return values.reduce(0, +) / Double(values.count)
    }

    /// Nutzerziele bleiben unverändert; nur für Tests/Legacy-Aufrufer.
    static func adjustTargetIfUnreachable(
        currentTarget: Double,
        subjects: [Subject],
        grades: [Grade],
        halbjahr: Int
    ) -> Double {
        currentTarget
    }

    static func weightedAverage(
        grades: [Grade],
        weights: [GradeType: Double]
    ) -> WeightedAverageResult {
        guard !grades.isEmpty else {
            return WeightedAverageResult(average: nil, totalWeight: 0, gradeCount: 0)
        }

        var totalWeightedSum = 0.0
        var totalWeight = 0.0

        for grade in grades {
            guard let points = grade.points else { continue }
            let weight = grade.effectiveWeight(using: weights)
            totalWeightedSum += Double(points) * weight
            totalWeight += weight
        }

        guard totalWeight > 0 else {
            return WeightedAverageResult(average: nil, totalWeight: 0, gradeCount: grades.count)
        }

        return WeightedAverageResult(
            average: totalWeightedSum / totalWeight,
            totalWeight: totalWeight,
            gradeCount: grades.count
        )
    }

    static func subjectAverage(
        subjectId: UUID,
        grades: [Grade],
        weights: [GradeType: Double],
        subject: Subject? = nil,
        halbjahr: Int? = nil
    ) -> Double? {
        if let subject {
            return subjectHalbjahrAverage(subject: subject, grades: grades, halbjahr: halbjahr)
        }
        let subjectGrades = grades.filter { $0.subjectId == subjectId }
        return weightedAverage(grades: subjectGrades, weights: weights).average
    }

    static func subjectAverage(
        for subject: Subject,
        grades: [Grade],
        halbjahr: Int? = nil,
        mode: AppMode = .abitur,
        profile: UserProfile? = nil
    ) -> Double? {
        subjectHalbjahrAverage(subject: subject, grades: grades, halbjahr: halbjahr, mode: mode, profile: profile)
    }

    static func overallAverage(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double],
        halbjahr: Int? = nil,
        mode: AppMode = .abitur,
        profile: UserProfile? = nil
    ) -> Double? {
        if mode == .regular {
            return regularOverallAverage(subjects: subjects, grades: grades, halbjahr: halbjahr)
        }
        let averages = subjects.compactMap { subject -> Double? in
            subjectHalbjahrAverage(subject: subject, grades: grades, halbjahr: halbjahr, mode: mode, profile: profile)
        }
        guard !averages.isEmpty else { return nil }
        return averages.reduce(0, +) / Double(averages.count)
    }

    /// Home-Gesamtschnitt (Abitur): Mittelwert aus den gerundeten Fachpunkten (0–15), nicht aus präzisen Internwerten.
    static func homeAbiturOverallAverage(
        subjects: [Subject],
        grades: [Grade],
        halbjahr: Int?,
        mode: AppMode = .abitur,
        profile: UserProfile? = nil
    ) -> Double? {
        guard mode == .abitur else { return nil }
        let roundedAverages = subjects.compactMap { subject -> Double? in
            guard let precise = subjectHalbjahrAverage(
                subject: subject,
                grades: grades,
                halbjahr: halbjahr,
                mode: mode,
                profile: profile
            ) else { return nil }
            return Double(roundPointsForDisplay(precise))
        }
        guard !roundedAverages.isEmpty else { return nil }
        return roundedAverages.reduce(0, +) / Double(roundedAverages.count)
    }

    static func halbjahrAverage(
        halbjahr: Int,
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double]
    ) -> Double? {
        overallAverage(subjects: subjects, grades: grades, weights: weights, halbjahr: halbjahr)
    }

    // MARK: Weighted Average (legacy helpers)

    static func totalFutureWeight(
        planned: [PlannedPerformance],
        weights: [GradeType: Double]
    ) -> Double {
        planned.reduce(0.0) { sum, item in
            let w = weights[item.type] ?? item.type.defaultWeight
            return sum + Double(item.count) * w
        }
    }

    static func totalFutureCount(_ planned: [PlannedPerformance]) -> Int {
        planned.reduce(0) { $0 + $1.count }
    }

    // MARK: Required Future Points

    static func requiredFutureAverage(
        currentGrades: [Grade],
        weights: [GradeType: Double],
        targetAverage: Double,
        remainingCount: Int,
        futureWeightPerGrade: Double = 1.0
    ) -> RequiredGradeResult {
        guard remainingCount > 0 else {
            return RequiredGradeResult(
                requiredAverage: nil,
                isAchievable: false,
                message: "Bitte lege fest, welche Leistungen noch anstehen."
            )
        }

        let result = weightedAverage(grades: currentGrades, weights: weights)

        guard let currentAvg = result.average else {
            return RequiredGradeResult(
                requiredAverage: targetAverage,
                isAchievable: targetAverage >= 0 && targetAverage <= 15,
                message: "Du hast noch keine Leistungen. Dein Ziel von \(formatAverage(targetAverage)) Punkten ist dein Startpunkt."
            )
        }

        let totalSum = currentAvg * result.totalWeight
        let futureTotalWeight = Double(remainingCount) * futureWeightPerGrade
        let newTotalWeight = result.totalWeight + futureTotalWeight
        let required = (targetAverage * newTotalWeight - totalSum) / futureTotalWeight

        return evaluateRequired(required, target: targetAverage, remainingLabel: "\(remainingCount) Leistungen")
    }

    static func missingPerformances(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int
    ) -> [String] {
        switch subject.gradingRule {
        case .standard:
            var missing: [String] = []
            if !hasKlausur(subject: subject, halbjahr: halbjahr, grades: grades) {
                missing.append("Klausur")
            }
            let smallCount = smallGrades(subject: subject, halbjahr: halbjahr, grades: grades).count
            if smallCount < 2 {
                for index in (smallCount + 1)...2 {
                    missing.append("Kleine Leistung \(index)")
                }
            }
            return missing
        case .smallOnly:
            let smallCount = smallGrades(subject: subject, halbjahr: halbjahr, grades: grades).count
            guard smallCount < 2 else { return [] }
            return (smallCount + 1...2).map { "Kleine Leistung \($0)" }
        }
    }

    static func remainingPerformanceCount(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int
    ) -> Int {
        switch subject.gradingRule {
        case .standard:
            var remaining = 0
            if !hasKlausur(subject: subject, halbjahr: halbjahr, grades: grades) {
                remaining += 1
            }
            let smallCount = smallGrades(subject: subject, halbjahr: halbjahr, grades: grades).count
            remaining += max(0, 2 - smallCount)
            return remaining
        case .smallOnly:
            let smallCount = smallGrades(subject: subject, halbjahr: halbjahr, grades: grades).count
            return max(0, 2 - smallCount)
        }
    }

    static func halbjahrCompleteness(
        subjects: [Subject],
        grades: [Grade],
        halbjahr: Int
    ) -> HalbjahrCompleteness {
        var missingSubjects: [String] = []
        var missingDetails: [String] = []

        for subject in subjects {
            let missing = missingPerformances(subject: subject, grades: grades, halbjahr: halbjahr)
            guard !missing.isEmpty else { continue }
            missingSubjects.append(subject.name)
            missingDetails.append("\(subject.name) (\(missing.joined(separator: ", ")))")
        }

        return HalbjahrCompleteness(
            isComplete: missingSubjects.isEmpty,
            missingSubjects: missingSubjects,
            missingDetails: missingDetails
        )
    }

    static func requiredFutureAverageForSubject(
        subject: Subject,
        grades: [Grade],
        weights: [GradeType: Double],
        targetAverage: Double,
        halbjahr: Int = 1
    ) -> RequiredGradeResult {
        let subjectGrades = grades.filter {
            $0.subjectId == subject.id && ($0.halbjahr ?? halbjahr) == halbjahr && $0.sportArea == nil
        }
        let futureCount = remainingPerformanceCount(subject: subject, grades: grades, halbjahr: halbjahr)

        guard futureCount > 0 else {
            if let current = subjectHalbjahrAverage(subject: subject, grades: grades, halbjahr: halbjahr) {
                if isGoalReached(current: current, target: targetAverage) {
                    return RequiredGradeResult(
                        requiredAverage: current,
                        isAchievable: true,
                        message: "Dein aktueller Schnitt in \(subject.name) liegt bei \(formatAverage(current)) Punkten."
                    )
                }
            }
            return RequiredGradeResult(
                requiredAverage: nil,
                isAchievable: false,
                message: "Mit den vorhandenen Leistungen in \(subject.name) ist das Ziel von \(formatAverage(targetAverage)) Punkten nicht mehr erreichbar."
            )
        }

        let currentAverage = subjectHalbjahrAverage(subject: subject, grades: subjectGrades, halbjahr: halbjahr)

        guard currentAverage != nil else {
            return RequiredGradeResult(
                requiredAverage: targetAverage,
                isAchievable: true,
                message: "Du brauchst bei deinen nächsten Leistungen durchschnittlich etwa \(formatAverage(targetAverage)) Punkte."
            )
        }

        let remainingLabel = "\(futureCount) offene Leistungsblöcke"
        let hypothetical = maxAchievableSubjectAverage(subject: subject, grades: grades, halbjahr: halbjahr)
        if !isGoalReachable(maxAchievable: hypothetical, target: targetAverage) {
            return RequiredGradeResult(
                requiredAverage: nil,
                isAchievable: false,
                message: "Mit den verbleibenden Leistungen in \(subject.name) ist ein Schnitt von \(formatAverage(targetAverage)) Punkten nicht mehr erreichbar."
            )
        }

        var copy = subjectGrades
        switch subject.gradingRule {
        case .standard:
            if !copy.contains(where: { $0.type == .klausur }) {
                copy.append(Grade(subjectId: subject.id, points: 0, type: .klausur, halbjahr: halbjahr))
            }
        case .smallOnly:
            break
        }
        let smallCount = copy.filter { smallGradeTypes.contains($0.type) }.count
        for _ in 0..<max(0, 2 - smallCount) {
            copy.append(Grade(subjectId: subject.id, points: 0, type: .test, halbjahr: halbjahr))
        }

        var bestRequired = Double(maxPoints)
        for index in copy.indices {
            var trial = copy
            for points in stride(from: maxPoints, through: 0, by: -1) {
                trial[index].points = points
                if let avg = subjectHalbjahrAverage(subject: subject, grades: trial, halbjahr: halbjahr),
                   isGoalReached(current: avg, target: targetAverage) {
                    bestRequired = min(bestRequired, Double(points))
                    break
                }
            }
        }

        if bestRequired <= Double(maxPoints) {
            return RequiredGradeResult(
                requiredAverage: bestRequired,
                isAchievable: true,
                message: "Du brauchst bei deinen offenen Leistungen in \(subject.name) durchschnittlich etwa \(formatAverage(bestRequired)) Punkte."
            )
        }

        return evaluateRequired(bestRequired, target: targetAverage, remainingLabel: remainingLabel)
    }

    private static func evaluateRequired(
        _ required: Double,
        target: Double,
        remainingLabel: String
    ) -> RequiredGradeResult {
        if required < 0 {
            return RequiredGradeResult(
                requiredAverage: required,
                isAchievable: false,
                message: "Mit den verbleibenden Leistungen (\(remainingLabel)) ist ein Schnitt von \(formatAverage(target)) Punkten nicht mehr erreichbar."
            )
        }

        if required > Double(maxPoints) {
            return RequiredGradeResult(
                requiredAverage: required,
                isAchievable: false,
                message: "Mit den verbleibenden Leistungen (\(remainingLabel)) ist ein Schnitt von \(formatAverage(target)) Punkten nicht mehr erreichbar."
            )
        }

        return RequiredGradeResult(
            requiredAverage: required,
            isAchievable: true,
            message: "Du brauchst bei deinen nächsten Leistungen durchschnittlich etwa \(formatAverage(required)) Punkte."
        )
    }

    // MARK: Simulation

    static func simulateNewGrade(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double],
        newGrade: Grade
    ) -> SimulationResult {
        let previous = overallAverage(subjects: subjects, grades: grades, weights: weights)
        var simulated = grades
        simulated.append(newGrade)
        let newAvg = overallAverage(subjects: subjects, grades: simulated, weights: weights)
        let diff: Double? = {
            guard let prev = previous, let new = newAvg else { return nil }
            return new - prev
        }()
        return SimulationResult(newAverage: newAvg, previousAverage: previous, difference: diff)
    }

    static func simulateSubjectGrade(
        subjectId: UUID,
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double],
        newGrade: Grade
    ) -> SimulationResult {
        let previous = subjectAverage(subjectId: subjectId, grades: grades, weights: weights)
        var simulated = grades
        simulated.append(newGrade)
        let newAvg = subjectAverage(subjectId: subjectId, grades: simulated, weights: weights)
        let diff: Double? = {
            guard let prev = previous, let new = newAvg else { return nil }
            return new - prev
        }()
        return SimulationResult(newAverage: newAvg, previousAverage: previous, difference: diff)
    }

    static func simulateMultipleGrades(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double],
        simulatedGrades: [Grade]
    ) -> SimulationResult {
        let previous = overallAverage(subjects: subjects, grades: grades, weights: weights)
        let combined = grades + simulatedGrades
        let newAvg = overallAverage(subjects: subjects, grades: combined, weights: weights)
        let diff: Double? = {
            guard let prev = previous, let new = newAvg else { return nil }
            return new - prev
        }()
        return SimulationResult(newAverage: newAvg, previousAverage: previous, difference: diff)
    }

    static func simulateReportCard(
        subjects: [Subject],
        simulatedSubjectAverages: [UUID: Double]
    ) -> Double? {
        let values = subjects.compactMap { simulatedSubjectAverages[$0.id] }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    // MARK: Analysis

    static func subjectImpacts(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double],
        target: Double? = nil
    ) -> [SubjectImpact] {
        guard let overall = overallAverage(subjects: subjects, grades: grades, weights: weights) else {
            return []
        }

        return subjects.compactMap { subject -> SubjectImpact? in
            guard let avg = subjectAverage(subjectId: subject.id, grades: grades, weights: weights) else {
                return nil
            }
            let reference = target ?? overall
            let impact = reference - avg
            return SubjectImpact(
                subject: subject,
                average: avg,
                impact: abs(impact),
                isPositive: avg >= reference
            )
        }
        .sorted { $0.impact > $1.impact }
    }

    static func halbjahrAnalysis(
        record: HalbjahrRecord,
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double]
    ) -> HalbjahrAnalysis? {
        guard record.isCompleted, let achieved = record.achievedPoints else { return nil }
        let target = record.targetPoints
        let negative = subjectImpacts(subjects: subjects, grades: grades, weights: weights, target: target)
            .filter { !$0.isPositive }

        var recommendation: String?
        if achieved < target, let worst = negative.first {
            let gap = target - worst.average
            recommendation = "\(worst.subject.name) lag \(formatAverage(gap)) Punkte unter deinem Ziel. Wenn du dieses Fach im nächsten Halbjahr auf etwa \(formatPoints(Int(target.rounded()))) Punkte bringst, kannst du deinen Gesamtschnitt deutlich verbessern."
        }

        return HalbjahrAnalysis(halbjahr: record, negativeSubjects: negative, recommendation: recommendation)
    }

    static func monthlyDevelopment(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double],
        calendar: Calendar = .current
    ) -> [MonthlyAverage] {
        guard !grades.isEmpty else { return [] }

        let sorted = grades.sorted { $0.date < $1.date }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateFormat = "MMMM"

        var monthlyData: [Date: [Grade]] = [:]
        for grade in sorted {
            let components = calendar.dateComponents([.year, .month], from: grade.date)
            if let monthStart = calendar.date(from: components) {
                monthlyData[monthStart, default: []].append(grade)
            }
        }

        return monthlyData.keys.sorted().compactMap { monthStart -> MonthlyAverage? in
            var cumulativeGrades: [Grade] = []
            for (date, monthGrades) in monthlyData where date <= monthStart {
                cumulativeGrades.append(contentsOf: monthGrades)
            }
            guard let avg = overallAverage(subjects: subjects, grades: cumulativeGrades, weights: weights) else {
                return nil
            }
            return MonthlyAverage(month: monthStart, label: formatter.string(from: monthStart).capitalized, average: avg)
        }
    }

    static func goalProgress(current: Double, target: Double) -> Double {
        guard target > 0 else { return 1 }
        let progress = current / target
        return min(max(progress, 0), 1)
    }

    static func distanceToTarget(current: Double?, target: Double) -> String? {
        guard let current else { return nil }
        let diff = target - current
        if abs(diff) < 0.05 {
            return "Du hast dein Ziel erreicht!"
        } else if diff > 0 {
            return "Dir fehlen noch \(formatAverage(diff)) Punkte bis zu deinem Ziel."
        } else {
            return "Du liegst \(formatAverage(abs(diff))) Punkte über deinem Ziel – weiter so!"
        }
    }

    static func halbjahrResultMessage(target: Double, achieved: Double) -> String {
        let diff = achieved - target
        if abs(diff) < 0.05 {
            return "Du hast dein Ziel genau erreicht."
        } else if diff > 0 {
            return "Du hast dein Ziel um \(formatAverage(diff)) Punkte übertroffen."
        } else {
            return "Du hast dein Ziel um \(formatAverage(abs(diff))) Punkte verfehlt."
        }
    }

    // MARK: Formatting

    static func formatPoints(_ value: Int) -> String {
        "\(value)"
    }

    static func formatAverage(_ value: Double) -> String {
        formatPreciseDecimal(value)
    }

    /// Anzeige mit bis zu zwei Nachkommastellen, ohne unnötige Endnullen.
    static func formatPreciseDecimal(_ value: Double, maxFractionDigits: Int = 2) -> String {
        let factor = pow(10.0, Double(maxFractionDigits))
        let rounded = (value * factor).rounded() / factor
        if abs(rounded - rounded.rounded()) < 0.000_001 {
            return String(format: "%.0f", rounded.rounded())
        }

        var formatted = String(format: "%.\(maxFractionDigits)f", rounded)
            .replacingOccurrences(of: ".", with: ",")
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

    // MARK: - Display Rounding & German Grades

    private static let germanGradeAnchors: [(points: Double, grade: Double)] = [
        (15, 0.66), (14, 1.00), (13, 1.33), (12, 1.66), (11, 2.00),
        (10, 2.33), (9, 2.66), (8, 3.00), (7, 3.33), (6, 3.66),
        (5, 4.00), (4, 4.33), (3, 4.66), (2, 5.00), (1, 5.33), (0, 6.00)
    ]

    static func roundPointsForDisplay(_ points: Double) -> Int {
        let clamped = min(15.0, max(0.0, points))
        return Int(floor(clamped + 0.5))
    }

    static func pointsToGermanGrade(_ points: Double) -> Double {
        let clamped = min(15.0, max(0.0, points))
        for index in 0..<(germanGradeAnchors.count - 1) {
            let upper = germanGradeAnchors[index]
            let lower = germanGradeAnchors[index + 1]
            if clamped <= upper.points + 0.000_001, clamped >= lower.points - 0.000_001 {
                let span = upper.points - lower.points
                guard span > 0 else { return upper.grade }
                let progress = (clamped - lower.points) / span
                return lower.grade + (upper.grade - lower.grade) * progress
            }
        }
        return germanGradeAnchors.last?.grade ?? 6.0
    }

    static func formatGermanGrade(_ points: Double) -> String {
        formatPreciseDecimal(pointsToGermanGrade(points))
    }

    static func formatRoundedPointsDisplay(_ value: Double) -> String {
        "\(roundPointsForDisplay(value))"
    }

    static func formatSchnittDisplay(_ value: Double, mode: ScoreDisplayMode) -> String {
        switch mode {
        case .germanGrades:
            return formatGermanGrade(value)
        case .points:
            return formatRoundedPointsDisplay(value)
        }
    }

    /// Home Gesamtschnitt: exakter Wert ohne Rundung, Note aus linearem Mapping.
    static func formatHomeOverallSchnittDisplay(_ value: Double, mode: ScoreDisplayMode) -> String {
        switch mode {
        case .germanGrades:
            return formatGermanGrade(value)
        case .points:
            return formatDetailedScore(value)
        }
    }

    /// Home Zielschnitt: exakter Wert ohne Rundung.
    static func formatHomeTargetSchnittDisplay(_ value: Double, mode: ScoreDisplayMode) -> String {
        switch mode {
        case .germanGrades:
            return formatGermanGrade(value)
        case .points:
            return formatDetailedScore(value)
        }
    }

    static func formatPointBadgeDisplay(_ points: Int, mode: ScoreDisplayMode) -> String {
        switch mode {
        case .germanGrades:
            return formatGermanGrade(Double(points))
        case .points:
            return "\(points)"
        }
    }

    static func baselineSuggestion(for target: Double) -> Int {
        min(maxPoints, max(minPoints, Int(target.rounded())))
    }

    static func isGoalReached(current: Double, target: Double) -> Bool {
        roundPointsForDisplay(current) >= roundPointsForDisplay(target)
    }

    static func isGoalReachable(maxAchievable: Double, target: Double) -> Bool {
        roundPointsForDisplay(maxAchievable) >= roundPointsForDisplay(target)
    }

    static func formatScoreDisplay(_ value: Double) -> String {
        if abs(value - value.rounded()) < 0.05 {
            return String(format: "%.0f", value.rounded())
        }
        let oneDecimal = (value * 10).rounded() / 10
        if abs(value - oneDecimal) < 0.001 {
            return String(format: "%.1f", oneDecimal).replacingOccurrences(of: ".", with: ",")
        }
        return String(format: "%.2f", value).replacingOccurrences(of: ".", with: ",")
    }

    /// Home: einzelnes Abitur-Fach — immer ganze Punkte (0–15), unabhängig von der Schnitt-Darstellung.
    static func formatHomeAbiturSubjectPointsDisplay(_ value: Double) -> String {
        "\(roundPointsForDisplay(value))"
    }

    /// Home-Ansicht: präziser Schnitt ohne unnötige Endnullen.
    static func formatHomeSubjectAverage(_ value: Double, mode: ScoreDisplayMode = .points) -> String {
        switch mode {
        case .germanGrades:
            return formatGermanGrade(value)
        case .points:
            return formatPreciseDecimal(value)
        }
    }

    /// Fachansicht und Home: exakter Schnitt ohne unnötige Endnullen.
    static func formatDetailedScore(_ value: Double) -> String {
        formatPreciseDecimal(value)
    }

    // Abwärtskompatibilität
    static func formatGrade(_ value: Double) -> String { formatAverage(value) }

    // MARK: - Regular school grades (1–6)

    private static let regularMin = 1
    private static let regularMax = 6

    static func regularSubjectGoalAdvice(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int,
        target: Double
    ) -> SubjectGoalAdvice {
        let scale = GradingScale.regular
        let openPerformances = hasOpenPerformances(
            subject: subject,
            grades: grades,
            halbjahr: halbjahr,
            mode: .regular
        )
        let maxAchievable = regularMaxAchievableSubjectAverage(subject: subject, grades: grades, halbjahr: halbjahr)
        let current = subjectHalbjahrAverage(subject: subject, grades: grades, halbjahr: halbjahr, mode: .regular)

        if let current, scale.isGoalReached(current: current, target: target) {
            return makeSubjectGoalAdvice(
                goalMet: true,
                isUnreachable: false,
                maxAchievable: maxAchievable,
                hasOpenPerformances: openPerformances
            )
        }

        if openPerformances, !scale.isGoalReachable(maxAchievable: maxAchievable, target: target) {
            return makeSubjectGoalAdvice(
                goalMet: false,
                isUnreachable: true,
                maxAchievable: maxAchievable,
                hasOpenPerformances: true
            )
        }

        if !openPerformances {
            return makeSubjectGoalAdvice(
                goalMet: false,
                isUnreachable: false,
                maxAchievable: maxAchievable,
                hasOpenPerformances: false
            )
        }

        let schulaufgabenOpen = !openRegularSchulaufgabenPlaceholders(
            subject: subject,
            halbjahr: halbjahr,
            grades: grades
        ).isEmpty
        let kleineTestsOpen = !openRegularKleineTestPlaceholders(
            subject: subject,
            halbjahr: halbjahr,
            grades: grades
        ).isEmpty

        if !hasConfiguredPerformances(subject: subject, grades: grades, halbjahr: halbjahr) {
            let baseline = scale.baselineSuggestion(for: target)
            return makeSubjectGoalAdvice(
                goalMet: false,
                isUnreachable: false,
                maxAchievable: maxAchievable,
                hasOpenPerformances: true,
                suggestedKlausur: schulaufgabenOpen ? baseline : nil,
                suggestedSmall: kleineTestsOpen ? baseline : nil
            )
        }

        let minimumRequired = regularMinimumRequiredSuggestion(
            subject: subject,
            grades: grades,
            halbjahr: halbjahr,
            target: target
        )

        return makeSubjectGoalAdvice(
            goalMet: false,
            isUnreachable: false,
            maxAchievable: maxAchievable,
            hasOpenPerformances: true,
            suggestedKlausur: minimumRequired.klausur,
            suggestedSmall: minimumRequired.small,
            suggestedByGradeId: minimumRequired.byGradeId
        )
    }

    private static func regularMaxAchievableSubjectAverage(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int
    ) -> Double {
        let filled = regularGradesWithBestCaseFill(subject: subject, grades: grades, halbjahr: halbjahr)
        return subjectHalbjahrAverage(subject: subject, grades: filled, halbjahr: halbjahr, mode: .regular) ?? Double(regularMin)
    }
}
