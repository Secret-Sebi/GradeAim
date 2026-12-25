import XCTest
@testable import SchulNoten

final class CalendarEventKindTests: XCTestCase {

    private func profile(schoolType: SchoolType, mode: AppMode) -> UserProfile {
        var profile = UserProfile.default
        profile.schoolType = schoolType
        profile.mode = mode
        profile.gradeLevel = mode == .abitur ? .abitur : .regular(10)
        profile.jahrgangsstufe = mode == .abitur ? "Q1" : "10"
        return profile
    }

    func testAbiturEventKindOnlyForGymnasiumAbiturMode() {
        let gymAbitur = profile(schoolType: .gymnasium, mode: .abitur)
        let realschuleRegular = profile(schoolType: .realschule, mode: .regular)
        let gymRegular = profile(schoolType: .gymnasium, mode: .regular)

        XCTAssertTrue(CalendarEventKind.selectableCases(for: gymAbitur).contains(.abitur))
        XCTAssertEqual(
            CalendarEventKind.selectableCases(for: gymAbitur).last,
            .abitur
        )
        XCTAssertFalse(CalendarEventKind.selectableCases(for: realschuleRegular).contains(.abitur))
        XCTAssertFalse(CalendarEventKind.selectableCases(for: gymRegular).contains(.abitur))
    }

    func testRealschuleRegularIncludesGraduationExamEventKind() {
        let profile = profile(schoolType: .realschule, mode: .regular)
        XCTAssertEqual(
            CalendarEventKind.selectableCases(for: profile),
            [.klausur, .test, .referat, .sonstiges, .realschuleGraduationExam]
        )
        XCTAssertTrue(CalendarEventKind.realschuleGraduationExam.usesGraduationEventHighlight)
    }

    func testGymnasiumAbiturEventKindOrderUsesReferatNotPruefung() {
        let gymAbitur = profile(schoolType: .gymnasium, mode: .abitur)
        XCTAssertEqual(
            CalendarEventKind.selectableCases(for: gymAbitur),
            [.klausur, .test, .referat, .sonstiges, .abitur]
        )
        XCTAssertFalse(CalendarEventKind.selectableCases(for: gymAbitur).contains(.pruefung))
    }

    func testReferatAndGraduationEventColorsDiffer() {
        XCTAssertEqual(CalendarEventKind.referat.defaultColor, EventColor.yellow.hex)
        XCTAssertEqual(CalendarEventKind.abitur.defaultColor, CalendarEventKindPalette.graduation)
        XCTAssertEqual(
            CalendarEventKind.realschuleGraduationExam.defaultColor,
            CalendarEventKind.abitur.defaultColor
        )
        XCTAssertNotEqual(CalendarEventKind.referat.defaultColor, CalendarEventKind.abitur.defaultColor)
    }

    func testLegacyPruefungKindStillDecodes() throws {
        let json = "\"Prüfung\""
        let data = json.data(using: .utf8)!
        let kind = try JSONDecoder().decode(CalendarEventKind.self, from: data)
        XCTAssertEqual(kind, .pruefung)
        XCTAssertEqual(kind.defaultColor, EventColor.green.hex)
    }
}
