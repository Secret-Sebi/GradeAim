import Foundation

extension GradeCalculator {
    static func gradesForSubject(_ subject: Subject, halbjahr: Int, in grades: [Grade]) -> [Grade] {
        grades.filter { $0.subjectId == subject.id && ($0.halbjahr ?? halbjahr) == halbjahr }
    }

    static func klausurGrade(subject: Subject, halbjahr: Int, grades: [Grade]) -> Grade? {
        gradesForSubject(subject, halbjahr: halbjahr, in: grades).first { $0.type == .klausur && $0.sportArea == nil }
    }

    static func klausurGrades(subject: Subject, halbjahr: Int, grades: [Grade]) -> [Grade] {
        gradesForSubject(subject, halbjahr: halbjahr, in: grades).filter { $0.type == .klausur }
    }

    static func smallGrades(subject: Subject, halbjahr: Int, grades: [Grade]) -> [Grade] {
        gradesForSubject(subject, halbjahr: halbjahr, in: grades).filter { smallGradeTypes.contains($0.type) && $0.sportArea == nil }
    }

    static func regularSchulaufgabenGrades(subject: Subject, halbjahr: Int, grades: [Grade]) -> [Grade] {
        guard subject.regularSubjectType == .main else { return [] }
        return klausurGrades(subject: subject, halbjahr: halbjahr, grades: grades).filter { $0.sportArea == nil }
    }

    static func regularKleineTestGrades(subject: Subject, halbjahr: Int, grades: [Grade]) -> [Grade] {
        gradesForSubject(subject, halbjahr: halbjahr, in: grades)
            .filter { regularKleinerTestTypes.contains($0.type) && $0.sportArea == nil }
    }

    static func openRegularSchulaufgabenPlaceholders(subject: Subject, halbjahr: Int, grades: [Grade]) -> [Grade] {
        regularSchulaufgabenGrades(subject: subject, halbjahr: halbjahr, grades: grades).filter(\.isEmptyPlaceholder)
    }

    static func openRegularKleineTestPlaceholders(subject: Subject, halbjahr: Int, grades: [Grade]) -> [Grade] {
        regularKleineTestGrades(subject: subject, halbjahr: halbjahr, grades: grades).filter(\.isEmptyPlaceholder)
    }

    static func regularAverageGrade(_ grades: [Grade]) -> Double? {
        let values = grades.compactMap(\.points).map(Double.init)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    static func regularWeightedSubjectAverage(
        schulaufgabenAverage: Double?,
        kleineTestsAverage: Double?,
        weights: SubjectPerformanceWeights
    ) -> Double? {
        var weightedSum = 0.0
        var weightTotal = 0.0

        if let schulaufgabenAverage {
            weightedSum += schulaufgabenAverage * weights.schulaufgabe
            weightTotal += weights.schulaufgabe
        }
        if let kleineTestsAverage {
            weightedSum += kleineTestsAverage * weights.kleinerTest
            weightTotal += weights.kleinerTest
        }

        guard weightTotal > 0 else { return nil }
        // (SA-Schnitt × SA-Gewicht + Test-Schnitt × Test-Gewicht) / (SA-Gewicht + Test-Gewicht)
        return weightedSum / weightTotal
    }

    static func regularSubjectAverageFromGrades(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int
    ) -> Double? {
        let configuredSchulaufgaben = regularSchulaufgabenGrades(subject: subject, halbjahr: halbjahr, grades: grades)
            .filter { $0.points != nil }
        let configuredTests = regularKleineTestGrades(subject: subject, halbjahr: halbjahr, grades: grades)
            .filter { $0.points != nil }

        return regularWeightedSubjectAverage(
            schulaufgabenAverage: regularAverageGrade(configuredSchulaufgaben),
            kleineTestsAverage: regularAverageGrade(configuredTests),
            weights: subject.performanceWeights
        )
    }

    static func projectedRegularSubjectAverage(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int,
        schulaufgabenFill: RegularGradeFill? = nil,
        kleineTestsFill: RegularGradeFill? = nil
    ) -> Double? {
        var copy = gradesForSubject(subject, halbjahr: halbjahr, in: grades)

        if let schulaufgabenFill {
            let openIndices = copy.indices.filter { copy[$0].type == .klausur && copy[$0].isEmptyPlaceholder }
            applyRegularGradeFill(schulaufgabenFill, to: &copy, at: openIndices)
        }
        if let kleineTestsFill {
            let openIndices = copy.indices.filter {
                regularKleinerTestTypes.contains(copy[$0].type) && copy[$0].isEmptyPlaceholder
            }
            applyRegularGradeFill(kleineTestsFill, to: &copy, at: openIndices)
        }

        return regularSubjectAverageFromGrades(subject: subject, grades: copy, halbjahr: halbjahr)
    }

    static func projectedRegularSubjectAverage(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int,
        fillOpenSchulaufgabenWith: Int?,
        fillOpenKleineTestsWith: Int?
    ) -> Double? {
        projectedRegularSubjectAverage(
            subject: subject,
            grades: grades,
            halbjahr: halbjahr,
            schulaufgabenFill: fillOpenSchulaufgabenWith.map { .uniform($0) },
            kleineTestsFill: fillOpenKleineTestsWith.map { .uniform($0) }
        )
    }

    enum RegularGradeFill: Equatable {
        case uniform(Int)
        case individual([Int])
    }

    private static func applyRegularGradeFill(_ fill: RegularGradeFill, to grades: inout [Grade], at indices: [Int]) {
        guard !indices.isEmpty else { return }
        switch fill {
        case .uniform(let value):
            for index in indices {
                grades[index].points = value
            }
        case .individual(let values):
            for (offset, index) in indices.enumerated() where offset < values.count {
                grades[index].points = values[offset]
            }
        }
    }

    struct RegularMinimumRequiredSuggestion {
        let klausur: Int?
        let small: Int?
        let byGradeId: [UUID: Int]
    }

    static func regularMinimumRequiredSuggestion(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int,
        target: Double
    ) -> RegularMinimumRequiredSuggestion {
        let scale = GradingScale.regular
        let openSchulaufgaben = openRegularSchulaufgabenPlaceholders(
            subject: subject,
            halbjahr: halbjahr,
            grades: grades
        )
        let openTests = openRegularKleineTestPlaceholders(
            subject: subject,
            halbjahr: halbjahr,
            grades: grades
        )

        guard !openSchulaufgaben.isEmpty || !openTests.isEmpty else {
            return RegularMinimumRequiredSuggestion(klausur: nil, small: nil, byGradeId: [:])
        }

        var bestSchulaufgabenFill: [Int] = []
        var bestTestFill: [Int] = []
        var bestProjected = -Double.infinity
        var bestGradeSum = -1

        for schulaufgabenGrades in regularGradeCombinations(count: openSchulaufgaben.count) {
            for testGrades in regularGradeCombinations(count: openTests.count) {
                var byGradeId: [UUID: Int] = [:]
                for (index, grade) in openSchulaufgaben.enumerated() where index < schulaufgabenGrades.count {
                    byGradeId[grade.id] = schulaufgabenGrades[index]
                }
                for (index, grade) in openTests.enumerated() where index < testGrades.count {
                    byGradeId[grade.id] = testGrades[index]
                }

                guard let projected = projectedRegularSubjectAverage(
                    subject: subject,
                    grades: grades,
                    halbjahr: halbjahr,
                    fillByGradeId: byGradeId
                ), scale.isGoalReached(current: projected, target: target) else { continue }

                let gradeSum = schulaufgabenGrades.reduce(0, +) + testGrades.reduce(0, +)
                let isBetter = projected > bestProjected + 1e-12
                    || (abs(projected - bestProjected) <= 1e-12 && gradeSum > bestGradeSum)
                    || (abs(projected - bestProjected) <= 1e-12
                        && gradeSum == bestGradeSum
                        && isLexicographicallyLenient(
                            schulaufgabenGrades,
                            testGrades,
                            comparedToSchulaufgaben: bestSchulaufgabenFill,
                            comparedToTests: bestTestFill
                        ))
                if isBetter {
                    bestProjected = projected
                    bestGradeSum = gradeSum
                    bestSchulaufgabenFill = schulaufgabenGrades
                    bestTestFill = testGrades
                }
            }
        }

        guard bestProjected.isFinite else {
            return RegularMinimumRequiredSuggestion(klausur: nil, small: nil, byGradeId: [:])
        }

        var byGradeId: [UUID: Int] = [:]
        for (index, grade) in openSchulaufgaben.enumerated() where index < bestSchulaufgabenFill.count {
            byGradeId[grade.id] = bestSchulaufgabenFill[index]
        }
        for (index, grade) in openTests.enumerated() where index < bestTestFill.count {
            byGradeId[grade.id] = bestTestFill[index]
        }

        guard let verified = projectedRegularSubjectAverage(
            subject: subject,
            grades: grades,
            halbjahr: halbjahr,
            fillByGradeId: byGradeId
        ), scale.isGoalReached(current: verified, target: target) else {
            return RegularMinimumRequiredSuggestion(klausur: nil, small: nil, byGradeId: [:])
        }

        return RegularMinimumRequiredSuggestion(
            klausur: bestSchulaufgabenFill.isEmpty ? nil : bestSchulaufgabenFill.max(),
            small: bestTestFill.isEmpty ? nil : bestTestFill.max(),
            byGradeId: byGradeId
        )
    }

    static func projectedRegularSubjectAverage(
        subject: Subject,
        grades: [Grade],
        halbjahr: Int,
        fillByGradeId: [UUID: Int]
    ) -> Double? {
        var copy = gradesForSubject(subject, halbjahr: halbjahr, in: grades)
        for index in copy.indices {
            guard copy[index].isEmptyPlaceholder, let value = fillByGradeId[copy[index].id] else { continue }
            copy[index].points = value
        }
        return regularSubjectAverageFromGrades(subject: subject, grades: copy, halbjahr: halbjahr)
    }

    private static func isLexicographicallyLenient(
        _ schulaufgabenGrades: [Int],
        _ testGrades: [Int],
        comparedToSchulaufgaben otherSchulaufgaben: [Int],
        comparedToTests otherTests: [Int]
    ) -> Bool {
        let schulaufgabenMax = schulaufgabenGrades.max() ?? 0
        let testMax = testGrades.max() ?? 0
        let otherSchulaufgabenMax = otherSchulaufgaben.max() ?? 0
        let otherTestMax = otherTests.max() ?? 0

        if schulaufgabenMax != otherSchulaufgabenMax {
            return schulaufgabenMax > otherSchulaufgabenMax
        }
        return testMax > otherTestMax
    }

    private static func regularGradeCombinations(count: Int) -> [[Int]] {
        guard count > 0 else { return [[]] }
        var combinations: [[Int]] = [[]]
        for _ in 0..<count {
            var next: [[Int]] = []
            next.reserveCapacity(combinations.count * 6)
            for partial in combinations {
                for grade in 1...6 {
                    next.append(partial + [grade])
                }
            }
            combinations = next
        }
        return combinations
    }

    static func regularGradesWithBestCaseFill(subject: Subject, grades: [Grade], halbjahr: Int) -> [Grade] {
        var copy = gradesForSubject(subject, halbjahr: halbjahr, in: grades)

        for index in copy.indices where copy[index].isEmptyPlaceholder {
            if copy[index].type == .klausur, subject.regularSubjectType == .main {
                copy[index].points = 1
            } else if regularKleinerTestTypes.contains(copy[index].type) {
                copy[index].points = 1
            }
        }

        return copy
    }

    static func hasKlausur(subject: Subject, halbjahr: Int, grades: [Grade]) -> Bool {
        klausurGrade(subject: subject, halbjahr: halbjahr, grades: grades) != nil
    }

    static func canAddKlausur(subject: Subject, halbjahr: Int, grades: [Grade]) -> Bool {
        subject.gradingRule == .standard && !hasKlausur(subject: subject, halbjahr: halbjahr, grades: grades)
    }

    static func hasConfiguredPerformances(subject: Subject, grades: [Grade], halbjahr: Int) -> Bool {
        gradesForSubject(subject, halbjahr: halbjahr, in: grades).contains(where: \.isConfigured)
    }
}
