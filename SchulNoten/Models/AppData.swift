import Foundation

struct AppData: Codable, Equatable {
    static let currentVersion = 23

    var dataVersion: Int
    var profile: UserProfile
    var subjects: [Subject]
    var grades: [Grade]
    var events: [CalendarEvent]
    var gradeTypeWeights: [GradeType: Double]
    var defaultRegularPerformanceWeights: SubjectPerformanceWeights
    var halbjahre: [HalbjahrRecord]
    var timetable: TimetableData
    var notificationSettings: NotificationSettings
    var absences: [AbsenceRecord]
    var currentHalbjahr: Int
    var abiExams: [AbiExamSlot]
    var realschuleFinalExams: [RealschuleFinalExamSlot]
    var archivedSchoolYears: [ArchivedSchoolYear]
    var savedWorkspaces: [SavedGradeWorkspace]
    var activeYearWorkspace: SchoolYearSnapshot?
    var viewingArchivedYearId: UUID?
    var needsNewYearSetup: Bool
    var pendingSetupGradeLevel: GradeLevelSelection?
    var pendingSetupKind: YearSetupKind?
    var cloudMeta: AppDataCloudMeta

    enum CodingKeys: String, CodingKey {
        case dataVersion, profile, subjects, grades, events, gradeTypeWeights, defaultRegularPerformanceWeights
        case halbjahre, timetable, notificationSettings, absences, currentHalbjahr, abiExams, realschuleFinalExams
        case archivedSchoolYears, savedWorkspaces, activeYearWorkspace, viewingArchivedYearId
        case needsNewYearSetup, pendingSetupGradeLevel, pendingSetupKind, cloudMeta
    }

    init(
        dataVersion: Int,
        profile: UserProfile,
        subjects: [Subject],
        grades: [Grade],
        events: [CalendarEvent],
        gradeTypeWeights: [GradeType: Double],
        defaultRegularPerformanceWeights: SubjectPerformanceWeights = .default,
        halbjahre: [HalbjahrRecord],
        timetable: TimetableData,
        notificationSettings: NotificationSettings,
        absences: [AbsenceRecord],
        currentHalbjahr: Int,
        abiExams: [AbiExamSlot] = AbiRulesProvider.defaultRegularSlots(for: AbiRulesProvider.rules(for: .default)),
        realschuleFinalExams: [RealschuleFinalExamSlot] = [],
        archivedSchoolYears: [ArchivedSchoolYear] = [],
        savedWorkspaces: [SavedGradeWorkspace] = [],
        activeYearWorkspace: SchoolYearSnapshot? = nil,
        viewingArchivedYearId: UUID? = nil,
        needsNewYearSetup: Bool = false,
        pendingSetupGradeLevel: GradeLevelSelection? = nil,
        pendingSetupKind: YearSetupKind? = nil,
        cloudMeta: AppDataCloudMeta = AppDataCloudMeta()
    ) {
        self.dataVersion = dataVersion
        self.profile = profile
        self.subjects = subjects
        self.grades = grades
        self.events = events
        self.gradeTypeWeights = gradeTypeWeights
        self.defaultRegularPerformanceWeights = defaultRegularPerformanceWeights
        self.halbjahre = halbjahre
        self.timetable = timetable
        self.notificationSettings = notificationSettings
        self.absences = absences
        self.currentHalbjahr = currentHalbjahr
        self.abiExams = abiExams
        self.realschuleFinalExams = realschuleFinalExams
        self.archivedSchoolYears = archivedSchoolYears
        self.savedWorkspaces = savedWorkspaces
        self.activeYearWorkspace = activeYearWorkspace
        self.viewingArchivedYearId = viewingArchivedYearId
        self.needsNewYearSetup = needsNewYearSetup
        self.pendingSetupGradeLevel = pendingSetupGradeLevel
        self.pendingSetupKind = pendingSetupKind
        self.cloudMeta = cloudMeta
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        dataVersion = try c.decodeIfPresent(Int.self, forKey: .dataVersion) ?? 1
        profile = try c.decode(UserProfile.self, forKey: .profile)
        subjects = try c.decodeIfPresent([Subject].self, forKey: .subjects) ?? []
        grades = try c.decodeIfPresent([Grade].self, forKey: .grades) ?? []
        events = try c.decodeIfPresent([CalendarEvent].self, forKey: .events) ?? []
        gradeTypeWeights = try c.decodeIfPresent([GradeType: Double].self, forKey: .gradeTypeWeights) ?? GradeType.defaultWeights
        defaultRegularPerformanceWeights = try c.decodeIfPresent(
            SubjectPerformanceWeights.self,
            forKey: .defaultRegularPerformanceWeights
        ) ?? .default
        halbjahre = try c.decodeIfPresent([HalbjahrRecord].self, forKey: .halbjahre) ?? HalbjahrRecord.defaultRecords()
        timetable = try c.decodeIfPresent(TimetableData.self, forKey: .timetable) ?? .empty
        notificationSettings = try c.decodeIfPresent(NotificationSettings.self, forKey: .notificationSettings) ?? .default
        absences = try c.decodeIfPresent([AbsenceRecord].self, forKey: .absences) ?? []
        currentHalbjahr = try c.decodeIfPresent(Int.self, forKey: .currentHalbjahr) ?? 1
        abiExams = try c.decodeIfPresent([AbiExamSlot].self, forKey: .abiExams)
            ?? AbiRulesProvider.defaultRegularSlots(for: AbiRulesProvider.rules(for: profile))
        realschuleFinalExams = try c.decodeIfPresent([RealschuleFinalExamSlot].self, forKey: .realschuleFinalExams)
            ?? RealschuleGraduationExamProvider.defaultSlots(for: profile)
        archivedSchoolYears = try c.decodeIfPresent([ArchivedSchoolYear].self, forKey: .archivedSchoolYears) ?? []
        savedWorkspaces = try c.decodeIfPresent([SavedGradeWorkspace].self, forKey: .savedWorkspaces) ?? []
        activeYearWorkspace = try c.decodeIfPresent(SchoolYearSnapshot.self, forKey: .activeYearWorkspace)
        viewingArchivedYearId = try c.decodeIfPresent(UUID.self, forKey: .viewingArchivedYearId)
        needsNewYearSetup = try c.decodeIfPresent(Bool.self, forKey: .needsNewYearSetup) ?? false
        pendingSetupGradeLevel = try c.decodeIfPresent(GradeLevelSelection.self, forKey: .pendingSetupGradeLevel)
        pendingSetupKind = try c.decodeIfPresent(YearSetupKind.self, forKey: .pendingSetupKind)
        cloudMeta = try c.decodeIfPresent(AppDataCloudMeta.self, forKey: .cloudMeta) ?? AppDataCloudMeta()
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
        currentHalbjahr: 1,
        abiExams: AbiRulesProvider.defaultRegularSlots(for: AbiRulesProvider.rules(for: .default)),
        realschuleFinalExams: RealschuleGraduationExamProvider.defaultSlots(for: .default)
    )
}

extension GradeType {
    static var defaultWeights: [GradeType: Double] {
        Dictionary(uniqueKeysWithValues: GradeType.allCases.map { ($0, $0.defaultWeight) })
    }
}

extension CalendarEvent {
    enum CodingKeys: String, CodingKey {
        case id, title, subjectId, date, colorHex, notes, kind, hasSpecificTime, syncUpdatedAt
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
        syncUpdatedAt = try c.decodeIfPresent(Date.self, forKey: .syncUpdatedAt)
    }
}

extension TimetableData {
    enum CodingKeys: String, CodingKey {
        case slots, assignments, defaultRoomBySubjectId, entries, uploadedImagePath
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let slots = try? c.decode([TimeSlot].self, forKey: .slots),
           let assignments = try? c.decode([TimetableAssignment].self, forKey: .assignments) {
            self.slots = slots
            self.assignments = assignments
            self.defaultRoomBySubjectId = try c.decodeIfPresent([String: String].self, forKey: .defaultRoomBySubjectId) ?? [:]
        } else if let legacy = try? c.decode([TimetableEntry].self, forKey: .entries) {
            let defaultSlots = TimeSlot.defaultLessonSlots
            self.slots = defaultSlots
            self.assignments = legacy.compactMap { entry in
                guard let slot = defaultSlots[safe: entry.hour - 1] else { return nil }
                return TimetableAssignment(slotId: slot.id, weekday: entry.weekday, subjectId: entry.subjectId)
            }
            self.defaultRoomBySubjectId = [:]
        } else {
            self = .empty
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(slots, forKey: .slots)
        try c.encode(assignments, forKey: .assignments)
        if !defaultRoomBySubjectId.isEmpty {
            try c.encode(defaultRoomBySubjectId, forKey: .defaultRoomBySubjectId)
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
