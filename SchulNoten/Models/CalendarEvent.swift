import Foundation

enum CalendarEventKind: String, Codable, CaseIterable, Identifiable {
    case klausur = "Klausur"
    case test = "Test"
    case pruefung = "Prüfung"
    case referat = "Referat"
    case muendlich = "Mündlich"
    case sonstiges = "Sonstiges"
    case abitur = "Abitur"
    case realschuleGraduationExam = "Abschlussprüfung"

    var id: String { rawValue }

    static var selectableCases: [CalendarEventKind] {
        selectableCases(for: .abitur)
    }

    static func selectableCases(for mode: AppMode) -> [CalendarEventKind] {
        switch mode {
        case .regular:
            return [.klausur, .test, .referat, .sonstiges]
        case .abitur:
            return [.klausur, .test, .referat, .sonstiges]
        }
    }

    static func selectableCases(for profile: UserProfile) -> [CalendarEventKind] {
        switch (profile.schoolType, profile.mode) {
        case (.realschule, .regular):
            return [.klausur, .test, .referat, .sonstiges, .realschuleGraduationExam]
        case (.gymnasium, .abitur):
            return [.klausur, .test, .referat, .sonstiges, .abitur]
        default:
            return [.klausur, .test, .referat, .sonstiges]
        }
    }

    var storageKey: String {
        switch self {
        case .klausur: return "klausur"
        case .test: return "test"
        case .pruefung: return "pruefung"
        case .referat: return "referat"
        case .muendlich: return "muendlich"
        case .sonstiges: return "sonstiges"
        case .abitur: return "abitur"
        case .realschuleGraduationExam: return "realschuleGraduationExam"
        }
    }

    func localizedName(language: AppLanguage) -> String {
        LocalizationCatalog.localized("event.kind.\(storageKey)", language: language)
    }

    func localizedName(language: AppLanguage, mode: AppMode) -> String {
        if mode == .regular && self == .klausur {
            return LocalizationCatalog.localized("event.kind.schulaufgabe", language: language)
        }
        return localizedName(language: language)
    }

    var defaultColor: String {
        CalendarEventKindPalette.colorHex(for: self)
    }

    var usesGraduationEventHighlight: Bool {
        self == .abitur || self == .realschuleGraduationExam
    }

    /// Backward compatibility for existing call sites.
    var usesAbiturEventHighlight: Bool { usesGraduationEventHighlight }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        if let kind = CalendarEventKind(rawValue: raw) {
            self = kind
        } else {
            self = .sonstiges
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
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
    var syncUpdatedAt: Date?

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

    /// Anzeige-Farbe leitet sich immer vom Termin-Typ ab (nicht von veralteten `colorHex`-Werten).
    var displayColorHex: String {
        kind.defaultColor
    }
}

/// Zentrale Farbzuordnung Terminart → Farbe (GradeAim-Palette).
enum CalendarEventKindPalette {
    /// Gelb für Referat (`EventColor.yellow`).
    static let referat = EventColor.yellow.hex
    /// Dunkles Gold für Abitur / Realschul-Abschlussprüfung (wie Abi-Badge-Stil).
    static let graduation = "#C9A227"

    static func colorHex(for kind: CalendarEventKind) -> String {
        switch kind {
        case .klausur: return EventColor.red.hex
        case .test: return EventColor.blue.hex
        case .referat: return referat
        case .pruefung: return EventColor.green.hex
        case .muendlich: return EventColor.purple.hex
        case .sonstiges: return EventColor.green.hex
        case .abitur, .realschuleGraduationExam: return graduation
        }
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
    case appointments
    case timetable

    var id: String { rawValue }

    func localizedName(language: AppLanguage) -> String {
        switch self {
        case .appointments: return LocalizationCatalog.localized("calendar.segment.appointments", language: language)
        case .timetable: return LocalizationCatalog.localized("calendar.segment.timetable", language: language)
        }
    }
}

enum TermineCalendarLayout: String, CaseIterable, Identifiable {
    case month
    case week

    var id: String { rawValue }

    func localizedName(language: AppLanguage) -> String {
        switch self {
        case .month: return LocalizationCatalog.localized("calendar.monthView", language: language)
        case .week: return LocalizationCatalog.localized("calendar.weekView", language: language)
        }
    }
}
