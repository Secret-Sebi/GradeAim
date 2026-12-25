import Foundation
import SwiftUI
import WidgetKit
#if canImport(UIKit)
import UIKit
#endif

struct WidgetNextEventSnapshot: Codable, Equatable {
    let subjectName: String
    let kindLabel: String
    let dateText: String
    let borderColorHex: String
}

struct WidgetHolidaySnapshot: Codable, Equatable {
    let name: String
    let daysUntil: Int?
    let isToday: Bool
}

struct WidgetGoalSnapshot: Codable, Equatable {
    let targetText: String
    let targetColorHex: String
    let currentText: String?
    let currentColorHex: String?
    let targetCaption: String
    let currentCaption: String
    let hasTarget: Bool
    let emptyMessage: String?
}

struct WidgetTimetableLessonSnapshot: Codable, Equatable {
    let timeLabel: String
    let subjectName: String
    let roomNumber: String?
    let periodLabel: String
    let colorHex: String
    let isCurrent: Bool
}

struct WidgetTimetableSnapshot: Codable, Equatable {
    let headerTitle: String
    let featuredLesson: WidgetTimetableLessonSnapshot?
    let todayLessons: [WidgetTimetableLessonSnapshot]
    let emptyMessage: String?
}

struct WidgetSnapshot: Codable, Equatable {
    let nextEvent: WidgetNextEventSnapshot?
    let nextEventEmptyMessage: String
    let holiday: WidgetHolidaySnapshot?
    let holidayEmptyMessage: String
    let goal: WidgetGoalSnapshot
    let timetable: WidgetTimetableSnapshot
    let updatedAt: Date
}

enum WidgetSnapshotColors {
    static func hex(for value: Double, scale: GradingScale) -> String {
        let color = AppTheme.scoreColor(for: value, scale: scale)
        return rgbaHex(from: color)
    }

    static func rgbaHex(from color: Color) -> String {
        #if canImport(UIKit)
        let components = UIColor(color).rgbaComponents
        return String(
            format: "#%02X%02X%02X",
            Int((components.red * 255).rounded()),
            Int((components.green * 255).rounded()),
            Int((components.blue * 255).rounded())
        )
        #else
        return "#FFFFFF"
        #endif
    }
}

enum WidgetDataStore {
    static let appGroupID = "group.com.schulnoten.shared"
    static let snapshotKey = "widgetSnapshot"
    private static var pendingReloadTask: Task<Void, Never>?

    @MainActor
    static func update(from appState: AppState) {
        guard !appState.isViewingArchivedYear else { return }

        let defaults = UserDefaults(suiteName: appGroupID) ?? .standard

        let nextEvent: WidgetNextEventSnapshot?
        if let event = appState.nextEvent {
            let subject = appState.data.subjects.first { $0.id == event.subjectId }
            let borderHex = event.displayColorHex
            nextEvent = WidgetNextEventSnapshot(
                subjectName: subject?.name ?? event.title,
                kindLabel: event.kind.localizedName(language: appState.language, mode: appState.profile.mode),
                dateText: event.date.formatted(.dateTime.day().month()),
                borderColorHex: borderHex
            )
        } else {
            nextEvent = nil
        }

        let holiday: WidgetHolidaySnapshot?
        if let h = appState.nextHoliday {
            let daysUntil = HolidayService.daysUntilNextHoliday(
                from: Date(),
                bundesland: appState.profile.bundesland,
                schoolYear: appState.profile.schoolYearLabel
            )
            holiday = WidgetHolidaySnapshot(
                name: h.name,
                daysUntil: daysUntil,
                isToday: daysUntil == 0
            )
        } else {
            holiday = nil
        }

        let target = appState.currentGoalTarget
        let goal = WidgetGoalSnapshot(
            targetText: appState.formatHomeTargetDisplay(target),
            targetColorHex: WidgetSnapshotColors.hex(for: target, scale: appState.gradingScale),
            currentText: appState.overallAverage.map { appState.formatHomeYearAverageDisplay($0) },
            currentColorHex: appState.overallAverage.map { WidgetSnapshotColors.hex(for: $0, scale: appState.gradingScale) },
            targetCaption: appState.loc("widget.goal.target"),
            currentCaption: appState.loc("widget.goal.current"),
            hasTarget: true,
            emptyMessage: appState.loc("widget.goal.empty")
        )

        let timetable = WidgetTimetableBuilder.build(from: appState)

        let snapshot = WidgetSnapshot(
            nextEvent: nextEvent,
            nextEventEmptyMessage: appState.loc("widget.event.empty"),
            holiday: holiday,
            holidayEmptyMessage: appState.loc("home.noMoreHolidays"),
            goal: goal,
            timetable: timetable,
            updatedAt: Date()
        )

        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
        scheduleTimelineReload()
    }

    @MainActor
    private static func scheduleTimelineReload() {
        pendingReloadTask?.cancel()
        pendingReloadTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    static func load() -> WidgetSnapshot? {
        let defaults = UserDefaults(suiteName: appGroupID) ?? .standard
        guard let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}
