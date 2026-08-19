import WidgetKit
import SwiftUI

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

enum WidgetSharedStore {
    static let appGroupID = "group.com.schulnoten.shared"
    static let snapshotKey = "widgetSnapshot"

    static func load() -> WidgetSnapshot? {
        let defaults = UserDefaults(suiteName: appGroupID) ?? .standard
        guard let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}

struct EventsWidgetEntry: TimelineEntry {
    let date: Date
    let events: [WidgetEventSnapshot]
}

struct EventsWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> EventsWidgetEntry {
        EventsWidgetEntry(date: Date(), events: [
            WidgetEventSnapshot(title: "Chemie", subtitle: "Morgen · 08:00", kind: "Klausur")
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (EventsWidgetEntry) -> Void) {
        let events = WidgetSharedStore.load()?.events ?? []
        completion(EventsWidgetEntry(date: Date(), events: events))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EventsWidgetEntry>) -> Void) {
        let events = WidgetSharedStore.load()?.events ?? []
        let entry = EventsWidgetEntry(date: Date(), events: events)
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct EventsWidgetView: View {
    let entry: EventsWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Nächste Termine")
                .font(.caption.weight(.semibold))
            if entry.events.isEmpty {
                Text("Keine Termine")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(entry.events.enumerated()), id: \.offset) { _, event in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.title).font(.subheadline.weight(.semibold))
                        Text("\(event.subtitle) · \(event.kind)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
    }
}

struct EventsWidget: Widget {
    let kind: String = "EventsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: EventsWidgetProvider()) { entry in
            EventsWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Nächste Termine")
        .description("Zeigt deine nächsten Kalendertermine.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct HolidayWidgetEntry: TimelineEntry {
    let date: Date
    let holiday: WidgetHolidaySnapshot?
}

struct HolidayWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> HolidayWidgetEntry {
        HolidayWidgetEntry(date: Date(), holiday: WidgetHolidaySnapshot(name: "Herbstferien", dateRange: "26.10. – 30.10."))
    }

    func getSnapshot(in context: Context, completion: @escaping (HolidayWidgetEntry) -> Void) {
        completion(HolidayWidgetEntry(date: Date(), holiday: WidgetSharedStore.load()?.holiday))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HolidayWidgetEntry>) -> Void) {
        let holiday = WidgetSharedStore.load()?.holiday
        let entry = HolidayWidgetEntry(date: Date(), holiday: holiday)
        let next = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct HolidayWidgetView: View {
    let entry: HolidayWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Nächste Ferien")
                .font(.caption.weight(.semibold))
            if let holiday = entry.holiday {
                Text(holiday.name)
                    .font(.subheadline.weight(.semibold))
                Text(holiday.dateRange)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Keine Ferien gefunden")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
    }
}

struct HolidayWidget: Widget {
    let kind: String = "HolidayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HolidayWidgetProvider()) { entry in
            HolidayWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Nächste Ferien")
        .description("Zeigt die nächsten Schulferien deines Bundeslandes.")
        .supportedFamilies([.systemSmall])
    }
}

@main
struct SchulNotenWidgetsBundle: WidgetBundle {
    var body: some Widget {
        EventsWidget()
        HolidayWidget()
    }
}
