import Foundation

enum AppDataMigration {
    static func migrate(_ data: inout AppData, from version: Int) {
        if version < 5 {
            if data.absences.isEmpty && version < 4 {
                data.absences = []
            }
            for index in data.grades.indices where data.grades[index].halbjahr == nil {
                data.grades[index].halbjahr = max(1, data.currentHalbjahr)
            }
            for index in data.subjects.indices {
                if let legacyTarget = data.subjects[index].targetPoints,
                   data.subjects[index].targetPointsByHalbjahr["1"] == nil {
                    data.subjects[index].targetPointsByHalbjahr["1"] = legacyTarget
                }
            }
        }

        if version < 6 {
            deduplicateSubjects(in: &data)
            normalizeHalbjahre(in: &data)
        }

        if version < 7 {
            if data.abiExams.isEmpty {
                data.abiExams = AbiRulesProvider.defaultRegularSlots(
                    for: AbiRulesProvider.rules(for: data.profile)
                )
            }
        }

        if version < 8 {
            migrateAbiExamsToV8(in: &data)
        }

        if version < 9 {
            ensureAbiFormats(in: &data)
        }

        if version < 10 {
            stripNonRegularAbiExams(in: &data)
        }

        if version < 11 {
            migrateCourseTypeToSubjectLevel(in: &data)
        }

        if version < 12 {
            migrateProfileToSchoolMode(in: &data)
        }

        if version < 13 {
            migrateSubjectPerformanceWeights(in: &data)
        }

        if version < 14 {
            migrateRegularSubjectTypesAndWeights(in: &data)
        }

        if version < 15 {
            migratePerformanceWeightsToMultipliers(in: &data)
        }

        if version < 16 {
            if data.defaultRegularPerformanceWeights.referat != 0
                || !data.defaultRegularPerformanceWeights.isValid {
                data.defaultRegularPerformanceWeights = .default
            }
        }

        if version < 17 {
            data.activeYearWorkspace = nil
            data.viewingArchivedYearId = nil
            data.needsNewYearSetup = false
            data.pendingSetupGradeLevel = nil
        }

        if version < 18 {
            data.savedWorkspaces = []
            data.pendingSetupKind = nil
            if !data.needsNewYearSetup && data.viewingArchivedYearId == nil {
                SchoolYearManager.saveCurrentWorkspace(in: &data)
            }
            for archive in data.archivedSchoolYears {
                let key = SchoolYearManager.workspaceKey(for: archive.gradeLevel, schoolType: .gymnasium)
                if !data.savedWorkspaces.contains(where: { $0.key == key }) {
                    data.savedWorkspaces.append(
                        SavedGradeWorkspace(
                            key: key,
                            gradeLevel: archive.gradeLevel,
                            snapshot: archive.snapshot
                        )
                    )
                }
            }
        }

        if version < 19 {
            migrateSubjectColors(in: &data)
        }

        if version < 20 {
            migrateTimetableColors(in: &data)
        }

        if version < 21 {
            migrateSchoolTypeWorkspaces(in: &data)
        }

        if version < 22 {
            if data.profile.schoolType == .realschule, data.realschuleFinalExams.isEmpty {
                let config = RealschuleGraduationExamProvider.resolve(profile: data.profile)
                data.realschuleFinalExams = RealschuleGraduationExamProvider.defaultSlots(for: config)
            }
        }

        data.dataVersion = AppData.currentVersion
    }

    private static func migrateSchoolTypeWorkspaces(in data: inout AppData) {
        data.profile.schoolType = .gymnasium
        for index in data.savedWorkspaces.indices {
            let gradeLevel = data.savedWorkspaces[index].gradeLevel
            let legacyKey = data.savedWorkspaces[index].key
            let expected = SchoolConfiguration.workspaceKey(for: gradeLevel, schoolType: .gymnasium)
            if legacyKey == SchoolConfiguration.legacyWorkspaceKey(for: gradeLevel) {
                data.savedWorkspaces[index].key = expected
            }
        }
        for index in data.archivedSchoolYears.indices {
            let archive = data.archivedSchoolYears[index]
            data.archivedSchoolYears[index].identityKey = SchoolYearManager.archiveIdentityKey(
                gradeLevel: archive.gradeLevel,
                schoolYearLabel: archive.schoolYearLabel,
                schoolType: .gymnasium
            )
        }
    }

    private static func migrateTimetableColors(in data: inout AppData) {
        var usedTimetableColors = Set<String>()
        for index in data.subjects.indices {
            let currentColor = Subject.normalizedColorHex(data.subjects[index].colorHex)
            if data.subjects[index].timetableColorHex == nil,
               SubjectColorPalette.isPaletteColor(data.subjects[index].colorHex) {
                data.subjects[index].timetableColorHex = data.subjects[index].colorHex
                usedTimetableColors.insert(currentColor)
                data.subjects[index].colorHex = Subject.legacyColorHex(for: data.subjects[index].id)
                continue
            }

            if data.subjects[index].timetableColorHex == nil {
                let preferred = Subject.preferredTimetableColorHex(
                    among: data.subjects,
                    excluding: data.subjects[index].id
                )
                data.subjects[index].timetableColorHex = preferred
                usedTimetableColors.insert(Subject.normalizedColorHex(preferred))
            } else if let timetableColorHex = data.subjects[index].timetableColorHex {
                usedTimetableColors.insert(Subject.normalizedColorHex(timetableColorHex))
            }
        }
    }

    private static func migrateSubjectColors(in data: inout AppData) {
        var used = Set<String>()
        for index in data.subjects.indices {
            let current = Subject.normalizedColorHex(data.subjects[index].colorHex)
            let isPreset = SubjectColorPalette.isPaletteColor(data.subjects[index].colorHex)
            if isPreset && !used.contains(current) {
                used.insert(current)
                continue
            }

            let preferred = Subject.preferredTimetableColorHex(
                among: data.subjects,
                excluding: data.subjects[index].id
            )
            data.subjects[index].colorHex = preferred
            used.insert(Subject.normalizedColorHex(preferred))
        }
    }

    private static func migratePerformanceWeightsToMultipliers(in data: inout AppData) {
        for index in data.subjects.indices {
            var weights = data.subjects[index].performanceWeights
            if weights.schulaufgabe > 6 || weights.kleinerTest > 6 {
                let total = max(weights.schulaufgabe + weights.kleinerTest, 1)
                let ratio = weights.schulaufgabe / total
                if ratio >= 0.55 {
                    weights.schulaufgabe = 2
                    weights.kleinerTest = 1
                } else if ratio >= 0.45 {
                    weights.schulaufgabe = 1
                    weights.kleinerTest = 1
                } else {
                    weights.schulaufgabe = 1
                    weights.kleinerTest = 2
                }
            }
            weights.referat = 0
            weights.schulaufgabe = SubjectPerformanceWeights.schulaufgabeOptions.min(by: {
                abs($0 - weights.schulaufgabe) < abs($1 - weights.schulaufgabe)
            }) ?? 2
            weights.kleinerTest = SubjectPerformanceWeights.kleinerTestOptions.min(by: {
                abs($0 - weights.kleinerTest) < abs($1 - weights.kleinerTest)
            }) ?? 1
            data.subjects[index].performanceWeights = weights
        }
    }

    private static func migrateRegularSubjectTypesAndWeights(in data: inout AppData) {
        for index in data.subjects.indices {
            var weights = data.subjects[index].performanceWeights
            if weights.referat > 0 {
                weights.kleinerTest += weights.referat
                weights.referat = 0
            }
            if !weights.isValid {
                weights = .default
            } else {
                weights.kleinerTest = max(0, 100 - weights.schulaufgabe)
            }
            data.subjects[index].performanceWeights = weights
        }
    }

    private static func migrateSubjectPerformanceWeights(in data: inout AppData) {
        for index in data.subjects.indices {
            if !data.subjects[index].performanceWeights.isValid {
                data.subjects[index].performanceWeights = .default
            }
        }
    }

    private static func migrateProfileToSchoolMode(in data: inout AppData) {
        if data.profile.hasCompletedOnboarding {
            data.profile.mode = .abitur
            data.profile.gradeLevel = .abitur
            data.profile.schoolModel = SchoolSystemConfig.defaultModel(for: data.profile.bundesland)
        }
    }

    private static func migrateCourseTypeToSubjectLevel(in data: inout AppData) {
        for index in data.subjects.indices {
            if data.subjects[index].courseTypeByHalbjahr.values.contains(.lk) {
                data.subjects[index].courseType = .lk
            }
            let resolved = data.subjects[index].courseType
            for term in 1...4 {
                data.subjects[index].courseTypeByHalbjahr["\(term)"] = resolved
            }
        }
    }

    private static func stripNonRegularAbiExams(in data: inout AppData) {
        let rules = AbiRulesProvider.rules(for: data.profile)
        var preserved: [String: AbiExamSlot] = [:]
        for slot in data.abiExams where slot.category == .regularExam {
            preserved[slot.id] = slot
        }

        data.abiExams = AbiRulesProvider.defaultRegularSlots(for: rules).map { template in
            if var existing = preserved[template.id] {
                existing.category = .regularExam
                if existing.format == nil {
                    existing.format = template.format
                }
                return existing
            }
            return template
        }
    }

    private static func ensureAbiFormats(in data: inout AppData) {
        let rules = AbiRulesProvider.rules(for: data.profile)
        for index in data.abiExams.indices where data.abiExams[index].category == .regularExam {
            if data.abiExams[index].format == nil,
               let template = AbiRulesProvider.templateSlot(id: data.abiExams[index].id, rules: rules) {
                data.abiExams[index].format = template.format
            }
        }
    }

    private static func migrateAbiExamsToV8(in data: inout AppData) {
        let rules = AbiRulesProvider.rules(for: data.profile)
        var preserved: [String: AbiExamSlot] = [:]
        for slot in data.abiExams {
            preserved[slot.id] = slot
        }

        var migrated: [AbiExamSlot] = []
        for template in AbiRulesProvider.defaultRegularSlots(for: rules) {
            if var existing = preserved[template.id] {
                existing.category = .regularExam
                if existing.format == nil {
                    existing.format = template.format
                }
                migrated.append(existing)
            } else if let legacy = preserved.values.first(where: { $0.id == template.id || $0.id.hasSuffix("-\(template.id.split(separator: "-").last ?? "")") }) {
                var copy = legacy
                copy.id = template.id
                copy.category = .regularExam
                if copy.format == nil {
                    copy.format = template.format
                }
                migrated.append(copy)
            } else {
                migrated.append(template)
            }
        }

        let supplementary = data.abiExams.filter { !$0.category.isRegular }
        migrated.append(contentsOf: supplementary)

        for special in AbiRulesProvider.defaultMandatorySpecialSlots(for: rules) {
            if !migrated.contains(where: { $0.id == special.id }) {
                if let existing = preserved[special.id] {
                    migrated.append(existing)
                } else {
                    migrated.append(special)
                }
            }
        }

        data.abiExams = migrated
    }

    /// Fasst doppelte Fächer (gleicher Name) zu einem Eintrag zusammen und ordnet Noten neu zu.
    static func deduplicateSubjects(in data: inout AppData) {
        var canonicalIdByName: [String: UUID] = [:]
        var duplicateIds: Set<UUID> = []
        var idRemap: [UUID: UUID] = [:]

        for subject in data.subjects {
            let key = normalizedSubjectName(subject.name)
            if let canonicalId = canonicalIdByName[key] {
                duplicateIds.insert(subject.id)
                idRemap[subject.id] = canonicalId
                mergeSubjectMetadata(from: subject, intoCanonicalId: canonicalId, in: &data)
            } else {
                canonicalIdByName[key] = subject.id
            }
        }

        guard !duplicateIds.isEmpty else { return }

        for index in data.grades.indices {
            if let canonicalId = idRemap[data.grades[index].subjectId] {
                data.grades[index].subjectId = canonicalId
            }
        }

        for index in data.events.indices {
            if let subjectId = data.events[index].subjectId,
               let canonicalId = idRemap[subjectId] {
                data.events[index].subjectId = canonicalId
            }
        }

        for index in data.timetable.assignments.indices {
            if let subjectId = data.timetable.assignments[index].subjectId,
               let canonicalId = idRemap[subjectId] {
                data.timetable.assignments[index].subjectId = canonicalId
            }
        }

        data.subjects.removeAll { duplicateIds.contains($0.id) }
    }

    static func normalizeHalbjahre(in data: inout AppData) {
        ensureHalbjahreStructure(in: &data)
        for index in data.halbjahre.indices {
            data.halbjahre[index].isCompleted = false
            data.halbjahre[index].achievedPoints = nil
        }
    }

    /// Stellt sicher, dass genau vier Halbjahre (1–4) vorhanden sind, ohne bestehende Daten zu löschen.
    static func ensureHalbjahreStructure(in data: inout AppData) {
        let defaultTarget = data.profile.targetPoints
        var recordsById: [Int: HalbjahrRecord] = [:]

        for record in data.halbjahre where (1...4).contains(record.id) {
            if recordsById[record.id] == nil {
                recordsById[record.id] = record
            }
        }

        data.halbjahre = (1...4).map { id in
            recordsById[id] ?? HalbjahrRecord(
                id: id,
                targetPoints: defaultTarget,
                achievedPoints: nil,
                isCompleted: false
            )
        }
        data.currentHalbjahr = min(max(data.currentHalbjahr, 1), 4)
    }

    private static func normalizedSubjectName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func mergeSubjectMetadata(from duplicate: Subject, intoCanonicalId canonicalId: UUID, in data: inout AppData) {
        guard let index = data.subjects.firstIndex(where: { $0.id == canonicalId }) else { return }
        for (key, value) in duplicate.targetPointsByHalbjahr where data.subjects[index].targetPointsByHalbjahr[key] == nil {
            data.subjects[index].targetPointsByHalbjahr[key] = value
        }
        if data.subjects[index].targetPoints == nil, let legacy = duplicate.targetPoints {
            data.subjects[index].targetPoints = legacy
        }
        if data.subjects[index].plannedPerformances.isEmpty {
            data.subjects[index].plannedPerformances = duplicate.plannedPerformances
        }
    }
}
