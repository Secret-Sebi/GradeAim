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

// MARK: - Grade Calculator (0–15 Punkte)

enum GradeCalculator {
    static let minPoints = 0
    static let maxPoints = 15

    // MARK: Weighted Average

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
            let weight = grade.effectiveWeight(using: weights)
            totalWeightedSum += Double(grade.points) * weight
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
        weights: [GradeType: Double]
    ) -> Double? {
        let subjectGrades = grades.filter { $0.subjectId == subjectId }
        return weightedAverage(grades: subjectGrades, weights: weights).average
    }

    static func overallAverage(
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double]
    ) -> Double? {
        let averages = subjects.compactMap { subject -> Double? in
            subjectAverage(subjectId: subject.id, grades: grades, weights: weights)
        }
        guard !averages.isEmpty else { return nil }
        return averages.reduce(0, +) / Double(averages.count)
    }

    static func halbjahrAverage(
        halbjahr: Int,
        subjects: [Subject],
        grades: [Grade],
        weights: [GradeType: Double]
    ) -> Double? {
        let filtered = grades.filter { $0.halbjahr == halbjahr }
        guard !filtered.isEmpty else { return nil }
        return overallAverage(subjects: subjects, grades: filtered, weights: weights)
    }

    // MARK: Planned Performances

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

    static func requiredFutureAverageForSubject(
        subject: Subject,
        grades: [Grade],
        weights: [GradeType: Double],
        targetAverage: Double
    ) -> RequiredGradeResult {
        let subjectGrades = grades.filter { $0.subjectId == subject.id }
        let planned = subject.plannedPerformances
        let futureWeight = totalFutureWeight(planned: planned, weights: weights)
        let futureCount = totalFutureCount(planned)

        guard futureCount > 0 else {
            return RequiredGradeResult(
                requiredAverage: nil,
                isAchievable: false,
                message: "Lege fest, welche Leistungen in \(subject.name) noch anstehen."
            )
        }

        let result = weightedAverage(grades: subjectGrades, weights: weights)

        guard let currentAvg = result.average else {
            return RequiredGradeResult(
                requiredAverage: targetAverage,
                isAchievable: true,
                message: "Du brauchst bei deinen nächsten Leistungen durchschnittlich etwa \(formatAverage(targetAverage)) Punkte."
            )
        }

        let totalSum = currentAvg * result.totalWeight
        let newTotalWeight = result.totalWeight + futureWeight
        let required = (targetAverage * newTotalWeight - totalSum) / futureWeight

        let performanceSummary = planned
            .filter { $0.count > 0 }
            .map { "\($0.count)× \($0.type.rawValue)" }
            .joined(separator: ", ")

        let base = evaluateRequired(required, target: targetAverage, remainingLabel: performanceSummary)
        if base.isAchievable {
            return RequiredGradeResult(
                requiredAverage: required,
                isAchievable: true,
                message: "Du brauchst bei deinen nächsten Leistungen (\(performanceSummary)) durchschnittlich etwa \(formatAverage(required)) Punkte, um dein Ziel zu erreichen."
            )
        }
        return base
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
        if abs(value - value.rounded()) < 0.05 {
            return String(format: "%.1f", value.rounded()).replacingOccurrences(of: ".", with: ",")
        }
        return String(format: "%.2f", value).replacingOccurrences(of: ".", with: ",")
    }

    // Abwärtskompatibilität
    static func formatGrade(_ value: Double) -> String { formatAverage(value) }
}
