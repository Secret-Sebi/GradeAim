import Foundation
import UserNotifications

@MainActor
enum SmartNotificationService {

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func reschedule(appState: AppState) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        let settings = appState.data.notificationSettings
        guard settings.globalEnabled else { return }

        if settings.aiEnabled {
            await scheduleAINotifications(appState: appState, settings: settings)
        } else {
            await NotificationService.scheduleReminders(appState: appState)
        }
    }

    private static func scheduleAINotifications(appState: AppState, settings: NotificationSettings) async {
        let cal = Calendar.current
        let now = Date()

        for subject in appState.data.subjects where subject.notificationsEnabled {
            let current = appState.subjectAverage(for: subject)
            let target = subject.targetPoints ?? appState.profile.targetPoints
            let gap = current.map { max(target - $0, 0) } ?? 0
            let required = GradeCalculator.requiredFutureAverageForSubject(
                subject: subject,
                grades: appState.data.grades,
                weights: appState.data.gradeTypeWeights,
                targetAverage: target
            )

            for assignment in appState.data.timetable.assignments where assignment.subjectId == subject.id {
                guard let slot = appState.data.timetable.slots.first(where: { $0.id == assignment.slotId && !$0.isBreak }) else { continue }
                guard let next = nextWeekdayDate(assignment.weekday, hour: slot.startMinutes / 60, minute: slot.startMinutes % 60, from: now, calendar: cal) else { continue }

                if settings.remindEveningBefore, let evening = cal.date(byAdding: .day, value: -1, to: next) {
                    let eveningAt20 = cal.date(bySettingHour: 20, minute: 0, second: 0, of: evening) ?? evening
                    if eveningAt20 > now {
                        await schedule(
                            id: "ai-lesson-\(subject.id)-\(assignment.weekday.rawValue)",
                            title: "Vorbereitung: \(subject.name)",
                            body: buildLessonMessage(
                                subject: subject.name,
                                gap: gap,
                                target: target,
                                time: slot.label,
                                required: required.message,
                                style: settings.motivationStyle
                            ),
                            date: eveningAt20
                        )
                    }
                }

                if settings.remindMorningOf {
                    let morning = cal.date(bySettingHour: 7, minute: 30, second: 0, of: next) ?? next
                    if morning > now {
                        await schedule(
                            id: "ai-morning-\(subject.id)-\(assignment.weekday.rawValue)",
                            title: "Heute: \(subject.name)",
                            body: "Morgen hast du \(subject.name). \(slot.label) – bereite dich heute noch vor.",
                            date: morning
                        )
                    }
                }
            }

            for event in appState.data.events where event.subjectId == subject.id {
                guard shouldNotifyForEvent(event, settings: settings) else { continue }
                guard event.date > now else { continue }

                let daysBefore = max(settings.daysBeforeLesson, 1)
                if let reminderDate = cal.date(byAdding: .day, value: -daysBefore, to: event.date) {
                    let at19 = cal.date(bySettingHour: 19, minute: 0, second: 0, of: reminderDate) ?? reminderDate
                    if at19 > now {
                        await schedule(
                            id: "ai-exam-\(event.id.uuidString)",
                            title: "\(event.kind.rawValue): \(subject.name)",
                            body: buildExamMessage(
                                subject: subject.name,
                                kind: event.kind,
                                gap: gap,
                                target: target,
                                eventDate: event.date,
                                required: required.message,
                                style: settings.motivationStyle
                            ),
                            date: at19
                        )
                    }
                }
            }
        }
    }

    private static func shouldNotifyForEvent(_ event: CalendarEvent, settings: NotificationSettings) -> Bool {
        switch event.kind {
        case .klausur: return settings.notifyForKlausuren
        case .test: return settings.notifyForTests
        case .pruefung, .referat: return settings.notifyForOtherExams
        case .sonstiges: return settings.notifyForOtherExams
        }
    }

    private static func buildLessonMessage(
        subject: String,
        gap: Double,
        target: Double,
        time: String,
        required: String,
        style: MotivationStyle
    ) -> String {
        switch style {
        case .friendly:
            return "Du hast bald \(subject) (\(time)). Dir fehlen noch \(GradeCalculator.formatAverage(gap)) Punkte bis zu deinem Ziel von \(GradeCalculator.formatAverage(target)). \(required)"
        case .direct:
            return "Morgen \(subject) um \(time). Ziel: \(GradeCalculator.formatAverage(target)) Punkte. Heute kurz wiederholen."
        case .goalFocused:
            return "Dein \(subject)-Ziel liegt bei \(GradeCalculator.formatAverage(target)) Punkten. Bereite dich heute vor – \(required)"
        }
    }

    private static func buildExamMessage(
        subject: String,
        kind: CalendarEventKind,
        gap: Double,
        target: Double,
        eventDate: Date,
        required: String,
        style: MotivationStyle
    ) -> String {
        let when = eventDate.formatted(date: .abbreviated, time: .shortened)
        switch style {
        case .friendly:
            return "Bald steht deine \(kind.rawValue) in \(subject) an (\(when)). Dir fehlen noch \(GradeCalculator.formatAverage(gap)) Punkte bis zu deinem Ziel. \(required)"
        case .direct:
            return "\(kind.rawValue) \(subject) am \(when). Ziel: \(GradeCalculator.formatAverage(target)) Punkte – jetzt vorbereiten."
        case .goalFocused:
            return "Deine \(kind.rawValue) in \(subject) naht. Nutze die Zeit, um dein Ziel von \(GradeCalculator.formatAverage(target)) Punkten anzugehen."
        }
    }

    private static func nextWeekdayDate(_ weekday: Weekday, hour: Int, minute: Int, from: Date, calendar: Calendar) -> Date? {
        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: from)
        components.weekday = weekday.rawValue + 1
        components.hour = hour
        components.minute = minute
        guard var date = calendar.date(from: components) else { return nil }
        if date <= from {
            date = calendar.date(byAdding: .weekOfYear, value: 1, to: date) ?? date
        }
        return date
    }

    private static func schedule(id: String, title: String, body: String, date: Date) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        try? await UNUserNotificationCenter.current().add(request)
    }
}
