import Foundation

enum CalendarEventKind: String, Codable, CaseIterable, Identifiable {
    case klausur = "Klausur"
    case test = "Test"
    case pruefung = "Prüfung"
    case referat = "Referat"
    case sonstiges = "Sonstiges"

    var id: String { rawValue }

    var defaultColor: String {
        switch self {
        case .klausur: return EventColor.red.hex
        case .test: return EventColor.orange.hex
        case .pruefung: return EventColor.purple.hex
        case .referat: return EventColor.blue.hex
        case .sonstiges: return EventColor.teal.hex
        }
    }
}

struct CalendarEvent: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var subjectId: UUID?
    var date: Date
    var colorHex: String
    var notes: String
    var kind: CalendarEventKind
    var hasSpecificTime: Bool

    init(
        id: UUID = UUID(),
        title: String,
        subjectId: UUID? = nil,
        date: Date,
        colorHex: String = EventColor.red.hex,
        notes: String = "",
        kind: CalendarEventKind = .sonstiges,
        hasSpecificTime: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subjectId = subjectId
        self.date = date
        self.colorHex = colorHex
        self.notes = notes
        self.kind = kind
        self.hasSpecificTime = hasSpecificTime
    }

    var timeLabel: String? {
        guard hasSpecificTime else { return nil }
        return date.formatted(date: .omitted, time: .shortened)
    }
}

enum EventColor: String, CaseIterable, Identifiable {
    case red, orange, yellow, green, blue, purple, pink, teal

    var id: String { rawValue }

    var hex: String {
        switch self {
        case .red: return "#FF453A"
        case .orange: return "#FF9F0A"
        case .yellow: return "#FFD60A"
        case .green: return "#30D158"
        case .blue: return "#0A84FF"
        case .purple: return "#BF5AF2"
        case .pink: return "#FF375F"
        case .teal: return "#64D2FF"
        }
    }

    var name: String {
        switch self {
        case .red: return "Rot"
        case .orange: return "Orange"
        case .yellow: return "Gelb"
        case .green: return "Grün"
        case .blue: return "Blau"
        case .purple: return "Lila"
        case .pink: return "Pink"
        case .teal: return "Türkis"
        }
    }
}

enum CalendarViewMode: String, CaseIterable, Identifiable {
    case month = "Monat"
    case week = "Woche"
    var id: String { rawValue }
}
