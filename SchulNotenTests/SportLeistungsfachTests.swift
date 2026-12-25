import XCTest
@testable import SchulNoten

final class SportLeistungsfachTests: XCTestCase {
    private let subjectId = UUID()

    private func sportLK() -> Subject {
        var subject = Subject(id: subjectId, name: "Sport")
        subject.setCourseType(.lk, for: 1)
        return subject
    }

    private func bayernProfile() -> UserProfile {
        UserProfile.default
    }

    private func grade(_ points: Int, area: SportLeistungArea, halbjahr: Int = 1) -> Grade {
        let type: GradeType
        switch area {
        case .theoryExam, .klausur: type = .klausur
        case .practical: type = .sonstige
        case .muendlich: type = .muendlich
        case .referat: type = .referat
        case .sportSmall, .theorySmall, .sonstigeMitarbeit, .abiturExam: type = .test
        }
        return Grade(
            subjectId: subjectId,
            points: points,
            type: type,
            halbjahr: halbjahr,
            sportArea: area
        )
    }

    private func exampleGrades(halbjahr: Int = 1) -> [Grade] {
        [
            grade(12, area: .practical, halbjahr: halbjahr),
            grade(11, area: .practical, halbjahr: halbjahr),
            grade(13, area: .practical, halbjahr: halbjahr),
            grade(9, area: .sportSmall, halbjahr: halbjahr),
            grade(10, area: .sportSmall, halbjahr: halbjahr),
            grade(10, area: .theoryExam, halbjahr: halbjahr),
            grade(11, area: .theorySmall, halbjahr: halbjahr),
            grade(13, area: .theorySmall, halbjahr: halbjahr)
        ]
    }

    func testFachSportRoundsTheWeightedAverage() {
        let result = SportLeistungsfachCalculator.evaluate(
            subjectId: subjectId,
            grades: exampleGrades(),
            halbjahr: 1
        )
        XCTAssertEqual(result.practicalAverage ?? 0, 12, accuracy: 0.001)
        XCTAssertEqual(result.sportSmallAverage ?? 0, 9.5, accuracy: 0.001)
        XCTAssertEqual(result.fachSportPoints, 11)
    }

    func testSporttheorieAveragesExamAndSmallAssessments() {
        let result = SportLeistungsfachCalculator.evaluate(
            subjectId: subjectId,
            grades: exampleGrades(),
            halbjahr: 1
        )
        XCTAssertEqual(result.theoryExamPoints, 10)
        XCTAssertEqual(result.theorySmallAverage ?? 0, 12, accuracy: 0.001)
        XCTAssertEqual(result.theoryPoints, 11)
    }

    func testSemesterAveragesTheRoundedAreas() {
        let result = SportLeistungsfachCalculator.evaluate(
            subjectId: subjectId,
            grades: exampleGrades(),
            halbjahr: 1
        )
        XCTAssertEqual(result.semesterPoints, 11)
        XCTAssertEqual(BavarianPointRounding.tendencyLabel(for: 11), "2")
        XCTAssertTrue(result.isComplete)
    }

    func testPerfectAndZeroSemesterResults() {
        let perfect = [
            grade(15, area: .practical),
            grade(15, area: .sportSmall),
            grade(15, area: .theoryExam),
            grade(15, area: .theorySmall)
        ]
        XCTAssertEqual(
            SportLeistungsfachCalculator.evaluate(subjectId: subjectId, grades: perfect, halbjahr: 1).semesterPoints,
            15
        )

        let zeros = [
            grade(0, area: .practical),
            grade(0, area: .sportSmall),
            grade(0, area: .theoryExam),
            grade(0, area: .theorySmall)
        ]
        XCTAssertEqual(
            SportLeistungsfachCalculator.evaluate(subjectId: subjectId, grades: zeros, halbjahr: 1).semesterPoints,
            0
        )
    }

    func testIncompleteResultDoesNotInventASemesterGrade() {
        let missingTheory = exampleGrades().filter { $0.sportArea != .theorySmall }
        let result = SportLeistungsfachCalculator.evaluate(
            subjectId: subjectId,
            grades: missingTheory,
            halbjahr: 1
        )
        XCTAssertEqual(result.fachSportPoints, 11)
        XCTAssertNil(result.theoryPoints)
        XCTAssertNil(result.semesterPoints)
        XCTAssertFalse(result.isComplete)
    }

    func testChangingOrDeletingAMarkRecalculates() {
        var grades = exampleGrades()
        let before = SportLeistungsfachCalculator.evaluate(subjectId: subjectId, grades: grades, halbjahr: 1)
        XCTAssertEqual(before.semesterPoints, 11)

        grades.removeAll { $0.sportArea == .practical && $0.points == 13 }
        let afterDelete = SportLeistungsfachCalculator.evaluate(subjectId: subjectId, grades: grades, halbjahr: 1)
        XCTAssertEqual(afterDelete.practicalAverage ?? 0, 11.5, accuracy: 0.001)
        XCTAssertEqual(afterDelete.fachSportRaw ?? 0, (2 * 11.5 + 9.5) / 3, accuracy: 0.001)
        XCTAssertEqual(afterDelete.fachSportPoints, 11)

        grades.removeAll { $0.sportArea == .practical }
        let withoutPractical = SportLeistungsfachCalculator.evaluate(subjectId: subjectId, grades: grades, halbjahr: 1)
        XCTAssertNil(withoutPractical.fachSportPoints)
        XCTAssertNil(withoutPractical.semesterPoints)

        if let index = grades.firstIndex(where: { $0.sportArea == .theoryExam }) {
            grades[index].points = 15
        }
        let afterEdit = SportLeistungsfachCalculator.evaluate(subjectId: subjectId, grades: grades, halbjahr: 1)
        XCTAssertEqual(afterEdit.theoryExamPoints, 15)
        XCTAssertNotEqual(afterEdit.theoryPoints, before.theoryPoints)
    }

    func testHalfYearsStaySeparate() {
        let mixed = exampleGrades(halbjahr: 1) + exampleGrades(halbjahr: 2).map { grade in
            var copy = grade
            copy.points = 0
            return copy
        }
        let first = SportLeistungsfachCalculator.evaluate(subjectId: subjectId, grades: mixed, halbjahr: 1)
        let second = SportLeistungsfachCalculator.evaluate(subjectId: subjectId, grades: mixed, halbjahr: 2)
        XCTAssertEqual(first.semesterPoints, 11)
        XCTAssertEqual(second.semesterPoints, 0)
    }

    func testRoundingNeverLiftsAValueBelowOneAndRoundsHalvesUp() {
        XCTAssertEqual(BavarianPointRounding.roundEndpunktzahl(0), 0)
        XCTAssertEqual(BavarianPointRounding.roundEndpunktzahl(0.5), 0)
        XCTAssertEqual(BavarianPointRounding.roundEndpunktzahl(0.99), 0)
        XCTAssertEqual(BavarianPointRounding.roundEndpunktzahl(1), 1)
        XCTAssertEqual(BavarianPointRounding.roundEndpunktzahl(1.49), 1)
        XCTAssertEqual(BavarianPointRounding.roundEndpunktzahl(1.5), 2)
        XCTAssertEqual(BavarianPointRounding.roundEndpunktzahl(11.166666), 11)
        XCTAssertEqual(BavarianPointRounding.roundEndpunktzahl(11.5), 12)
        XCTAssertEqual(BavarianPointRounding.roundEndpunktzahl(15.4), 15)

        let low = [
            grade(1, area: .practical),
            grade(0, area: .sportSmall),
            grade(0, area: .theoryExam),
            grade(0, area: .theorySmall)
        ]
        let result = SportLeistungsfachCalculator.evaluate(subjectId: subjectId, grades: low, halbjahr: 1)
        XCTAssertEqual(result.fachSportRaw ?? -1, 2.0 / 3.0, accuracy: 0.001)
        XCTAssertEqual(result.fachSportPoints, 0)
        XCTAssertEqual(result.semesterPoints, 0)
    }

    func testSportMarksSurviveEncodingAndDoNotChangeOtherSubjects() throws {
        var data = AppData.empty
        data.profile = bayernProfile()
        data.subjects = [sportLK(), Subject(name: "Mathematik")]
        data.grades = exampleGrades() + [
            Grade(subjectId: data.subjects[1].id, points: 14, type: .klausur, halbjahr: 1),
            Grade(subjectId: data.subjects[1].id, points: 10, type: .test, halbjahr: 1)
        ]

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let payload = try encoder.encode(data)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let restored = try decoder.decode(AppData.self, from: payload)

        let sport = SportLeistungsfachCalculator.evaluate(
            subjectId: subjectId,
            grades: restored.grades,
            halbjahr: 1
        )
        XCTAssertEqual(sport.semesterPoints, 11)
        XCTAssertEqual(restored.grades.filter { $0.sportArea == .practical }.count, 3)

        let math = restored.subjects[1]
        let mathAverage = GradeCalculator.subjectHalbjahrAverage(
            subject: math,
            grades: restored.grades,
            halbjahr: 1,
            profile: restored.profile
        )
        XCTAssertEqual(mathAverage ?? 0, 12, accuracy: 0.001)
    }

    func testPolicyRequiresGymnasiumSportLKAndDoesNotCopyBayern() {
        let profile = bayernProfile()
        XCTAssertTrue(SportLeistungsfachPolicy.applies(subject: sportLK(), profile: profile, halbjahr: 1))
        XCTAssertTrue(SportRuleCatalog.rule(for: profile).emitsOfficialHalfYearGrade)
        var g8 = profile
        g8.schoolModel = .g8
        XCTAssertFalse(SportRuleCatalog.rule(for: g8).emitsOfficialHalfYearGrade)

        var grundkurs = sportLK()
        grundkurs.setCourseType(.gk, for: 1)
        XCTAssertFalse(SportLeistungsfachPolicy.applies(subject: grundkurs, profile: profile, halbjahr: 1))
        XCTAssertEqual(grundkurs.gradingRule, .smallOnly)

        var nrw = profile
        nrw.bundesland = .nordrheinWestfalen
        XCTAssertTrue(SportLeistungsfachPolicy.applies(subject: sportLK(), profile: nrw, halbjahr: 1))
        XCTAssertFalse(SportRuleCatalog.rule(for: nrw).emitsOfficialHalfYearGrade)
        XCTAssertNil(SportLeistungsfachCalculator.semesterPoints(
            subjectId: subjectId,
            grades: exampleGrades(),
            halbjahr: 1,
            profile: nrw
        ))

        var realschule = profile
        realschule.schoolType = .realschule
        realschule.mode = .regular
        XCTAssertFalse(SportLeistungsfachPolicy.applies(subject: sportLK(), profile: realschule, halbjahr: 1))

        var math = Subject(name: "Mathematik")
        math.setCourseType(.lk, for: 1)
        XCTAssertFalse(SportLeistungsfachPolicy.applies(subject: math, profile: profile, halbjahr: 1))
    }

    func testEveryStateEitherUsesItsOwnRuleOrCalculatesNothing() {
        let bayernPoints = SportLeistungsfachCalculator.semesterPoints(
            subjectId: subjectId,
            grades: exampleGrades(),
            halbjahr: 1,
            profile: bayernProfile()
        )
        XCTAssertEqual(bayernPoints, 11)

        for state in Bundesland.allCases where state != .bayern {
            var profile = bayernProfile()
            profile.bundesland = state
            let rule = SportRuleCatalog.rule(for: profile)
            XCTAssertNotEqual(rule.id, SportRuleCatalog.bayern.id)
            XCTAssertNil(SportLeistungsfachCalculator.semesterPoints(
                subjectId: subjectId,
                grades: exampleGrades(),
                halbjahr: 1,
                profile: profile
            ))
            if rule.kind == .notConfirmed {
                XCTAssertFalse(rule.emitsOfficialHalfYearGrade)
            }
        }
        XCTAssertEqual(Bundesland.allCases.count, 16)
    }

    func testNRWShowsAreaAveragesButNoArithmeticFinalGrade() {
        var profile = bayernProfile()
        profile.bundesland = .nordrheinWestfalen
        let grades = [
            grade(10, area: .klausur),
            grade(14, area: .klausur),
            grade(8, area: .sonstigeMitarbeit)
        ]
        let result = SportLeistungsfachCalculator.evaluate(
            subjectId: subjectId,
            grades: grades,
            halbjahr: 1,
            profile: profile
        )
        XCTAssertEqual(result.componentAverages["sport.klausuren"] ?? 0, 12, accuracy: 0.001)
        XCTAssertEqual(result.componentAverages["sport.sonstige"] ?? 0, 8, accuracy: 0.001)
        XCTAssertNil(result.semesterPoints)

        let missingExam = SportLeistungsfachCalculator.evaluate(
            subjectId: subjectId,
            grades: [grade(8, area: .practical)],
            halbjahr: 1,
            profile: profile
        )
        XCTAssertNil(missingExam.componentAverages["sport.klausuren"])
        XCTAssertNil(missingExam.semesterPoints)
    }

    func testStoredBayernRuleSurvivesAProfileChange() {
        var grades = exampleGrades()
        for index in grades.indices {
            grades[index].sportRuleId = SportRuleCatalog.bayern.id
        }
        var nrw = bayernProfile()
        nrw.bundesland = .nordrheinWestfalen
        let result = SportLeistungsfachCalculator.evaluate(
            subjectId: subjectId,
            grades: grades,
            halbjahr: 1,
            profile: nrw
        )
        XCTAssertEqual(result.rule?.id, SportRuleCatalog.bayern.id)
        XCTAssertEqual(result.semesterPoints, 11)
    }

    func testAbiturExamDoesNotChangeTheHalfYearGrade() {
        let withExam = exampleGrades() + [grade(0, area: .abiturExam)]
        let result = SportLeistungsfachCalculator.evaluate(subjectId: subjectId, grades: withExam, halbjahr: 1)
        XCTAssertEqual(result.semesterPoints, 11)
    }

    func testOrdinarySportKeepsTheSmallGradeAverage() {
        let sport = Subject(id: subjectId, name: "Sport")
        let grades = [
            Grade(subjectId: subjectId, points: 12, type: .test, halbjahr: 1),
            Grade(subjectId: subjectId, points: 10, type: .muendlich, halbjahr: 1),
            grade(0, area: .practical)
        ]
        let average = GradeCalculator.subjectHalbjahrAverage(
            subject: sport,
            grades: grades,
            halbjahr: 1,
            profile: bayernProfile()
        )
        XCTAssertEqual(average ?? 0, 11, accuracy: 0.001)
    }
}
