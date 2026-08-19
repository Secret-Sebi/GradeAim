import Foundation

struct WidgetEventSnapshot: Codable {
    let title: String
    let subtitle: String
    let kind: String
}

struct WidgetHolidaySnapshot: Codable {
    let name: String
    let dateRange: String
}

struct WidgetSnapshot: Codable {
    let events: [WidgetEventSnapshot]
    let holiday: WidgetHolidaySnapshot?
    let updatedAt: Date
}

enum WidgetDataStore {
    static let appGroupID = "group.com.schulnoten.shared"
    static let snapshotKey = "widgetSnapshot"

    @MainActor
    static func update(from appState: AppState) {
        let defaults = UserDefaults(suiteName: appGroupID) ?? .standard
        let events = appState.upcomingEvents.prefix(3).map { event -> WidgetEventSnapshot in
            let subject = appState.data.subjects.first { $0.id == event.subjectId }
            return WidgetEventSnapshot(
                title: subject?.name ?? event.title,
                subtitle: appState.nextEventLabel(for: event),
                kind: event.kind.rawValue
            )
        }
        let holiday = appState.nextHoliday.map { h in
            WidgetHolidaySnapshot(
                name: h.name,
                dateRange: "\(h.startDate.formatted(date: .numeric, time: .omitted)) – \(h.endDate.formatted(date: .numeric, time: .omitted))"
            )
        }
        let snapshot = WidgetSnapshot(events: Array(events), holiday: holiday, updatedAt: Date())
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: snapshotKey)
        }
    }

    static func load() -> WidgetSnapshot? {
        let defaults = UserDefaults(suiteName: appGroupID) ?? .standard
        guard let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}
