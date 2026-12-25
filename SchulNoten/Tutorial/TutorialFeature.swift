import Foundation

/// Central switch for the one-time speech bubbles.
/// Set `isOnboardingEnabled` to false to hide every hint.
enum TutorialFeature {
    static let isOnboardingEnabled = true
}

enum TutorialStep: String, CaseIterable, Identifiable {
    case homeAverage
    case abi
    case homeGrade
    case addSubject
    case addGrade
    case editGrade
    case goal
    case calendar

    var id: String { rawValue }

    var titleKey: String { "tutorial.step.\(rawValue).title" }
    var bodyKey: String { "tutorial.step.\(rawValue).body" }
}

/// Local-only progress. This never reads or writes AppData, grades, or the cloud snapshot.
struct TutorialStore {
    static let finishedKey = "gradeaim.tutorial.finished"
    static let eligibleKey = "gradeaim.tutorial.eligibleForNewUser"
    static let previewKey = "gradeaim.hint.previewGeneration"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    static func hintSeenKey(for step: TutorialStep) -> String {
        "gradeaim.hint.\(step.rawValue).seen"
    }

    var hasFinished: Bool {
        defaults.bool(forKey: Self.finishedKey)
    }

    var isEligibleNewUser: Bool {
        defaults.bool(forKey: Self.eligibleKey)
    }

    /// Call once at launch, before school setup finishes.
    /// Someone who already finished setup is an existing user and never sees the hints automatically.
    func prepareEligibility(hasCompletedSchoolSetup: Bool) {
        guard defaults.object(forKey: Self.eligibleKey) == nil else { return }
        defaults.set(!hasCompletedSchoolSetup, forKey: Self.eligibleKey)
    }

    func shouldShowHint(
        _ step: TutorialStep,
        hasCompletedSchoolSetup: Bool,
        isAbiturMode: Bool
    ) -> Bool {
        guard TutorialFeature.isOnboardingEnabled else { return false }
        guard isEligibleNewUser, hasCompletedSchoolSetup, !hasFinished else { return false }
        guard !defaults.bool(forKey: Self.hintSeenKey(for: step)) else { return false }
        if step == .abi { return isAbiturMode }
        return true
    }

    func currentHint(
        in steps: [TutorialStep],
        hasCompletedSchoolSetup: Bool,
        isAbiturMode: Bool
    ) -> TutorialStep? {
        steps.first {
            shouldShowHint($0, hasCompletedSchoolSetup: hasCompletedSchoolSetup, isAbiturMode: isAbiturMode)
        }
    }

    func markSeen(_ step: TutorialStep) {
        defaults.set(true, forKey: Self.hintSeenKey(for: step))
    }

    /// Temporary preview for testing the first-run hints on this device.
    func resetForDebugPreview() {
        defaults.set(true, forKey: Self.eligibleKey)
        defaults.removeObject(forKey: Self.finishedKey)
        for step in TutorialStep.allCases {
            defaults.removeObject(forKey: Self.hintSeenKey(for: step))
        }
        defaults.set(defaults.integer(forKey: Self.previewKey) + 1, forKey: Self.previewKey)
    }

    func markFinished() {
        defaults.set(true, forKey: Self.finishedKey)
    }
}

enum HintCalendar {
    /// A stable day in the visible month. Today if it is on screen, otherwise the 15th.
    static func hintDay(in month: Date, today: Date = Date(), calendar: Calendar = .current) -> Date {
        if calendar.isDate(today, equalTo: month, toGranularity: .month) {
            return calendar.startOfDay(for: today)
        }
        var parts = calendar.dateComponents([.year, .month], from: month)
        parts.day = 15
        return calendar.date(from: parts) ?? month
    }
}
