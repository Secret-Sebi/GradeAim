import XCTest
import SwiftUI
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

    func testHalbjahrFormulaStandardSubject() {
        let subject = Subject(id: mathId, name: "Mathematik")
        let grades = [
            Grade(subjectId: mathId, points: 10, type: .test),
            Grade(subjectId: mathId, points: 14, type: .klausur)
        ]
        let avg = GradeCalculator.subjectHalbjahrAverage(subject: subject, grades: grades)
        XCTAssertEqual(avg!, 12.0, accuracy: 0.01)
    }

    func testHalbjahrFormulaSmallOnlySubject() {
        let subject = Subject(id: UUID(), name: "Sport")
        let grades = [
            Grade(subjectId: subject.id, points: 8, type: .test),
            Grade(subjectId: subject.id, points: 12, type: .muendlich)
        ]
        let avg = GradeCalculator.subjectHalbjahrAverage(subject: subject, grades: grades)
        XCTAssertEqual(avg!, 10.0, accuracy: 0.01)
    }

    func testOverallAverageIsMeanOfSubjectAverages() {
        let (subjects, grades) = makeGrades()
        let overall = GradeCalculator.overallAverage(subjects: subjects, grades: grades, weights: weights)
        let mathAvg = GradeCalculator.subjectHalbjahrAverage(subject: subjects[0], grades: grades)!
        let deutschAvg = GradeCalculator.subjectHalbjahrAverage(subject: subjects[1], grades: grades)!
        XCTAssertEqual(overall!, (mathAvg + deutschAvg) / 2.0, accuracy: 0.01)
    }

    func testUserTargetIsNeverAutoAdjustedWhenUnreachable() {
        let subject = Subject(id: mathId, name: "Mathematik")
        let grades = [
            Grade(subjectId: mathId, points: 5, type: .klausur, halbjahr: 1),
            Grade(subjectId: mathId, points: 5, type: .test, halbjahr: 1)
        ]
        let adjusted = GradeCalculator.adjustTargetIfUnreachable(
            currentTarget: 14,
            subjects: [subject],
            grades: grades,
            halbjahr: 1
        )
        XCTAssertEqual(adjusted, 14, accuracy: 0.001)
    }

    @MainActor
    func testSubjectTargetUnchangedAfterPoorGrade() {
        let subjectId = UUID()
        var subject = Subject(id: subjectId, name: "Mathematik")
        subject.setTarget(14, for: 1)

        var data = AppData.empty
        data.profile.hasCompletedOnboarding = true
        data.subjects = [subject]
        data.currentHalbjahr = 1

        let appState = AppState(data: data)
        appState.setSubjectTarget(14, for: subjectId, halbjahr: 1)
        let targetBefore = appState.subjectTarget(for: subject, halbjahr: 1)
        let overallTargetBefore = appState.computedOverallTarget(for: 1)

        appState.addGrade(Grade(subjectId: subjectId, points: 5, type: .klausur, halbjahr: 1))

        XCTAssertEqual(appState.subjectTarget(for: subject, halbjahr: 1), targetBefore, accuracy: 0.001)
        XCTAssertEqual(appState.computedOverallTarget(for: 1), overallTargetBefore, accuracy: 0.001)
        XCTAssertFalse(appState.isSubjectGoalReachable(appState.data.subjects[0]))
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
        XCTAssertEqual(result.requiredAverage!, 14.0, accuracy: 0.01)
    }

    func testFormatAverage() {
        XCTAssertEqual(GradeCalculator.formatAverage(12.5), "12,50")
        XCTAssertEqual(GradeCalculator.formatAverage(12.0), "12,0")
    }

    func testGoalProgress() {
        let progress = GradeCalculator.goalProgress(current: 10, target: 12)
        XCTAssertEqual(progress, 10.0 / 12.0, accuracy: 0.01)
    }

    func testHalbjahrCompletenessStandardSubjectNeedsKlausurAndSmallGrades() {
        let subject = Subject(id: mathId, name: "Mathematik")
        let incomplete = GradeCalculator.halbjahrCompleteness(
            subjects: [subject],
            grades: [Grade(subjectId: mathId, points: 12, type: .klausur, halbjahr: 1)],
            halbjahr: 1
        )
        XCTAssertFalse(incomplete.isComplete)
        XCTAssertEqual(incomplete.missingSubjects, ["Mathematik"])
        XCTAssertTrue(incomplete.message?.contains("Kleine Leistung") == true)

        let complete = GradeCalculator.halbjahrCompleteness(
            subjects: [subject],
            grades: [
                Grade(subjectId: mathId, points: 12, type: .klausur, halbjahr: 1),
                Grade(subjectId: mathId, points: 10, type: .test, halbjahr: 1),
                Grade(subjectId: mathId, points: 11, type: .muendlich, halbjahr: 1)
            ],
            halbjahr: 1
        )
        XCTAssertTrue(complete.isComplete)
        XCTAssertTrue(complete.missingDetails.isEmpty)
    }

    func testSportLeistungskursUsesTheSameKlausurAverage() {
        var sport = Subject(id: UUID(), name: "Sport")
        sport.setCourseType(.lk, for: 1)
        XCTAssertEqual(sport.gradingRule, .standard)

        let withoutKlausur = GradeCalculator.halbjahrCompleteness(
            subjects: [sport],
            grades: [
                Grade(subjectId: sport.id, points: 12, type: .test, halbjahr: 1),
                Grade(subjectId: sport.id, points: 13, type: .muendlich, halbjahr: 1)
            ],
            halbjahr: 1
        )
        XCTAssertFalse(withoutKlausur.isComplete)

        let average = GradeCalculator.subjectHalbjahrAverage(
            subject: sport,
            grades: [
                Grade(subjectId: sport.id, points: 10, type: .klausur, halbjahr: 1),
                Grade(subjectId: sport.id, points: 14, type: .test, halbjahr: 1)
            ],
            halbjahr: 1,
            profile: .default
        )
        XCTAssertEqual(average ?? 0, 12, accuracy: 0.001)
    }

    @MainActor
    func testRenameSmallGradeChangesOnlyTheTitle() {
        let subject = Subject(id: UUID(), name: "Mathematik")
        let gradeId = UUID()
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        var data = AppData.empty
        data.profile.hasCompletedOnboarding = true
        data.subjects = [subject]
        data.currentHalbjahr = 1
        data.grades = [
            Grade(id: gradeId, subjectId: subject.id, points: 11, type: .test, date: date, halbjahr: 1, customTitle: "Kleiner Leistungsnachweis 1")
        ]
        let appState = AppState(data: data)

        XCTAssertTrue(appState.renameSmallGrade(id: gradeId, title: "Vokabeltest"))
        let renamed = appState.data.grades.first { $0.id == gradeId }
        XCTAssertEqual(renamed?.customTitle, "Vokabeltest")
        XCTAssertEqual(renamed?.points, 11)
        XCTAssertEqual(renamed?.date, date)
        XCTAssertEqual(renamed?.type, .test)
        XCTAssertEqual(renamed?.id, gradeId)

        XCTAssertFalse(appState.renameSmallGrade(id: gradeId, title: "   "))
        XCTAssertEqual(appState.data.grades.first { $0.id == gradeId }?.customTitle, "Vokabeltest")
        XCTAssertEqual(appState.data.grades.first { $0.id == gradeId }?.points, 11)
    }

    func testRenamedSmallGradeSurvivesEncoding() throws {
        var grade = Grade(subjectId: UUID(), points: 9, type: .muendlich, halbjahr: 2, customTitle: "Abfrage")
        grade.syncUpdatedAt = Date(timeIntervalSince1970: 1_700_000_100)
        let restored = try JSONDecoder().decode(Grade.self, from: JSONEncoder().encode(grade))
        XCTAssertEqual(restored.customTitle, "Abfrage")
        XCTAssertEqual(restored.points, 9)
        XCTAssertEqual(restored.id, grade.id)
    }

    func testHalbjahrCompletenessSportSkipsKlausur() {
        let sport = Subject(id: UUID(), name: "Sport")
        let incomplete = GradeCalculator.halbjahrCompleteness(
            subjects: [sport],
            grades: [Grade(subjectId: sport.id, points: 12, type: .test, halbjahr: 1)],
            halbjahr: 1
        )
        XCTAssertFalse(incomplete.isComplete)

        let complete = GradeCalculator.halbjahrCompleteness(
            subjects: [sport],
            grades: [
                Grade(subjectId: sport.id, points: 12, type: .test, halbjahr: 1),
                Grade(subjectId: sport.id, points: 13, type: .muendlich, halbjahr: 1)
            ],
            halbjahr: 1
        )
        XCTAssertTrue(complete.isComplete)
    }

    @MainActor
    func testLKConversionReEnablesInclusion() {
        let subjectId = UUID()
        var subject = Subject(id: subjectId, name: "Mathematik")
        subject.setIncludedInOverall(false, for: 1)

        var data = AppData.empty
        data.profile.hasCompletedOnboarding = true
        data.subjects = [subject]
        data.currentHalbjahr = 1

        let appState = AppState(data: data)
        appState.setSubjectCourseType(.lk, for: subjectId, halbjahr: 1)

        XCTAssertTrue(appState.data.subjects[0].isIncludedInOverall(for: 1))
        XCTAssertTrue(appState.data.subjects[0].isEffectivelyIncludedInOverall(for: 1))
    }

    @MainActor
    func testAbiSubjectCannotBeAssignedTwice() {
        let math = Subject(name: "Mathematik")
        let deutsch = Subject(name: "Deutsch")

        var data = AppData.empty
        data.profile.hasCompletedOnboarding = true
        data.subjects = [math, deutsch]
        data.abiExams = AbiRulesProvider.defaultRegularSlots(for: AbiRulesProvider.rules(for: .default))

        let appState = AppState(data: data)
        guard let firstSlot = appState.data.abiExams.first?.id,
              let secondSlot = appState.data.abiExams.dropFirst().first?.id else {
            XCTFail("Missing abi exam slots")
            return
        }

        appState.assignAbiSubject(slotId: firstSlot, subjectId: math.id)
        appState.assignAbiSubject(slotId: secondSlot, subjectId: math.id)

        let assignedMathSlots = appState.data.abiExams.filter { $0.subjectId == math.id }
        XCTAssertEqual(assignedMathSlots.count, 1)
        XCTAssertFalse(appState.assignedAbiSubjectIds(excludingSlotId: firstSlot).contains(math.id))
    }

    @MainActor
    func testResetGradePointsKeepsKlausurPlaceholder() {
        let subjectId = UUID()
        let subject = Subject(id: subjectId, name: "Mathematik")

        var data = AppData.empty
        data.profile.hasCompletedOnboarding = true
        data.subjects = [subject]
        data.currentHalbjahr = 1

        let appState = AppState(data: data)
        let grade = Grade(subjectId: subjectId, points: 12, type: .klausur, halbjahr: 1)
        appState.addGrade(grade)

        XCTAssertEqual(appState.data.grades.count, 1)
        appState.resetGradePoints(appState.data.grades[0])

        XCTAssertEqual(appState.data.grades.count, 1)
        XCTAssertNil(appState.data.grades[0].points)
        XCTAssertFalse(appState.data.grades[0].isUngraded)
        XCTAssertTrue(appState.data.grades[0].isEmptyPlaceholder)
    }

    func testSubjectGoalAdviceUsesTargetWhenNoConfiguredPerformances() {
        let subject = Subject(id: mathId, name: "Mathematik")
        let emptyKlausur = Grade(subjectId: mathId, type: .klausur, halbjahr: 1)
        let emptySmall = Grade(subjectId: mathId, type: .test, halbjahr: 1)
        let grades = [emptyKlausur, emptySmall]

        let advice = GradeCalculator.subjectGoalAdvice(
            subject: subject,
            grades: grades,
            halbjahr: 1,
            target: 12
        )

        XCTAssertEqual(advice.suggestedKlausur, 12)
        XCTAssertEqual(advice.suggestedSmall, 12)
    }

    func testSubjectGoalAdviceUsesTargetForDifferentGoals() {
        let subject = Subject(id: mathId, name: "Mathematik")

        for target in [15.0, 3.0] {
            let grades = [
                Grade(subjectId: mathId, type: .klausur, halbjahr: 1),
                Grade(subjectId: mathId, type: .test, halbjahr: 1)
            ]
            let advice = GradeCalculator.subjectGoalAdvice(
                subject: subject,
                grades: grades,
                halbjahr: 1,
                target: target
            )
            let expected = Int(target.rounded())
            XCTAssertEqual(advice.suggestedKlausur, expected, "Klausur for target \(target)")
            XCTAssertEqual(advice.suggestedSmall, expected, "Small for target \(target)")
        }
    }

    func testSubjectGoalAdviceAdjustsAfterConfiguredPerformances() {
        let subject = Subject(id: mathId, name: "Mathematik")
        let grades = [
            Grade(subjectId: mathId, points: 8, type: .test, halbjahr: 1),
            Grade(subjectId: mathId, type: .klausur, halbjahr: 1),
            Grade(subjectId: mathId, type: .test, halbjahr: 1)
        ]

        let advice = GradeCalculator.subjectGoalAdvice(
            subject: subject,
            grades: grades,
            halbjahr: 1,
            target: 12
        )

        XCTAssertNotEqual(advice.suggestedKlausur, 12)
        XCTAssertNotNil(advice.suggestedKlausur)
    }

    func testSchoolSystemConfigG9IncludesClass11() {
        XCTAssertTrue(
            SchoolSystemConfig.gradeOptions(for: .g9).contains(.regular(11))
        )
    }

    func testSchoolSystemConfigG8ExcludesClass11() {
        XCTAssertFalse(
            SchoolSystemConfig.gradeOptions(for: .g8).contains(.regular(11))
        )
    }

    func testRegularSubjectGoalAdviceUsesTargetWhenEmpty() {
        let subject = Subject(id: mathId, name: "Mathematik")
        let grades = [
            Grade(subjectId: mathId, type: .klausur, halbjahr: 1),
            Grade(subjectId: mathId, type: .test, halbjahr: 1)
        ]

        let advice = GradeCalculator.subjectGoalAdvice(
            subject: subject,
            grades: grades,
            halbjahr: 1,
            target: 2,
            mode: .regular
        )

        XCTAssertEqual(advice.suggestedKlausur, 2)
        XCTAssertEqual(advice.suggestedSmall, 2)
    }

    func testRegularGoalAdviceAfterConfiguredGrade() {
        let subject = Subject(id: mathId, name: "Mathematik")
        let grades = [
            Grade(subjectId: mathId, points: 4, type: .test, halbjahr: 1),
            Grade(subjectId: mathId, type: .klausur, halbjahr: 1),
            Grade(subjectId: mathId, type: .test, halbjahr: 1)
        ]

        let advice = GradeCalculator.subjectGoalAdvice(
            subject: subject,
            grades: grades,
            halbjahr: 1,
            target: 2,
            mode: .regular
        )

        XCTAssertNotEqual(advice.suggestedKlausur, 2)
    }

    func testRegularGradeAverageFormatting() {
        let scale = GradingScale.regular
        XCTAssertEqual(scale.formatGradeAverage(2.0), "2")
        XCTAssertEqual(scale.formatGradeAverage(3.0), "3")
        XCTAssertEqual(scale.formatGradeAverage(2.54), "2,54")
        XCTAssertEqual(scale.formatGradeAverage(2.40), "2,4")
        XCTAssertEqual(scale.formatGradeAverage(1.50), "1,5")
    }

    func testRegularTargetBoardRadiusMapping() {
        let scale = GradingScale.regular
        XCTAssertEqual(TargetBoardMath.normalizedRadius(for: 1, scale: scale), 0, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.normalizedRadius(for: 2, scale: scale), 0.2, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.normalizedRadius(for: 3, scale: scale), 0.4, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.normalizedRadius(for: 4, scale: scale), 0.6, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.normalizedRadius(for: 5, scale: scale), 0.8, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.normalizedRadius(for: 6, scale: scale), 1.0, accuracy: 0.001)
    }

    func testRegularGradeColorsAreNotInverted() {
        XCTAssertEqual(AppTheme.regularGradeColorInteger(1), AppTheme.boardDarkGreen)
        XCTAssertEqual(AppTheme.regularGradeColorInteger(2), AppTheme.boardGreen)
        XCTAssertEqual(AppTheme.regularGradeColorInteger(6), AppTheme.boardRed)
    }

    func testRegularPickerGridOrder() {
        XCTAssertEqual(GradingScale.regular.regularPickerGridValues, [6, 5, 4, 3, 2, 1])
    }

    func testRegularYearAverageUsesFlooredSubjectValues() {
        let math = Subject(id: mathId, name: "Mathematik")
        let deutsch = Subject(id: deutschId, name: "Deutsch")
        let grades = [
            Grade(subjectId: mathId, points: 2, type: .klausur, halbjahr: 1),
            Grade(subjectId: mathId, points: 2, type: .test, halbjahr: 1),
            Grade(subjectId: deutschId, points: 3, type: .test, halbjahr: 1)
        ]

        let mathAvg = GradeCalculator.subjectHalbjahrAverage(
            subject: math,
            grades: grades,
            halbjahr: 1,
            mode: .regular
        )!
        let deutschAvg = GradeCalculator.subjectHalbjahrAverage(
            subject: deutsch,
            grades: grades,
            halbjahr: 1,
            mode: .regular
        )!
        XCTAssertEqual(mathAvg, 2.0, accuracy: 0.01)
        XCTAssertEqual(deutschAvg, 3.0, accuracy: 0.01)

        let overall = GradeCalculator.overallAverage(
            subjects: [math, deutsch],
            grades: grades,
            weights: weights,
            halbjahr: 1,
            mode: .regular
        )!
        XCTAssertEqual(overall, 2.5, accuracy: 0.01)
        XCTAssertEqual(GradingScale.regular.formatYearAverage(overall), "2,50")
    }

    func testAbiturTargetBoardRadiusUnchanged() {
        XCTAssertEqual(TargetBoardMath.normalizedRadius(for: 15), 0.02, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.normalizedRadius(for: 0), 1.18, accuracy: 0.001)
    }

    func testRegularGradeAngles() {
        XCTAssertEqual(TargetBoardMath.regularGradeAngle(for: 1), .pi / 4, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.regularGradeAngle(for: 2), .pi / 2, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.regularGradeAngle(for: 3), 3 * .pi / 4, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.regularGradeAngle(for: 4), 5 * .pi / 4, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.regularGradeAngle(for: 5), 3 * .pi / 2, accuracy: 0.001)
        XCTAssertEqual(TargetBoardMath.regularGradeAngle(for: 6), 7 * .pi / 4, accuracy: 0.001)
    }

    func testRegularGoalReachedUsesFloor() {
        let scale = GradingScale.regular
        XCTAssertTrue(scale.isGoalReached(current: 1.5, target: 1))
        XCTAssertTrue(scale.isGoalReached(current: 1.99, target: 1))
        XCTAssertTrue(scale.isGoalReached(current: 2.99, target: 2))
        XCTAssertFalse(scale.isGoalReached(current: 2.01, target: 1))
    }

    func testRegularDisplayGradeForHomeUsesFloor() {
        let scale = GradingScale.regular
        XCTAssertEqual(scale.displayGradeForHome(1.5), 1)
        XCTAssertEqual(scale.displayGradeForHome(2.99), 2)
        XCTAssertEqual(scale.formatGradeAverage(scale.displayGradeForHome(1.2)), "1")
    }

    func testRegularWeightedSubjectAverage() {
        var subject = Subject(id: mathId, name: "Mathematik")
        subject.performanceWeights = SubjectPerformanceWeights(schulaufgabe: 2, kleinerTest: 1, referat: 0)
        let grades = [
            Grade(subjectId: mathId, points: 2, type: .klausur, halbjahr: 1),
            Grade(subjectId: mathId, points: 4, type: .test, halbjahr: 1)
        ]

        let avg = GradeCalculator.subjectHalbjahrAverage(
            subject: subject,
            grades: grades,
            halbjahr: 1,
            mode: .regular
        )
        XCTAssertEqual(avg!, 8.0 / 3.0, accuracy: 0.01)
    }

    func testRegularWeightedSubjectAverageChangesWithWeights() {
        var subject = Subject(id: mathId, name: "Mathematik")
        subject.performanceWeights = SubjectPerformanceWeights(schulaufgabe: 1, kleinerTest: 1, referat: 0)
        let grades = [
            Grade(subjectId: mathId, points: 2, type: .klausur, halbjahr: 1),
            Grade(subjectId: mathId, points: 4, type: .test, halbjahr: 1)
        ]

        let avg = GradeCalculator.subjectHalbjahrAverage(
            subject: subject,
            grades: grades,
            halbjahr: 1,
            mode: .regular
        )
        XCTAssertEqual(avg!, 3.0, accuracy: 0.01)
    }

    func testRegularHalfGradeGoalReached() {
        let scale = GradingScale.regular
        XCTAssertTrue(scale.isGoalReached(current: 1.4, target: 1.5))
        XCTAssertFalse(scale.isGoalReached(current: 1.6, target: 1.5))
        XCTAssertTrue(scale.isGoalReached(current: 1.54, target: 1))
    }

    func testHomeAbiturSubjectPointsDisplayRounding() {
        XCTAssertEqual(GradeCalculator.formatHomeAbiturSubjectPointsDisplay(13.5), "14")
        XCTAssertEqual(GradeCalculator.formatHomeAbiturSubjectPointsDisplay(11.5), "12")
        XCTAssertEqual(GradeCalculator.formatHomeAbiturSubjectPointsDisplay(12.4), "12")
        XCTAssertEqual(GradeCalculator.formatHomeAbiturSubjectPointsDisplay(12.6), "13")
        XCTAssertEqual(GradeCalculator.formatHomeAbiturSubjectPointsDisplay(14.8), "15")
        XCTAssertEqual(GradeCalculator.formatHomeAbiturSubjectPointsDisplay(-1), "0")
        XCTAssertEqual(GradeCalculator.formatHomeAbiturSubjectPointsDisplay(16.2), "15")
    }

    func testHomeAbiturSubjectDisplayIgnoresGradeMode() {
        XCTAssertEqual(
            GradeCalculator.formatHomeSubjectAverage(13.5, mode: .germanGrades),
            GradeCalculator.formatGermanGrade(13.5)
        )
        XCTAssertEqual(
            GradeCalculator.formatHomeAbiturSubjectPointsDisplay(13.5),
            "14"
        )
    }

    func testHomeAbiturOverallAverageUsesRoundedSubjectPoints() {
        let deutsch = Subject(id: UUID(), name: "Deutsch")
        let mathe = Subject(id: UUID(), name: "Mathematik")
        let subjects = [deutsch, mathe]
        let grades = [
            Grade(subjectId: deutsch.id, points: 12, type: .test, halbjahr: 1),
            Grade(subjectId: mathe.id, points: 11, type: .test, halbjahr: 1)
        ]
        // Simulate averages 12.5 and 11.5 via overrides - use subjectHalbjahrAverage path
        // Easier: mock with grades that produce those averages
        var deutschLK = deutsch
        deutschLK.setCourseType(.lk, for: 1)
        var matheLK = mathe
        matheLK.setCourseType(.lk, for: 1)
        let g1 = Grade(subjectId: deutsch.id, points: 12, type: .klausur, halbjahr: 1)
        let g2 = Grade(subjectId: deutsch.id, points: 13, type: .test, halbjahr: 1)
        let g3 = Grade(subjectId: mathe.id, points: 11, type: .klausur, halbjahr: 1)
        let g4 = Grade(subjectId: mathe.id, points: 12, type: .test, halbjahr: 1)
        let avg = GradeCalculator.homeAbiturOverallAverage(
            subjects: [deutschLK, matheLK],
            grades: [g1, g2, g3, g4],
            halbjahr: 1
        )
        XCTAssertEqual(avg!, 12.5, accuracy: 0.001)

        let englisch = Subject(id: UUID(), name: "Englisch")
        var eLK = englisch
        eLK.setCourseType(.lk, for: 1)
        let triple = GradeCalculator.homeAbiturOverallAverage(
            subjects: [deutschLK, matheLK, eLK],
            grades: [
                Grade(subjectId: deutsch.id, points: 14, type: .klausur, halbjahr: 1),
                Grade(subjectId: mathe.id, points: 12, type: .klausur, halbjahr: 1),
                Grade(subjectId: englisch.id, points: 12, type: .klausur, halbjahr: 1)
            ],
            halbjahr: 1
        )
        XCTAssertEqual(triple!, 38.0 / 3.0, accuracy: 0.001)
    }
}
