import Foundation

enum Weekday: Int, Codable, CaseIterable, Identifiable {
    case montag = 1, dienstag, mittwoch, donnerstag, freitag

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .montag: return "Montag"
        case .dienstag: return "Dienstag"
        case .mittwoch: return "Mittwoch"
        case .donnerstag: return "Donnerstag"
        case .freitag: return "Freitag"
        }
    }

    var shortName: String {
        switch self {
        case .montag: return "Mo"
        case .dienstag: return "Di"
        case .mittwoch: return "Mi"
        case .donnerstag: return "Do"
        case .freitag: return "Fr"
        }
    }

    private var localizationKey: String {
        switch self {
        case .montag: return "monday"
        case .dienstag: return "tuesday"
        case .mittwoch: return "wednesday"
        case .donnerstag: return "thursday"
        case .freitag: return "friday"
        }
    }

    private var shortLocalizationKey: String {
        switch self {
        case .montag: return "mon"
        case .dienstag: return "tue"
        case .mittwoch: return "wed"
        case .donnerstag: return "thu"
        case .freitag: return "fri"
        }
    }

    func localizedName(language: AppLanguage) -> String {
        LocalizationCatalog.localized("weekday.\(localizationKey)", language: language)
    }

    func localizedShortName(language: AppLanguage) -> String {
        LocalizationCatalog.localized("weekday.short.\(shortLocalizationKey)", language: language)
    }
}

struct TimeSlot: Identifiable, Codable, Equatable {
    var id: UUID
    var startMinutes: Int
    var endMinutes: Int
    var isBreak: Bool

    init(id: UUID = UUID(), startMinutes: Int, endMinutes: Int, isBreak: Bool = false) {
        self.id = id
        self.startMinutes = startMinutes
        self.endMinutes = endMinutes
        self.isBreak = isBreak
    }

    var label: String {
        "\(Self.format(startMinutes))–\(Self.format(endMinutes))"
    }

    static func format(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    static var defaultLessonSlots: [TimeSlot] {
        [
            TimeSlot(startMinutes: 8 * 60, endMinutes: 8 * 60 + 45),
            TimeSlot(startMinutes: 8 * 60 + 45, endMinutes: 9 * 60 + 30),
            TimeSlot(startMinutes: 9 * 60 + 45, endMinutes: 10 * 60 + 30, isBreak: false),
            TimeSlot(startMinutes: 10 * 60 + 30, endMinutes: 11 * 60 + 15),
            TimeSlot(startMinutes: 11 * 60 + 30, endMinutes: 12 * 60 + 15),
            TimeSlot(startMinutes: 12 * 60 + 15, endMinutes: 13 * 60)
        ]
    }
}

struct TimetableAssignment: Identifiable, Codable, Equatable {
    var id: UUID
    var slotId: UUID
    var weekday: Weekday
    var subjectId: UUID?
    var roomNumber: String?

    init(
        id: UUID = UUID(),
        slotId: UUID,
        weekday: Weekday,
        subjectId: UUID? = nil,
        roomNumber: String? = nil
    ) {
        self.id = id
        self.slotId = slotId
        self.weekday = weekday
        self.subjectId = subjectId
        self.roomNumber = roomNumber?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}

struct TimetableData: Codable, Equatable {
    var slots: [TimeSlot]
    var assignments: [TimetableAssignment]
    var defaultRoomBySubjectId: [String: String]

    static var empty: TimetableData {
        let slots = TimeSlot.defaultLessonSlots
        return TimetableData(slots: slots, assignments: [], defaultRoomBySubjectId: [:])
    }

    func subjectId(slotId: UUID, weekday: Weekday) -> UUID? {
        assignment(slotId: slotId, weekday: weekday)?.subjectId
    }

    func assignment(slotId: UUID, weekday: Weekday) -> TimetableAssignment? {
        assignments.first { $0.slotId == slotId && $0.weekday == weekday }
    }
}

// Legacy migration support
struct TimetableEntry: Codable, Equatable {
    var id: UUID
    var weekday: Weekday
    var hour: Int
    var subjectName: String
    var subjectId: UUID?
}

struct LegacyTimetableData: Codable {
    var entries: [TimetableEntry]
    var uploadedImagePath: String?
}
