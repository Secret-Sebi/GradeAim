import WidgetKit
import SwiftUI

// MARK: - Shared snapshot types (mirrors WidgetDataStore in main app)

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

enum WidgetSharedStore {
    static let appGroupID = "group.com.schulnoten.shared"
    static let snapshotKey = "widgetSnapshot"

    static func load() -> WidgetSnapshot? {
        let defaults = UserDefaults(suiteName: appGroupID) ?? .standard
        guard let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}

// MARK: - Design

private enum WidgetDesign {
    static let accent = Color(red: 0.37, green: 0.36, blue: 0.90)
    static let primaryText = Color.white
    static let secondaryText = Color(red: 0.60, green: 0.60, blue: 0.62)
    static let cardBackground = Color(red: 0.11, green: 0.11, blue: 0.12)
    static let tileBackground = Color.white.opacity(0.05)

    static func header(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(secondaryText)
            .textCase(.uppercase)
    }

    static func color(from hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard cleaned.hasPrefix("#"), cleaned.count >= 7 else { return accent }
        let start = cleaned.index(cleaned.startIndex, offsetBy: 1)
        let r = Int(cleaned[start..<cleaned.index(start, offsetBy: 2)], radix: 16) ?? 0
        let g = Int(cleaned[cleaned.index(start, offsetBy: 2)..<cleaned.index(start, offsetBy: 4)], radix: 16) ?? 0
        let b = Int(cleaned[cleaned.index(start, offsetBy: 4)..<cleaned.index(start, offsetBy: 6)], radix: 16) ?? 0
        return Color(red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255)
    }
}

private extension View {
    func gradeAimWidgetBackground() -> some View {
        containerBackground(for: .widget) {
            WidgetDesign.cardBackground
        }
    }
}

private func widgetReloadDate(after minutes: Int = 30) -> Date {
    Calendar.current.date(byAdding: .minute, value: minutes, to: Date()) ?? Date()
}

// MARK: - 1. Nächster Termin

struct NextEventWidgetEntry: TimelineEntry {
    let date: Date
    let event: WidgetNextEventSnapshot?
    let emptyMessage: String
}

struct NextEventWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> NextEventWidgetEntry {
        NextEventWidgetEntry(
            date: Date(),
            event: WidgetNextEventSnapshot(
                subjectName: "Mathematik",
                kindLabel: "Schulaufgabe",
                dateText: "18.09.",
                borderColorHex: "#FF453A"
            ),
            emptyMessage: "Keine kommenden Termine"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (NextEventWidgetEntry) -> Void) {
        let snapshot = WidgetSharedStore.load()
        completion(NextEventWidgetEntry(
            date: Date(),
            event: snapshot?.nextEvent,
            emptyMessage: snapshot?.nextEventEmptyMessage ?? "Keine kommenden Termine"
        ))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NextEventWidgetEntry>) -> Void) {
        let snapshot = WidgetSharedStore.load()
        let entry = NextEventWidgetEntry(
            date: Date(),
            event: snapshot?.nextEvent,
            emptyMessage: snapshot?.nextEventEmptyMessage ?? "Keine kommenden Termine"
        )
        completion(Timeline(entries: [entry], policy: .after(widgetReloadDate(after: 60))))
    }
}

struct NextEventWidgetView: View {
    let entry: NextEventWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            WidgetDesign.header("Nächster Termin")

            if let event = entry.event {
                VStack(spacing: 8) {
                    Text(event.kindLabel)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WidgetDesign.primaryText)
                        .multilineTextAlignment(.center)
                    Text(event.subjectName)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(WidgetDesign.primaryText)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    Text(event.dateText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(WidgetDesign.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.vertical, 10)
                .padding(.horizontal, 8)
                .background(WidgetDesign.tileBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(WidgetDesign.color(from: event.borderColorHex), lineWidth: 3)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                Text(entry.emptyMessage)
                    .font(.caption)
                    .foregroundStyle(WidgetDesign.secondaryText)
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
    }
}

struct NextEventWidget: Widget {
    let kind: String = "NextEventWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NextEventWidgetProvider()) { entry in
            NextEventWidgetView(entry: entry)
                .gradeAimWidgetBackground()
        }
        .configurationDisplayName("Nächster Termin")
        .description("Dein nächster GradeAim-Termin.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 2. Nächste Ferien

struct HolidayWidgetEntry: TimelineEntry {
    let date: Date
    let holiday: WidgetHolidaySnapshot?
    let emptyMessage: String
}

struct HolidayWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> HolidayWidgetEntry {
        HolidayWidgetEntry(
            date: Date(),
            holiday: WidgetHolidaySnapshot(name: "Herbstferien", daysUntil: 51, isToday: false),
            emptyMessage: "Keine Ferien gefunden"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (HolidayWidgetEntry) -> Void) {
        let snapshot = WidgetSharedStore.load()
        completion(HolidayWidgetEntry(
            date: Date(),
            holiday: snapshot?.holiday,
            emptyMessage: snapshot?.holidayEmptyMessage ?? "Keine Ferien gefunden"
        ))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HolidayWidgetEntry>) -> Void) {
        let snapshot = WidgetSharedStore.load()
        let entry = HolidayWidgetEntry(
            date: Date(),
            holiday: snapshot?.holiday,
            emptyMessage: snapshot?.holidayEmptyMessage ?? "Keine Ferien gefunden"
        )
        completion(Timeline(entries: [entry], policy: .after(widgetReloadDate(after: 360))))
    }
}

struct HolidayWidgetView: View {
    let entry: HolidayWidgetEntry

    var body: some View {
        VStack(spacing: 6) {
            WidgetDesign.header("Nächste Ferien")

            if let holiday = entry.holiday {
                Text(holiday.name.uppercased())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(WidgetDesign.secondaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)

                Spacer(minLength: 0)

                if holiday.isToday {
                    Text("Heute")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .foregroundStyle(WidgetDesign.primaryText)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                } else if let days = holiday.daysUntil {
                    Text("\(days)")
                        .font(.system(size: 56, weight: .heavy, design: .rounded))
                        .foregroundStyle(WidgetDesign.primaryText)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text(days == 1 ? "Tag" : "Tage")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(WidgetDesign.secondaryText)
                        .textCase(.uppercase)
                }

                Spacer(minLength: 0)
            } else {
                Text(entry.emptyMessage)
                    .font(.caption)
                    .foregroundStyle(WidgetDesign.secondaryText)
                    .multilineTextAlignment(.center)
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

struct HolidayWidget: Widget {
    let kind: String = "HolidayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HolidayWidgetProvider()) { entry in
            HolidayWidgetView(entry: entry)
                .gradeAimWidgetBackground()
        }
        .configurationDisplayName("Nächste Ferien")
        .description("Countdown zu den nächsten Schulferien.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 3. Zielschnitt

struct GoalWidgetEntry: TimelineEntry {
    let date: Date
    let goal: WidgetGoalSnapshot
}

struct GoalWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> GoalWidgetEntry {
        GoalWidgetEntry(
            date: Date(),
            goal: WidgetGoalSnapshot(
                targetText: "2,0",
                targetColorHex: "#34C759",
                currentText: "2,3",
                currentColorHex: "#A8E063",
                targetCaption: "Ziel",
                currentCaption: "Aktuell",
                hasTarget: true,
                emptyMessage: nil
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (GoalWidgetEntry) -> Void) {
        let snapshot = WidgetSharedStore.load()
        completion(GoalWidgetEntry(
            date: Date(),
            goal: snapshot?.goal ?? WidgetGoalSnapshot(
                targetText: "–",
                targetColorHex: "#98989D",
                currentText: nil,
                currentColorHex: nil,
                targetCaption: "Ziel",
                currentCaption: "Aktuell",
                hasTarget: false,
                emptyMessage: "Kein Ziel gesetzt"
            )
        ))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GoalWidgetEntry>) -> Void) {
        let snapshot = WidgetSharedStore.load()
        let entry = GoalWidgetEntry(
            date: Date(),
            goal: snapshot?.goal ?? WidgetGoalSnapshot(
                targetText: "–",
                targetColorHex: "#98989D",
                currentText: nil,
                currentColorHex: nil,
                targetCaption: "Ziel",
                currentCaption: "Aktuell",
                hasTarget: false,
                emptyMessage: "Kein Ziel gesetzt"
            )
        )
        completion(Timeline(entries: [entry], policy: .after(widgetReloadDate(after: 60))))
    }
}

struct GoalWidgetView: View {
    let entry: GoalWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            WidgetDesign.header("Zielschnitt")

            if entry.goal.hasTarget {
                HStack(alignment: .top, spacing: 16) {
                    scoreColumn(
                        value: entry.goal.targetText,
                        caption: entry.goal.targetCaption,
                        colorHex: entry.goal.targetColorHex
                    )
                    if let current = entry.goal.currentText,
                       let currentHex = entry.goal.currentColorHex {
                        scoreColumn(
                            value: current,
                            caption: entry.goal.currentCaption,
                            colorHex: currentHex
                        )
                    }
                }
            } else {
                Text(entry.goal.emptyMessage ?? "Kein Ziel gesetzt")
                    .font(.caption)
                    .foregroundStyle(WidgetDesign.secondaryText)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
    }

    private func scoreColumn(value: String, caption: String, colorHex: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(WidgetDesign.color(from: colorHex))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(caption)
                .font(.caption.weight(.semibold))
                .foregroundStyle(WidgetDesign.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct GoalWidget: Widget {
    let kind: String = "GoalWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: GoalWidgetProvider()) { entry in
            GoalWidgetView(entry: entry)
                .gradeAimWidgetBackground()
        }
        .configurationDisplayName("Zielschnitt")
        .description("Ziel- und aktueller Schnitt mit GradeAim-Farben.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 4. Stundenplan

struct TimetableWidgetEntry: TimelineEntry {
    let date: Date
    let timetable: WidgetTimetableSnapshot
}

struct TimetableWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> TimetableWidgetEntry {
        TimetableWidgetEntry(
            date: Date(),
            timetable: WidgetTimetableSnapshot(
                headerTitle: "Nächste Stunde",
                featuredLesson: WidgetTimetableLessonSnapshot(
                    timeLabel: "09:00",
                    subjectName: "Englisch",
                    roomNumber: "204",
                    periodLabel: "3. Stunde",
                    colorHex: "#1E88E5",
                    isCurrent: false
                ),
                todayLessons: [],
                emptyMessage: nil
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (TimetableWidgetEntry) -> Void) {
        let snapshot = WidgetSharedStore.load()
        completion(TimetableWidgetEntry(
            date: Date(),
            timetable: snapshot?.timetable ?? WidgetTimetableSnapshot(
                headerTitle: "Nächste Stunde",
                featuredLesson: nil,
                todayLessons: [],
                emptyMessage: "Keine Stunden heute"
            )
        ))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TimetableWidgetEntry>) -> Void) {
        let snapshot = WidgetSharedStore.load()
        let entry = TimetableWidgetEntry(
            date: Date(),
            timetable: snapshot?.timetable ?? WidgetTimetableSnapshot(
                headerTitle: "Nächste Stunde",
                featuredLesson: nil,
                todayLessons: [],
                emptyMessage: "Keine Stunden heute"
            )
        )
        completion(Timeline(entries: [entry], policy: .after(widgetReloadDate(after: 15))))
    }
}

struct TimetableWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TimetableWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if family == .systemSmall {
                featuredTileContent
            } else {
                expandedContent
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
    }

    private var featuredTileContent: some View {
        Group {
            if let lesson = entry.timetable.featuredLesson {
                WidgetDesign.header(entry.timetable.headerTitle)
                lessonTile(lesson)
            } else if let empty = entry.timetable.emptyMessage {
                WidgetDesign.header("Stundenplan")
                Text(empty)
                    .font(.caption)
                    .foregroundStyle(WidgetDesign.secondaryText)
            } else {
                WidgetDesign.header("Stundenplan")
                Text("Keine Stunden")
                    .font(.caption)
                    .foregroundStyle(WidgetDesign.secondaryText)
            }
        }
    }

    private var expandedContent: some View {
        Group {
            WidgetDesign.header(entry.timetable.headerTitle)

            if let featured = entry.timetable.featuredLesson {
                lessonTile(featured)
            }

            if entry.timetable.todayLessons.count > 1 {
                ForEach(Array(entry.timetable.todayLessons.dropFirst().prefix(2).enumerated()), id: \.offset) { _, lesson in
                    HStack(spacing: 8) {
                        Text(lesson.timeLabel)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(WidgetDesign.secondaryText)
                            .frame(width: 38, alignment: .leading)
                        Text(lesson.subjectName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(WidgetDesign.primaryText)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                }
            } else if entry.timetable.featuredLesson == nil {
                Text(entry.timetable.emptyMessage ?? "Keine Stunden heute")
                    .font(.caption)
                    .foregroundStyle(WidgetDesign.secondaryText)
            }
        }
    }

    private func lessonTile(_ lesson: WidgetTimetableLessonSnapshot) -> some View {
        let subjectColor = WidgetDesign.color(from: lesson.colorHex)
        return VStack(spacing: 6) {
            Text(lesson.subjectName)
                .font(.headline.weight(.bold))
                .foregroundStyle(WidgetDesign.primaryText)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(lesson.periodLabel)
                .font(.caption.weight(.semibold))
                .foregroundStyle(WidgetDesign.secondaryText)
            if let room = lesson.roomNumber, !room.isEmpty {
                Text("Raum \(room)")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(WidgetDesign.secondaryText)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(subjectColor.opacity(0.18))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(subjectColor.opacity(0.85), lineWidth: 2)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct TimetableWidget: Widget {
    let kind: String = "TimetableWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TimetableWidgetProvider()) { entry in
            TimetableWidgetView(entry: entry)
                .gradeAimWidgetBackground()
        }
        .configurationDisplayName("Stundenplan")
        .description("Nächste Stunde oder aktueller Unterricht.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct SchulNotenWidgetsBundle: WidgetBundle {
    var body: some Widget {
        NextEventWidget()
        HolidayWidget()
        GoalWidget()
        TimetableWidget()
    }
}
