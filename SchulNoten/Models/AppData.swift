import Foundation

struct AppData: Codable, Equatable {
    static let currentVersion = 4

    var dataVersion: Int
    var profile: UserProfile
    var subjects: [Subject]
    var grades: [Grade]
    var events: [CalendarEvent]
    var gradeTypeWeights: [GradeType: Double]
    var halbjahre: [HalbjahrRecord]
    var timetable: TimetableData
    var notificationSettings: NotificationSettings
    var absences: [AbsenceRecord]
    var currentHalbjahr: Int

    enum CodingKeys: String, CodingKey {
        case dataVersion, profile, subjects, grades, events, gradeTypeWeights
        case halbjahre, timetable, notificationSettings, absences, currentHalbjahr
    }

    init(
        dataVersion: Int,
        profile: UserProfile,
        subjects: [Subject],
        grades: [Grade],
        events: [CalendarEvent],
        gradeTypeWeights: [GradeType: Double],
        halbjahre: [HalbjahrRecord],
        timetable: TimetableData,
        notificationSettings: NotificationSettings,
        absences: [AbsenceRecord],
        currentHalbjahr: Int
    ) {
        self.dataVersion = dataVersion
        self.profile = profile
        self.subjects = subjects
        self.grades = grades
        self.events = events
        self.gradeTypeWeights = gradeTypeWeights
        self.halbjahre = halbjahre
        self.timetable = timetable
        self.notificationSettings = notificationSettings
        self.absences = absences
        self.currentHalbjahr = currentHalbjahr
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        dataVersion = try c.decodeIfPresent(Int.self, forKey: .dataVersion) ?? 1
        profile = try c.decode(UserProfile.self, forKey: .profile)
        subjects = try c.decodeIfPresent([Subject].self, forKey: .subjects) ?? []
        grades = try c.decodeIfPresent([Grade].self, forKey: .grades) ?? []
        events = try c.decodeIfPresent([CalendarEvent].self, forKey: .events) ?? []
        gradeTypeWeights = try c.decodeIfPresent([GradeType: Double].self, forKey: .gradeTypeWeights) ?? GradeType.defaultWeights
        halbjahre = try c.decodeIfPresent([HalbjahrRecord].self, forKey: .halbjahre) ?? HalbjahrRecord.defaultRecords()
        timetable = try c.decodeIfPresent(TimetableData.self, forKey: .timetable) ?? .empty
        notificationSettings = try c.decodeIfPresent(NotificationSettings.self, forKey: .notificationSettings) ?? .default
        absences = try c.decodeIfPresent([AbsenceRecord].self, forKey: .absences) ?? []
        currentHalbjahr = try c.decodeIfPresent(Int.self, forKey: .currentHalbjahr) ?? 1
    }

    static let empty = AppData(
        dataVersion: currentVersion,
        profile: .default,
        subjects: [],
        grades: [],
        events: [],
        gradeTypeWeights: GradeType.defaultWeights,
        halbjahre: HalbjahrRecord.defaultRecords(),
        timetable: .empty,
        notificationSettings: .default,
        absences: [],
        currentHalbjahr: 1
    )
}

extension GradeType {
    static var defaultWeights: [GradeType: Double] {
        Dictionary(uniqueKeysWithValues: GradeType.allCases.map { ($0, $0.defaultWeight) })
    }
}

extension CalendarEvent {
    enum CodingKeys: String, CodingKey {
        case id, title, subjectId, date, colorHex, notes, kind, hasSpecificTime
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        subjectId = try c.decodeIfPresent(UUID.self, forKey: .subjectId)
        date = try c.decode(Date.self, forKey: .date)
        colorHex = try c.decode(String.self, forKey: .colorHex)
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        kind = try c.decodeIfPresent(CalendarEventKind.self, forKey: .kind) ?? .sonstiges
        hasSpecificTime = try c.decodeIfPresent(Bool.self, forKey: .hasSpecificTime) ?? false
    }
}

extension TimetableData {
    enum CodingKeys: String, CodingKey {
        case slots, assignments, entries, uploadedImagePath
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let slots = try? c.decode([TimeSlot].self, forKey: .slots),
           let assignments = try? c.decode([TimetableAssignment].self, forKey: .assignments) {
            self.slots = slots
            self.assignments = assignments
        } else if let legacy = try? c.decode([TimetableEntry].self, forKey: .entries) {
            let defaultSlots = TimeSlot.defaultLessonSlots
            self.slots = defaultSlots
            self.assignments = legacy.compactMap { entry in
                guard let slot = defaultSlots[safe: entry.hour - 1] else { return nil }
                return TimetableAssignment(slotId: slot.id, weekday: entry.weekday, subjectId: entry.subjectId)
            }
        } else {
            self = .empty
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(slots, forKey: .slots)
        try c.encode(assignments, forKey: .assignments)
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
