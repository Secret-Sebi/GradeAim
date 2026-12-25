import XCTest
@testable import SchulNoten

final class TutorialFeatureTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "gradeaim.tutorial.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testNewUserSeesAHintOnlyAfterSchoolSetup() {
        let store = TutorialStore(defaults: defaults)
        store.prepareEligibility(hasCompletedSchoolSetup: false)
        XCTAssertFalse(store.shouldShowHint(.goal, hasCompletedSchoolSetup: false, isAbiturMode: false))
        XCTAssertTrue(store.shouldShowHint(.goal, hasCompletedSchoolSetup: true, isAbiturMode: false))
    }

    func testExistingUserNeverSeesHintsAutomatically() {
        let store = TutorialStore(defaults: defaults)
        store.prepareEligibility(hasCompletedSchoolSetup: true)
        XCTAssertFalse(store.shouldShowHint(.goal, hasCompletedSchoolSetup: true, isAbiturMode: true))
        XCTAssertFalse(store.shouldShowHint(.calendar, hasCompletedSchoolSetup: true, isAbiturMode: false))

        store.prepareEligibility(hasCompletedSchoolSetup: false)
        XCTAssertFalse(store.shouldShowHint(.addGrade, hasCompletedSchoolSetup: true, isAbiturMode: false))
    }

    func testDismissingOneHintLeavesTheOthers() {
        let store = TutorialStore(defaults: defaults)
        store.prepareEligibility(hasCompletedSchoolSetup: false)
        store.markSeen(.goal)

        XCTAssertFalse(store.shouldShowHint(.goal, hasCompletedSchoolSetup: true, isAbiturMode: false))
        XCTAssertTrue(store.shouldShowHint(.calendar, hasCompletedSchoolSetup: true, isAbiturMode: false))

        let reloaded = TutorialStore(defaults: defaults)
        XCTAssertFalse(reloaded.shouldShowHint(.goal, hasCompletedSchoolSetup: true, isAbiturMode: false))
        XCTAssertTrue(reloaded.shouldShowHint(.calendar, hasCompletedSchoolSetup: true, isAbiturMode: false))
    }

    func testAbiHintOnlyInAbiturMode() {
        let store = TutorialStore(defaults: defaults)
        store.prepareEligibility(hasCompletedSchoolSetup: false)
        XCTAssertFalse(store.shouldShowHint(.abi, hasCompletedSchoolSetup: true, isAbiturMode: false))
        XCTAssertTrue(store.shouldShowHint(.abi, hasCompletedSchoolSetup: true, isAbiturMode: true))
        XCTAssertTrue(store.shouldShowHint(.goal, hasCompletedSchoolSetup: true, isAbiturMode: false))
    }

    func testFinishedTutorialSuppressesHints() {
        let store = TutorialStore(defaults: defaults)
        store.prepareEligibility(hasCompletedSchoolSetup: false)
        store.markFinished()
        XCTAssertFalse(store.shouldShowHint(.goal, hasCompletedSchoolSetup: true, isAbiturMode: true))
        XCTAssertFalse(store.shouldShowHint(.abi, hasCompletedSchoolSetup: true, isAbiturMode: true))
    }

    func testMarkingAHintSeenWritesOnlyItsDefaultsKey() {
        let store = TutorialStore(defaults: defaults)
        store.prepareEligibility(hasCompletedSchoolSetup: false)
        let before = Set(defaults.dictionaryRepresentation().keys)
        store.markSeen(.editGrade)
        let added = Set(defaults.dictionaryRepresentation().keys).subtracting(before)
        XCTAssertEqual(added, [TutorialStore.hintSeenKey(for: .editGrade)])
        XCTAssertTrue(TutorialStore.hintSeenKey(for: .editGrade).hasPrefix("gradeaim.hint."))
    }

    func testDebugPreviewLetsAnExistingUserSeeHintsAgain() {
        let store = TutorialStore(defaults: defaults)
        store.prepareEligibility(hasCompletedSchoolSetup: true)
        store.markSeen(.homeAverage)
        store.markFinished()

        store.resetForDebugPreview()

        XCTAssertTrue(store.shouldShowHint(.homeAverage, hasCompletedSchoolSetup: true, isAbiturMode: false))
        XCTAssertTrue(store.shouldShowHint(.addSubject, hasCompletedSchoolSetup: true, isAbiturMode: false))
        XCTAssertEqual(
            store.currentHint(in: [.homeAverage, .abi, .addSubject], hasCompletedSchoolSetup: true, isAbiturMode: true),
            .homeAverage
        )
    }

    func testHomeShowsOneHintAtATime() {
        let store = TutorialStore(defaults: defaults)
        store.prepareEligibility(hasCompletedSchoolSetup: false)
        let home: [TutorialStep] = [.homeAverage, .abi, .addSubject]

        XCTAssertEqual(store.currentHint(in: home, hasCompletedSchoolSetup: true, isAbiturMode: true), .homeAverage)
        store.markSeen(.homeAverage)
        XCTAssertEqual(store.currentHint(in: home, hasCompletedSchoolSetup: true, isAbiturMode: true), .abi)
        store.markSeen(.abi)
        XCTAssertEqual(store.currentHint(in: home, hasCompletedSchoolSetup: true, isAbiturMode: true), .addSubject)

        XCTAssertEqual(
            store.currentHint(in: home, hasCompletedSchoolSetup: true, isAbiturMode: false),
            .addSubject
        )
    }

    func testCalendarHintDayStaysInsideTheShownMonth() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let month = calendar.date(from: DateComponents(year: 2026, month: 3, day: 1))!
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 25))!
        let day = HintCalendar.hintDay(in: month, today: today, calendar: calendar)
        XCTAssertEqual(calendar.component(.month, from: day), 3)
        XCTAssertEqual(calendar.component(.day, from: day), 15)

        let currentMonthToday = calendar.date(from: DateComponents(year: 2026, month: 3, day: 8))!
        let todayInMonth = HintCalendar.hintDay(in: month, today: currentMonthToday, calendar: calendar)
        XCTAssertEqual(calendar.component(.day, from: todayInMonth), 8)
    }
}
