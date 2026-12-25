import Foundation

/// Merges two `AppData` snapshots for multi-device sync (per-entity, newer timestamp wins).
enum AppDataMerger {
    static func merge(local: AppData, remote: AppData) -> AppData {
        var merged = local

        merged.subjects = mergeByUUID(local.subjects, remote.subjects) { $0.mergeTimestamp }
        merged.grades = mergeByUUID(local.grades, remote.grades) { $0.mergeTimestamp }
        merged.events = mergeByUUID(local.events, remote.events) { $0.mergeTimestamp }
        merged.absences = mergeByUUID(local.absences, remote.absences) { $0.mergeTimestamp }
        merged.abiExams = mergeByStringId(local.abiExams, remote.abiExams, id: \.id) { $0.mergeTimestamp }
        merged.realschuleFinalExams = mergeByStringId(
            local.realschuleFinalExams,
            remote.realschuleFinalExams,
            id: \.id
        ) { $0.mergeTimestamp }
        merged.archivedSchoolYears = mergeByUUID(local.archivedSchoolYears, remote.archivedSchoolYears) {
            $0.archivedAt
        }
        merged.savedWorkspaces = mergeByStringId(local.savedWorkspaces, remote.savedWorkspaces, id: \.key) {
            $0.savedAt
        }

        merged.profile = mergeProfile(local: local.profile, remote: remote.profile)
        merged.timetable = mergeTimetable(local: local, remote: remote)
        merged.notificationSettings = mergeScalar(
            local: local.notificationSettings,
            remote: remote.notificationSettings,
            localAt: local.cloudMeta.notificationSettingsUpdatedAt,
            remoteAt: remote.cloudMeta.notificationSettingsUpdatedAt
        )
        merged.gradeTypeWeights = mergeScalar(
            local: local.gradeTypeWeights,
            remote: remote.gradeTypeWeights,
            localAt: local.cloudMeta.gradeTypeWeightsUpdatedAt,
            remoteAt: remote.cloudMeta.gradeTypeWeightsUpdatedAt
        )
        merged.defaultRegularPerformanceWeights = mergeScalar(
            local: local.defaultRegularPerformanceWeights,
            remote: remote.defaultRegularPerformanceWeights,
            localAt: local.cloudMeta.defaultRegularPerformanceWeightsUpdatedAt,
            remoteAt: remote.cloudMeta.defaultRegularPerformanceWeightsUpdatedAt
        )
        merged.halbjahre = mergeScalar(
            local: local.halbjahre,
            remote: remote.halbjahre,
            localAt: local.cloudMeta.halbjahreUpdatedAt,
            remoteAt: remote.cloudMeta.halbjahreUpdatedAt
        )
        merged.currentHalbjahr = mergeScalar(
            local: local.currentHalbjahr,
            remote: remote.currentHalbjahr,
            localAt: local.cloudMeta.currentHalbjahrUpdatedAt,
            remoteAt: remote.cloudMeta.currentHalbjahrUpdatedAt
        )
        merged.activeYearWorkspace = mergeOptional(
            local: local.activeYearWorkspace,
            remote: remote.activeYearWorkspace,
            localAt: local.cloudMeta.activeYearWorkspaceUpdatedAt,
            remoteAt: remote.cloudMeta.activeYearWorkspaceUpdatedAt
        )
        merged.cloudMeta = mergeCloudMeta(local: local.cloudMeta, remote: remote.cloudMeta)

        if remote.needsNewYearSetup == false {
            merged.needsNewYearSetup = false
        }
        merged.pendingSetupGradeLevel = local.pendingSetupGradeLevel ?? remote.pendingSetupGradeLevel
        merged.pendingSetupKind = local.pendingSetupKind ?? remote.pendingSetupKind
        merged.viewingArchivedYearId = local.viewingArchivedYearId ?? remote.viewingArchivedYearId

        return merged
    }

    /// Drops subjects that were already on this device when the signed-in account
    /// already has the same name. The larger side is the account that owns the data:
    /// the iPad keeps its Mathe, the phone drops the old Mathe.
    static func removingPreviousAccountDuplicates(
        account: AppData,
        deviceSubjectIds: Set<UUID>
    ) -> AppData {
        let onDevice = account.subjects.filter { deviceSubjectIds.contains($0.id) }
        let fromOtherDevice = account.subjects.filter { !deviceSubjectIds.contains($0.id) }
        guard !onDevice.isEmpty, !fromOtherDevice.isEmpty else { return account }

        let deviceNames = Set(onDevice.map { Subject.normalizedName($0.name) })
        let otherNames = Set(fromOtherDevice.map { Subject.normalizedName($0.name) })
        let sharedNames = deviceNames.intersection(otherNames)
        guard !sharedNames.isEmpty else { return account }

        let keepDeviceSide = shouldKeepDeviceSide(onDevice: onDevice, fromOtherDevice: fromOtherDevice, account: account)
        let dropSource = keepDeviceSide ? fromOtherDevice : onDevice
        let dropIds = Set(dropSource.filter { sharedNames.contains(Subject.normalizedName($0.name)) }.map(\.id))
        guard !dropIds.isEmpty else { return account }
        return removingSubjects(dropIds, from: account)
    }

    private static func shouldKeepDeviceSide(
        onDevice: [Subject],
        fromOtherDevice: [Subject],
        account: AppData
    ) -> Bool {
        if onDevice.count != fromOtherDevice.count {
            return onDevice.count > fromOtherDevice.count
        }
        let deviceGrades = account.grades.filter { grade in onDevice.contains { $0.id == grade.subjectId } }.count
        let otherGrades = account.grades.filter { grade in fromOtherDevice.contains { $0.id == grade.subjectId } }.count
        if deviceGrades != otherGrades {
            return deviceGrades > otherGrades
        }
        let deviceStamp = onDevice.map { $0.syncUpdatedAt ?? .distantPast }.max() ?? .distantPast
        let otherStamp = fromOtherDevice.map { $0.syncUpdatedAt ?? .distantPast }.max() ?? .distantPast
        return deviceStamp >= otherStamp
    }

    private static func removingSubjects(_ dropIds: Set<UUID>, from account: AppData) -> AppData {
        let droppedNames = Dictionary(
            uniqueKeysWithValues: account.subjects
                .filter { dropIds.contains($0.id) }
                .map { ($0.id, Subject.normalizedName($0.name)) }
        )
        var cleaned = account
        cleaned.subjects = account.subjects.filter { !dropIds.contains($0.id) }
        cleaned.grades = account.grades.filter { !dropIds.contains($0.subjectId) }
        cleaned.events = account.events.filter { event in
            guard let subjectId = event.subjectId else { return true }
            return !dropIds.contains(subjectId)
        }
        cleaned.timetable.assignments = account.timetable.assignments.map { assignment in
            guard let subjectId = assignment.subjectId, dropIds.contains(subjectId) else { return assignment }
            var cleared = assignment
            cleared.subjectId = nil
            return cleared
        }
        cleaned.timetable.defaultRoomBySubjectId = account.timetable.defaultRoomBySubjectId.filter { key, _ in
            guard let id = UUID(uuidString: key) else { return true }
            return !dropIds.contains(id)
        }
        let keeperByName = Dictionary(grouping: cleaned.subjects, by: { Subject.normalizedName($0.name) })
        cleaned.abiExams = account.abiExams.map { slot in
            retarget(slot, dropIds: dropIds, droppedNames: droppedNames, keeperByName: keeperByName)
        }
        cleaned.realschuleFinalExams = account.realschuleFinalExams.map { slot in
            retarget(slot, dropIds: dropIds, droppedNames: droppedNames, keeperByName: keeperByName)
        }
        return cleaned
    }

    private static func retarget(
        _ slot: AbiExamSlot,
        dropIds: Set<UUID>,
        droppedNames: [UUID: String],
        keeperByName: [String: [Subject]]
    ) -> AbiExamSlot {
        guard let subjectId = slot.subjectId, dropIds.contains(subjectId) else { return slot }
        var updated = slot
        updated.subjectId = soleKeeperId(for: droppedNames[subjectId], keeperByName: keeperByName)
        return updated
    }

    private static func retarget(
        _ slot: RealschuleFinalExamSlot,
        dropIds: Set<UUID>,
        droppedNames: [UUID: String],
        keeperByName: [String: [Subject]]
    ) -> RealschuleFinalExamSlot {
        guard let subjectId = slot.subjectId, dropIds.contains(subjectId) else { return slot }
        var updated = slot
        updated.subjectId = soleKeeperId(for: droppedNames[subjectId], keeperByName: keeperByName)
        return updated
    }

    private static func soleKeeperId(for name: String?, keeperByName: [String: [Subject]]) -> UUID? {
        guard let name, let keepers = keeperByName[name], keepers.count == 1 else { return nil }
        return keepers[0].id
    }

    private static func mergeProfile(local: UserProfile, remote: UserProfile) -> UserProfile {
        let localAt = local.syncUpdatedAt ?? .distantPast
        let remoteAt = remote.syncUpdatedAt ?? .distantPast
        return remoteAt > localAt ? remote : local
    }

    private static func mergeTimetable(local: AppData, remote: AppData) -> TimetableData {
        let localAt = local.cloudMeta.timetableUpdatedAt ?? .distantPast
        let remoteAt = remote.cloudMeta.timetableUpdatedAt ?? .distantPast
        return remoteAt > localAt ? remote.timetable : local.timetable
    }

    private static func mergeCloudMeta(local: AppDataCloudMeta, remote: AppDataCloudMeta) -> AppDataCloudMeta {
        var meta = local
        if (remote.timetableUpdatedAt ?? .distantPast) > (local.timetableUpdatedAt ?? .distantPast) {
            meta.timetableUpdatedAt = remote.timetableUpdatedAt
        }
        if (remote.notificationSettingsUpdatedAt ?? .distantPast) > (local.notificationSettingsUpdatedAt ?? .distantPast) {
            meta.notificationSettingsUpdatedAt = remote.notificationSettingsUpdatedAt
        }
        return meta
    }

    private static func mergeByUUID<T: Identifiable & Equatable>(
        _ local: [T],
        _ remote: [T],
        timestamp: (T) -> Date
    ) -> [T] where T.ID == UUID {
        var byId = Dictionary(uniqueKeysWithValues: local.map { ($0.id, $0) })
        for item in remote {
            if let existing = byId[item.id] {
                byId[item.id] = timestamp(item) >= timestamp(existing) ? item : existing
            } else {
                byId[item.id] = item
            }
        }
        var orderedIDs = local.map(\.id)
        for id in remote.map(\.id) where !orderedIDs.contains(id) {
            orderedIDs.append(id)
        }
        return orderedIDs.compactMap { byId[$0] }
    }

    private static func mergeByStringId<T: Equatable>(
        _ local: [T],
        _ remote: [T],
        id: KeyPath<T, String>,
        timestamp: (T) -> Date
    ) -> [T] {
        var byId = Dictionary(uniqueKeysWithValues: local.map { ($0[keyPath: id], $0) })
        for item in remote {
            let key = item[keyPath: id]
            if let existing = byId[key] {
                byId[key] = timestamp(item) >= timestamp(existing) ? item : existing
            } else {
                byId[key] = item
            }
        }
        var order = local.map { $0[keyPath: id] }
        for key in remote.map({ $0[keyPath: id] }) where !order.contains(key) {
            order.append(key)
        }
        return order.compactMap { byId[$0] }
    }

    private static func mergeScalar<T: Equatable>(
        local: T,
        remote: T,
        localAt: Date?,
        remoteAt: Date?
    ) -> T {
        let l = localAt ?? .distantPast
        let r = remoteAt ?? .distantPast
        return r > l ? remote : local
    }

    private static func mergeOptional<T: Equatable>(
        local: T?,
        remote: T?,
        localAt: Date?,
        remoteAt: Date?
    ) -> T? {
        let l = localAt ?? .distantPast
        let r = remoteAt ?? .distantPast
        if r > l { return remote ?? local }
        return local ?? remote
    }
}

struct AppDataCloudMeta: Codable, Equatable {
    var timetableUpdatedAt: Date?
    var notificationSettingsUpdatedAt: Date?
    var gradeTypeWeightsUpdatedAt: Date?
    var defaultRegularPerformanceWeightsUpdatedAt: Date?
    var halbjahreUpdatedAt: Date?
    var currentHalbjahrUpdatedAt: Date?
    var activeYearWorkspaceUpdatedAt: Date?
}

extension Subject {
    var mergeTimestamp: Date { syncUpdatedAt ?? .distantPast }
}

extension CalendarEvent {
    var mergeTimestamp: Date { syncUpdatedAt ?? date }
}

extension AbsenceRecord {
    var mergeTimestamp: Date { syncUpdatedAt ?? date }
}

extension AbiExamSlot {
    var mergeTimestamp: Date { syncUpdatedAt ?? .distantPast }
}

extension RealschuleFinalExamSlot {
    var mergeTimestamp: Date { syncUpdatedAt ?? .distantPast }
}
