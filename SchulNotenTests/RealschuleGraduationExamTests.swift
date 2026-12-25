import XCTest
@testable import SchulNoten

final class RealschuleGraduationExamTests: XCTestCase {

    private func profile(bundesland: Bundesland, grade: Int = 10) -> UserProfile {
        var profile = UserProfile.default
        profile.schoolType = .realschule
        profile.bundesland = bundesland
        profile.mode = .regular
        profile.gradeLevel = .regular(grade)
        return profile
    }

    private func config(for profile: UserProfile) -> RealschuleGraduationExamConfiguration {
        RealschuleGraduationExamProvider.resolve(profile: profile)
    }

    func testBayernHasFourExamComponents() {
        let cfg = config(for: profile(bundesland: .bayern))
        XCTAssertEqual(cfg.components.filter(\.required).count, 4)
        XCTAssertEqual(cfg.components.filter(\.contributesToExamAverage).count, 4)
        XCTAssertTrue(cfg.components.contains { $0.subjectSelection == .profileElective })
    }

    func testHessenHasPresentationComponent() {
        let cfg = config(for: profile(bundesland: .hessen))
        XCTAssertEqual(cfg.components.filter { $0.type == .written }.count, 3)
        XCTAssertTrue(cfg.components.contains { $0.type == .presentation })
    }

    func testHamburgDoesNotForceFourWrittenOnlyCards() {
        let cfg = config(for: profile(bundesland: .hamburg))
        XCTAssertEqual(cfg.components.map(\.id), ["hh-de", "hh-ma", "hh-en", "hh-oral"])
        XCTAssertEqual(cfg.components.filter { $0.type == .written }.count, 2)
        XCTAssertFalse(cfg.components.contains { $0.type == .presentation })
    }

    func testSchleswigHolsteinEnglishHasTwoParts() {
        let cfg = config(for: profile(bundesland: .schleswigHolstein))
        let english = cfg.components.first { $0.fixedSubjectName == "Englisch" }
        XCTAssertEqual(english?.parts.count, 2)
    }

    func testBadenWuerttembergHasCommunicationAndOptionalOral() {
        let cfg = config(for: profile(bundesland: .badenWuerttemberg))
        XCTAssertTrue(cfg.components.contains { $0.type == .communication })
        XCTAssertTrue(cfg.components.contains { $0.required == false && $0.type == .oral })
    }

    func testGradeNineDoesNotShowExamsNavigation() {
        let cfg = config(for: profile(bundesland: .bayern, grade: 9))
        XCTAssertFalse(cfg.showsExamsNavigation)
        XCTAssertTrue(cfg.components.isEmpty)
    }

    func testAllBundeslaenderProvideConfiguration() {
        for land in Bundesland.allCases {
            let cfg = config(for: profile(bundesland: land))
            if land == .bayern {
                XCTAssertFalse(cfg.components.isEmpty)
            } else {
                XCTAssertFalse(cfg.configVersion.isEmpty)
            }
        }
    }

    func testBayernFixedExamSubjectsAreNotDeletable() {
        let cfg = config(for: profile(bundesland: .bayern))
        let fixed = cfg.components.filter { $0.subjectSelection == .fixed && $0.required }
        XCTAssertEqual(fixed.count, 3)
        XCTAssertTrue(fixed.allSatisfy { !$0.isDeletable })
        XCTAssertTrue(cfg.components.contains { $0.subjectSelection == .profileElective && $0.isDeletable })
    }

    func testExamAverageBayern() {
        let cfg = config(for: profile(bundesland: .bayern))
        let slots = cfg.components.map { component in
            RealschuleFinalExamSlot(id: component.id, grade: 2.0)
        }
        let avg = RealschuleGraduationExamCalculator.examAverage(slots: slots, config: cfg)
        XCTAssertNotNil(avg)
        XCTAssertEqual(avg!, 2.0, accuracy: 0.001)
    }

    func testMultipartGradeResolutionSchleswigHolsteinEnglish() {
        let cfg = config(for: profile(bundesland: .schleswigHolstein))
        guard let english = cfg.components.first(where: { $0.fixedSubjectName == "Englisch" }) else {
            return XCTFail("Missing Englisch component")
        }
        let slot = RealschuleFinalExamSlot(id: english.id, partGrades: ["written": 2.0, "oral": 4.0])
        let resolved = RealschuleGraduationExamCalculator.resolvedGrade(for: slot, component: english)
        XCTAssertNotNil(resolved)
        XCTAssertEqual(resolved!, 3.0, accuracy: 0.001)
    }
}
