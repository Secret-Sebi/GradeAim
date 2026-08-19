import XCTest
@testable import SchulNoten

final class GradeCalculatorTests: XCTestCase {

    let weights = GradeType.defaultWeights
    let mathId = UUID()
    let deutschId = UUID()

    func makeGrades() -> ([Subject], [Grade]) {
        let subjects = [
            Subject(id: mathId, name: "Mathematik"),
            Subject(id: deutschId, name: "Deutsch")
        ]
        let grades = [
            Grade(subjectId: mathId, points: 10, type: .test),
            Grade(subjectId: mathId, points: 14, type: .klausur),
            Grade(subjectId: deutschId, points: 8, type: .test),
            Grade(subjectId: deutschId, points: 12, type: .test)
        ]
        return (subjects, grades)
    }

    func testWeightedAverage() {
        let (_, grades) = makeGrades()
        let mathGrades = grades.filter { $0.subjectId == mathId }
        let result = GradeCalculator.weightedAverage(grades: mathGrades, weights: weights)
        // (10*1 + 14*2) / 3 = 38/3 ≈ 12.67
        XCTAssertNotNil(result.average)
        XCTAssertEqual(result.average!, 38.0 / 3.0, accuracy: 0.01)
    }

    func testOverallAverageIsMeanOfSubjectAverages() {
        let (subjects, grades) = makeGrades()
        let overall = GradeCalculator.overallAverage(subjects: subjects, grades: grades, weights: weights)
        let mathAvg = GradeCalculator.subjectAverage(subjectId: mathId, grades: grades, weights: weights)!
        let deutschAvg = GradeCalculator.subjectAverage(subjectId: deutschId, grades: grades, weights: weights)!
        XCTAssertEqual(overall!, (mathAvg + deutschAvg) / 2.0, accuracy: 0.01)
    }

    func testRequiredFutureAverage() {
        let grades = (1...5).map { _ in Grade(subjectId: mathId, points: 10, type: .test) }
        let result = GradeCalculator.requiredFutureAverage(
            currentGrades: grades,
            weights: weights,
            targetAverage: 12.0,
            remainingCount: 5
        )
        XCTAssertTrue(result.isAchievable)
        XCTAssertNotNil(result.requiredAverage)
        // (50 + 5x) / 10 = 12 → x = 14
        XCTAssertEqual(result.requiredAverage!, 14.0, accuracy: 0.01)
    }

    func testRequiredFutureAverageNotAchievable() {
        let grades = (1...5).map { _ in Grade(subjectId: mathId, points: 15, type: .test) }
        let result = GradeCalculator.requiredFutureAverage(
            currentGrades: grades,
            weights: weights,
            targetAverage: 16.0,
            remainingCount: 3
        )
        XCTAssertFalse(result.isAchievable)
    }

    func testSimulationImprovesAverage() {
        let (subjects, grades) = makeGrades()
        let newGrade = Grade(subjectId: mathId, points: 15, type: .klausur)
        let result = GradeCalculator.simulateNewGrade(
            subjects: subjects,
            grades: grades,
            weights: weights,
            newGrade: newGrade
        )
        XCTAssertNotNil(result.newAverage)
        XCTAssertNotNil(result.previousAverage)
        XCTAssertGreaterThan(result.newAverage!, result.previousAverage!)
    }

    func testFormatAverage() {
        XCTAssertEqual(GradeCalculator.formatAverage(12.5), "12,50")
        XCTAssertEqual(GradeCalculator.formatAverage(12.0), "12,0")
    }

    func testGoalProgress() {
        let progress = GradeCalculator.goalProgress(current: 10, target: 12)
        XCTAssertEqual(progress, 10.0 / 12.0, accuracy: 0.01)
    }
}
