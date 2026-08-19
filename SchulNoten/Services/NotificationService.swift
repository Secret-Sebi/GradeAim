import Foundation
import UserNotifications

@MainActor
enum NotificationService {
    static func requestPermission() async -> Bool {
        await SmartNotificationService.requestPermission()
    }

    static func scheduleReminders(appState: AppState) async {
        await SmartNotificationService.reschedule(appState: appState)
    }
}
