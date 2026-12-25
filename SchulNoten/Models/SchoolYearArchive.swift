import Foundation

enum YearSetupKind: String, Codable, Equatable {
    case newSchoolYear
    case modeSwitchGoalOnly
    case schoolTypeSwitch
}

struct SavedGradeWorkspace: Codable, Equatable, Identifiable {
    var key: String
    var gradeLevel: GradeLevelSelection
    var savedAt: Date
    var snapshot: SchoolYearSnapshot

    var id: String { key }

    init(
        key: String,
        gradeLevel: GradeLevelSelection,
        savedAt: Date = Date(),
        snapshot: SchoolYearSnapshot
    ) {
        self.key = key
        self.gradeLevel = gradeLevel
        self.savedAt = savedAt
        self.snapshot = snapshot
    }
}

struct SchoolYearSnapshot: Codable, Equatable {
    var profile: UserProfile
    var subjects: [Subject]
    var grades: [Grade]
    var events: [CalendarEvent]
    var gradeTypeWeights: [GradeType: Double]
    var defaultRegularPerformanceWeights: SubjectPerformanceWeights
    var halbjahre: [HalbjahrRecord]
    var timetable: TimetableData
    var absences: [AbsenceRecord]
    var currentHalbjahr: Int
    var abiExams: [AbiExamSlot]
    var realschuleFinalExams: [RealschuleFinalExamSlot]
}

struct ArchivedSchoolYear: Codable, Identifiable, Equatable {
    var id: UUID
    var identityKey: String
    var displayTitle: String
    var schoolYearLabel: String
    var gradeLevel: GradeLevelSelection
    var archivedAt: Date
    var isClosed: Bool
    var snapshot: SchoolYearSnapshot

    init(
        id: UUID = UUID(),
        identityKey: String,
        displayTitle: String,
        schoolYearLabel: String,
        gradeLevel: GradeLevelSelection,
        archivedAt: Date = Date(),
        isClosed: Bool = true,
        snapshot: SchoolYearSnapshot
    ) {
        self.id = id
        self.identityKey = identityKey
        self.displayTitle = displayTitle
        self.schoolYearLabel = schoolYearLabel
        self.gradeLevel = gradeLevel
        self.archivedAt = archivedAt
        self.isClosed = isClosed
        self.snapshot = snapshot
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        displayTitle = try container.decode(String.self, forKey: .displayTitle)
        schoolYearLabel = try container.decode(String.self, forKey: .schoolYearLabel)
        gradeLevel = try container.decode(GradeLevelSelection.self, forKey: .gradeLevel)
        archivedAt = try container.decode(Date.self, forKey: .archivedAt)
        isClosed = try container.decode(Bool.self, forKey: .isClosed)
        snapshot = try container.decode(SchoolYearSnapshot.self, forKey: .snapshot)
        identityKey = try container.decodeIfPresent(String.self, forKey: .identityKey)
            ?? SchoolYearManager.archiveIdentityKey(gradeLevel: gradeLevel, schoolYearLabel: schoolYearLabel)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(identityKey, forKey: .identityKey)
        try container.encode(displayTitle, forKey: .displayTitle)
        try container.encode(schoolYearLabel, forKey: .schoolYearLabel)
        try container.encode(gradeLevel, forKey: .gradeLevel)
        try container.encode(archivedAt, forKey: .archivedAt)
        try container.encode(isClosed, forKey: .isClosed)
        try container.encode(snapshot, forKey: .snapshot)
    }

    private enum CodingKeys: String, CodingKey {
        case id, identityKey, displayTitle, schoolYearLabel, gradeLevel, archivedAt, isClosed, snapshot
    }
}

enum SchoolYearCloseResult: Equatable {
    case success
    case alreadyArchived(displayTitle: String)
    case incompleteSubjects
    case invalidState
}

enum GradeLevelChangeKind: Equatable {
    case same
    case regularToRegular
    case regularToAbitur
    case abiturToRegular
}

enum SchoolYearManager {
    static func workspaceKey(for gradeLevel: GradeLevelSelection, schoolType: SchoolType) -> String {
        SchoolConfiguration.workspaceKey(for: gradeLevel, schoolType: schoolType)
    }

    static func workspaceKey(for gradeLevel: GradeLevelSelection, in data: AppData) -> String {
        workspaceKey(for: gradeLevel, schoolType: data.profile.schoolType)
    }

    static func hasWorkspace(for gradeLevel: GradeLevelSelection, in data: AppData) -> Bool {
        let key = workspaceKey(for: gradeLevel, in: data)
        return data.savedWorkspaces.contains { $0.key == key }
    }

    static func saveCurrentWorkspace(in data: inout AppData) {
        let gradeLevel = data.profile.gradeLevel
        let key = workspaceKey(for: gradeLevel, in: data)
        let snapshot = makeSnapshot(from: data)
        if let index = data.savedWorkspaces.firstIndex(where: { $0.key == key }) {
            data.savedWorkspaces[index].snapshot = snapshot
            data.savedWorkspaces[index].savedAt = Date()
        } else {
            data.savedWorkspaces.append(
                SavedGradeWorkspace(key: key, gradeLevel: gradeLevel, snapshot: snapshot)
            )
        }
    }

    @discardableResult
    static func loadWorkspace(
        for gradeLevel: GradeLevelSelection,
        schoolType: SchoolType,
        into data: inout AppData,
        preservingGlobalFrom source: AppData
    ) -> Bool {
        let key = workspaceKey(for: gradeLevel, schoolType: schoolType)
        if !data.savedWorkspaces.contains(where: { $0.key == key }),
           let legacy = data.savedWorkspaces.first(where: {
               $0.key == SchoolConfiguration.legacyWorkspaceKey(for: gradeLevel)
           }) {
            var migrated = legacy
            migrated.key = key
            data.savedWorkspaces.append(migrated)
        }
        guard let workspace = data.savedWorkspaces.first(where: { $0.key == key }) else { return false }

        let notifications = source.notificationSettings
        let bundesland = source.profile.bundesland
        let schule = source.profile.schule
        let language = source.profile.language
        let schoolModel = source.profile.schoolModel
        let hasCompletedOnboarding = source.profile.hasCompletedOnboarding

        applySnapshot(workspace.snapshot, to: &data)

        data.notificationSettings = notifications
        data.profile.bundesland = bundesland
        data.profile.schule = schule
        data.profile.language = language
        data.profile.schoolModel = schoolModel
        data.profile.schoolType = schoolType
        data.profile.hasCompletedOnboarding = hasCompletedOnboarding
        data.profile.gradeLevel = gradeLevel
        data.profile.mode = gradeLevel.mode
        if gradeLevel.mode == .regular {
            data.profile.jahrgangsstufe = SchoolSystemConfig.jahrgangsstufeLabel(for: gradeLevel)
            data.profile.homeScoreDisplayMode = .germanGrades
        }

        return true
    }

    @discardableResult
    static func loadWorkspace(
        for gradeLevel: GradeLevelSelection,
        into data: inout AppData,
        preservingGlobalFrom source: AppData
    ) -> Bool {
        loadWorkspace(
            for: gradeLevel,
            schoolType: source.profile.schoolType,
            into: &data,
            preservingGlobalFrom: source
        )
    }

    static func archiveIdentityKey(
        gradeLevel: GradeLevelSelection,
        schoolYearLabel: String,
        schoolType: SchoolType
    ) -> String {
        SchoolConfiguration.archiveIdentityKey(
            gradeLevel: gradeLevel,
            schoolYearLabel: schoolYearLabel,
            schoolType: schoolType
        )
    }

    static func archiveIdentityKey(gradeLevel: GradeLevelSelection, schoolYearLabel: String) -> String {
        archiveIdentityKey(gradeLevel: gradeLevel, schoolYearLabel: schoolYearLabel, schoolType: .gymnasium)
    }

    static func changeKind(from current: GradeLevelSelection, to newLevel: GradeLevelSelection) -> GradeLevelChangeKind {
        if current == newLevel { return .same }
        switch (current.mode, newLevel.mode) {
        case (.regular, .regular):
            return .regularToRegular
        case (.regular, .abitur):
            return .regularToAbitur
        case (.abitur, .regular):
            return .abiturToRegular
        case (.abitur, .abitur):
            return .same
        }
    }

    static func closedArchive(
        matching gradeLevel: GradeLevelSelection,
        in archives: [ArchivedSchoolYear]
    ) -> ArchivedSchoolYear? {
        archives.first { $0.gradeLevel == gradeLevel && $0.isClosed }
    }

    static func isGradeLevelAlreadyArchived(
        _ gradeLevel: GradeLevelSelection,
        in archives: [ArchivedSchoolYear]
    ) -> Bool {
        closedArchive(matching: gradeLevel, in: archives) != nil
    }

    static func upsertArchive(
        in archives: inout [ArchivedSchoolYear],
        from data: AppData,
        markClosed: Bool
    ) -> ArchivedSchoolYear {
        let snapshot = makeSnapshot(from: data)
        let gradeLevel = data.profile.gradeLevel
        let displayTitle = displayTitle(for: gradeLevel, language: data.profile.language)
        let identityKey = archiveIdentityKey(
            gradeLevel: gradeLevel,
            schoolYearLabel: data.profile.schoolYearLabel,
            schoolType: data.profile.schoolType
        )

        if let index = archives.firstIndex(where: {
            $0.gradeLevel == gradeLevel && $0.identityKey == identityKey
        }) {
            var existing = archives[index]
            existing.snapshot = snapshot
            existing.displayTitle = displayTitle
            existing.schoolYearLabel = data.profile.schoolYearLabel
            existing.archivedAt = Date()
            if markClosed {
                existing.isClosed = true
            }
            archives[index] = existing
            archives = sortedArchives(archives)
            return existing
        }

        let archive = ArchivedSchoolYear(
            identityKey: identityKey,
            displayTitle: displayTitle,
            schoolYearLabel: data.profile.schoolYearLabel,
            gradeLevel: gradeLevel,
            isClosed: markClosed,
            snapshot: snapshot
        )
        archives.append(archive)
        archives = sortedArchives(archives)
        return archive
    }

    static func displayTitle(for gradeLevel: GradeLevelSelection, language: AppLanguage) -> String {
        gradeLevel.localizedLabel(language: language)
    }

    static func sortKey(for gradeLevel: GradeLevelSelection) -> Int {
        switch gradeLevel {
        case .regular(let grade):
            return grade
        case .abitur:
            return 100
        }
    }

    static func sortedArchives(_ archives: [ArchivedSchoolYear]) -> [ArchivedSchoolYear] {
        archives.sorted {
            if Self.sortKey(for: $0.gradeLevel) != Self.sortKey(for: $1.gradeLevel) {
                return Self.sortKey(for: $0.gradeLevel) < Self.sortKey(for: $1.gradeLevel)
            }
            return $0.archivedAt < $1.archivedAt
        }
    }

    static func canCloseSchoolYear(subjects: [Subject], grades: [Grade]) -> Bool {
        guard !subjects.isEmpty else { return false }
        return subjects.allSatisfy { subject in
            grades.contains { $0.subjectId == subject.id && $0.isConfigured }
        }
    }

    static func subjectsMissingGrades(subjects: [Subject], grades: [Grade]) -> [Subject] {
        subjects.filter { subject in
            !grades.contains { $0.subjectId == subject.id && $0.isConfigured }
        }
    }

    static func suggestedNextGradeLevel(
        after current: GradeLevelSelection,
        context: SchoolConfiguration.Context
    ) -> GradeLevelSelection {
        let options = SchoolConfiguration.gradeOptions(context: context)
        guard let index = options.firstIndex(of: current), index + 1 < options.count else {
            if context.schoolType == .gymnasium, case .regular = current {
                return options.contains(.abitur) ? .abitur : current
            }
            return current
        }
        return options[index + 1]
    }

    static func suggestedNextGradeLevel(
        after current: GradeLevelSelection,
        model: SchoolModel
    ) -> GradeLevelSelection {
        let context = SchoolConfiguration.Context(
            schoolType: .gymnasium,
            bundesland: .bayern,
            schoolModel: model,
            gradeLevel: current
        )
        return suggestedNextGradeLevel(after: current, context: context)
    }

    static func suggestedNextSchoolYearLabel(after current: String) -> String {
        let parts = current.split(separator: "/")
        guard parts.count == 2,
              let start = Int(parts[0]),
              let endSuffix = Int(parts[1]) else {
            return UserProfile.currentSchoolYearLabel()
        }
        let nextStart = start + 1
        let nextEnd = endSuffix + 1
        let endString = nextEnd < 100 ? String(format: "%02d", nextEnd) : String(nextEnd)
        return "\(nextStart)/\(endString)"
    }

    static func makeSnapshot(from data: AppData) -> SchoolYearSnapshot {
        SchoolYearSnapshot(
            profile: data.profile,
            subjects: data.subjects,
            grades: data.grades,
            events: data.events,
            gradeTypeWeights: data.gradeTypeWeights,
            defaultRegularPerformanceWeights: data.defaultRegularPerformanceWeights,
            halbjahre: data.halbjahre,
            timetable: data.timetable,
            absences: data.absences,
            currentHalbjahr: data.currentHalbjahr,
            abiExams: data.abiExams,
            realschuleFinalExams: data.realschuleFinalExams
        )
    }

    static func applySnapshot(_ snapshot: SchoolYearSnapshot, to data: inout AppData) {
        data.profile = snapshot.profile
        data.subjects = snapshot.subjects
        data.grades = snapshot.grades
        data.events = snapshot.events
        data.gradeTypeWeights = snapshot.gradeTypeWeights
        data.defaultRegularPerformanceWeights = snapshot.defaultRegularPerformanceWeights
        data.halbjahre = snapshot.halbjahre
        data.timetable = snapshot.timetable
        data.absences = snapshot.absences
        data.currentHalbjahr = snapshot.currentHalbjahr
        data.abiExams = snapshot.abiExams
        data.realschuleFinalExams = snapshot.realschuleFinalExams
    }

    static func resetCurrentYearData(in data: inout AppData, defaultTarget: Double) {
        data.subjects = []
        data.grades = []
        data.events = []
        data.absences = []
        data.timetable = .empty
        data.halbjahre = HalbjahrRecord.defaultRecords(defaultTarget: defaultTarget)
        data.currentHalbjahr = 1
        data.gradeTypeWeights = GradeType.defaultWeights
        data.defaultRegularPerformanceWeights = .default
        data.abiExams = AbiRulesProvider.defaultRegularSlots(for: AbiRulesProvider.rules(for: data.profile))
        data.realschuleFinalExams = RealschuleGraduationExamProvider.defaultSlots(for: data.profile)
    }
}
