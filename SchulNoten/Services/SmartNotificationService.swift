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
        guard settings.globalEnabled, settings.remindEveningBefore else { return }

        let calendar = Calendar.current
        let now = Date()
        let daysBefore = max(settings.daysBeforeEvent, 1)

        let language = appState.language

        for event in appState.data.events {
            guard event.date > now else { continue }

            if let subjectId = event.subjectId {
                guard let subject = appState.data.subjects.first(where: { $0.id == subjectId }) else { continue }
                guard subject.notificationsEnabled else { continue }
            }

            guard let reminderDay = calendar.date(byAdding: .day, value: -daysBefore, to: event.date) else { continue }
            let reminderDate = calendar.date(
                bySettingHour: settings.eveningBeforeHour,
                minute: settings.eveningBeforeMinute,
                second: 0,
                of: reminderDay
            ) ?? reminderDay

            guard reminderDate > now else { continue }

            let subjectName = event.subjectId.flatMap { id in
                appState.data.subjects.first(where: { $0.id == id })?.name
            } ?? LocalizationCatalog.localized("notification.subjectFallback", language: language)

            let kindName = event.kind.localizedName(language: language, mode: appState.profile.mode)

            await schedule(
                id: "event-\(event.id.uuidString)",
                title: LocalizationCatalog.localized(
                    "notification.title",
                    language: language,
                    [kindName, subjectName]
                ),
                body: reminderBody(
                    kindName: kindName,
                    subjectName: subjectName,
                    daysBefore: daysBefore,
                    language: language
                ),
                date: reminderDate
            )
        }
    }

    private static func reminderBody(
        kindName: String,
        subjectName: String,
        daysBefore: Int,
        language: AppLanguage
    ) -> String {
        if daysBefore == 1 {
            return LocalizationCatalog.localized(
                "notification.reminder.tomorrow",
                language: language,
                [kindName, subjectName]
            )
        }
        return LocalizationCatalog.localized(
            "notification.reminder.inDays",
            language: language,
            [daysBefore, kindName, subjectName]
        )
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
