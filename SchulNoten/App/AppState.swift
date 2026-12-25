import Foundation
import SwiftUI

@MainActor
@Observable
final class AppState {
    var data: AppData
    var isLoadingArchivedYear = false

    init(data: AppData? = nil) {
        self.data = data ?? DataStore.shared.load()
    }

    func finishLaunchSetup() {
        var needsPersist = false

        if syncSchoolYearLabel(persistChanges: false) {
            needsPersist = true
        }
        if normalizeEventColors(persistChanges: false) {
            needsPersist = true
        }

        let beforeHalbjahre = data.halbjahre
        AppDataMigration.ensureHalbjahreStructure(in: &data)
        if data.halbjahre != beforeHalbjahre {
            needsPersist = true
        }

        let beforeAbiExams = data.abiExams
        ensureAbiExamStructure()
        if data.abiExams != beforeAbiExams {
            needsPersist = true
        }

        let beforeFinalExams = data.realschuleFinalExams
        ensureRealschuleExamStructure()
        if data.realschuleFinalExams != beforeFinalExams {
            needsPersist = true
        }

        if needsPersist {
            persist()
        } else {
            WidgetDataStore.update(from: self)
        }
    }

    // MARK: - Computed

    var profile: UserProfile {
        get { data.profile }
        set {
            var updated = newValue
            updated.syncUpdatedAt = Date()
            data.profile = updated
            persist()
        }
    }

    var isAbiturMode: Bool { profile.isAbiturMode }
    var isRealschule: Bool { profile.isRealschule }
    var schoolContext: SchoolConfiguration.Context { profile.schoolContext }
    var showsRealschuleFinalExamsTab: Bool {
        SchoolConfiguration.showsFinalExamsTab(context: schoolContext, schoolYearLabel: profile.schoolYearLabel)
    }

    var isSchoolTypeSwitchFlow: Bool {
        data.pendingSetupKind == .schoolTypeSwitch
    }
    var gradingScale: GradingScale { profile.gradingScale }

    private func clampTarget(_ value: Double) -> Double {
        gradingScale.clamp(value)
    }

    private func clampGradePoints(_ points: Int?) -> Int? {
        guard let points else { return nil }
        return gradingScale.clampInt(points)
    }

    var overallAverage: Double? {
        GradeCalculator.overallAverage(
            subjects: subjectsIncludedInOverall(for: data.currentHalbjahr),
            grades: data.grades,
            weights: data.gradeTypeWeights,
            halbjahr: data.currentHalbjahr,
            mode: profile.mode,
            profile: profile
        )
    }

    /// Gesamtschnitt für die Home-Anzeige (Abitur: aus gerundeten Fachpunkten).
    var homeOverallAverage: Double? {
        if isAbiturMode {
            return GradeCalculator.homeAbiturOverallAverage(
                subjects: subjectsIncludedInOverall(for: data.currentHalbjahr),
                grades: data.grades,
                halbjahr: data.currentHalbjahr,
                mode: profile.mode,
                profile: profile
            )
        }
        return overallAverage
    }

    func homeOverallAverage(for halbjahr: Int) -> Double? {
        if isAbiturMode {
            return GradeCalculator.homeAbiturOverallAverage(
                subjects: subjectsIncludedInOverall(for: halbjahr),
                grades: data.grades,
                halbjahr: halbjahr,
                mode: profile.mode,
                profile: profile
            )
        }
        return overallAverage(for: halbjahr)
    }

    func subjectsIncludedInOverall(for halbjahr: Int) -> [Subject] {
        if isAbiturMode {
            return data.subjects.filter { $0.isEffectivelyIncludedInOverall(for: halbjahr) }
        }
        return data.subjects
    }

    func isSubjectIncluded(_ subject: Subject, halbjahr: Int? = nil) -> Bool {
        subject.isIncludedInOverall(for: halbjahr ?? data.currentHalbjahr)
    }

    func isSubjectEffectivelyIncluded(_ subject: Subject, halbjahr: Int? = nil) -> Bool {
        subject.isEffectivelyIncludedInOverall(for: halbjahr ?? data.currentHalbjahr)
    }

    func subjectCourseType(_ subject: Subject, halbjahr: Int? = nil) -> CourseType {
        subject.courseType(for: halbjahr ?? data.currentHalbjahr)
    }

    func toggleSubjectInclusion(_ subject: Subject) {
        guard let index = data.subjects.firstIndex(where: { $0.id == subject.id }) else { return }
        let halbjahr = data.currentHalbjahr
        guard data.subjects[index].courseType(for: halbjahr) == .gk else { return }
        let current = data.subjects[index].isIncludedInOverall(for: halbjahr)
        data.subjects[index].setIncludedInOverall(!current, for: halbjahr)
        persist()
    }

    func setSubjectCourseType(_ type: CourseType, for subjectId: UUID, halbjahr: Int? = nil) {
        guard let index = data.subjects.firstIndex(where: { $0.id == subjectId }) else { return }
        let term = halbjahr ?? data.currentHalbjahr
        data.subjects[index].setCourseType(type, for: term)
        if type == .lk {
            for halbjahrIndex in 1...4 {
                data.subjects[index].setIncludedInOverall(true, for: halbjahrIndex)
            }
        }
        persist()
    }

    var upcomingEventsList: [CalendarEvent] {
        Array(sidebarEventsList.prefix(4))
    }

    var sidebarEventsList: [CalendarEvent] {
        upcomingEvents
    }

    var homeUpcomingEvents: [CalendarEvent] {
        upcomingEvents
    }

    var activeHalbjahrRecord: HalbjahrRecord? {
        data.halbjahre.first { $0.id == data.currentHalbjahr }
    }

    var currentHalbjahrTitle: String {
        activeHalbjahrRecord?.title ?? LocalizationCatalog.localized(
            "halbjahr.fallbackTitle",
            language: profile.language,
            [data.currentHalbjahr]
        )
    }

    func subjectTarget(for subject: Subject, halbjahr: Int? = nil) -> Double {
        let term = halbjahr ?? data.currentHalbjahr
        let fallback = profile.targetPoints
        return subject.target(for: term, fallback: fallback)
    }

    func computedOverallTarget(for halbjahr: Int? = nil) -> Double {
        let term = halbjahr ?? data.currentHalbjahr
        let included = subjectsIncludedInOverall(for: term)
        guard !included.isEmpty else { return profile.targetPoints }
        let targets = included.map { subjectTarget(for: $0, halbjahr: term) }
        return targets.reduce(0, +) / Double(targets.count)
    }

    func computedOverallTarget(
        for halbjahr: Int,
        replacingSubjectTarget subjectId: UUID,
        with newTarget: Double
    ) -> Double {
        let included = subjectsIncludedInOverall(for: halbjahr)
        guard !included.isEmpty else { return profile.targetPoints }
        let targets = included.map { subject in
            subject.id == subjectId ? newTarget : subjectTarget(for: subject, halbjahr: halbjahr)
        }
        return targets.reduce(0, +) / Double(targets.count)
    }

    func isSubjectGoalReachable(_ subject: Subject) -> Bool {
        let advice = GradeCalculator.subjectGoalAdvice(
            subject: subject,
            grades: data.grades,
            halbjahr: data.currentHalbjahr,
            target: subjectTarget(for: subject),
            mode: profile.mode,
            profile: profile
        )
        return !(advice.shouldShowWarning && advice.isUnreachable)
    }

    func overallAverage(for halbjahr: Int) -> Double? {
        GradeCalculator.overallAverage(
            subjects: subjectsIncludedInOverall(for: halbjahr),
            grades: data.grades,
            weights: data.gradeTypeWeights,
            halbjahr: halbjahr,
            mode: profile.mode,
            profile: profile
        )
    }

    func formatHomeSubjectDisplay(_ value: Double) -> String {
        if isAbiturMode {
            return GradeCalculator.formatHomeAbiturSubjectPointsDisplay(value)
        }
        return gradingScale.formatGradeAverage(gradingScale.displayGradeForHome(value))
    }

    func formatHomeYearAverageDisplay(_ value: Double) -> String {
        if isAbiturMode {
            return GradeCalculator.formatHomeOverallSchnittDisplay(value, mode: profile.homeScoreDisplayMode)
        }
        return gradingScale.formatYearAverage(value)
    }

    /// Halbjahr-Chips und vergleichbare Schnitt-Anzeigen (nicht einzelne Fächer).
    func formatHomeSchnittDisplay(_ value: Double) -> String {
        if isAbiturMode {
            return GradeCalculator.formatHomeOverallSchnittDisplay(value, mode: profile.homeScoreDisplayMode)
        }
        return formatHomeSubjectDisplay(value)
    }

    func formatHomeTargetDisplay(_ value: Double) -> String {
        if isAbiturMode {
            return GradeCalculator.formatHomeTargetSchnittDisplay(value, mode: profile.homeScoreDisplayMode)
        }
        return gradingScale.formatGradeAverage(value)
    }

    var homeScoreDisplayMode: ScoreDisplayMode {
        get { profile.homeScoreDisplayMode }
        set {
            profile.homeScoreDisplayMode = newValue
            persist()
        }
    }

    func toggleHomeScoreDisplayMode() {
        homeScoreDisplayMode = homeScoreDisplayMode == .points ? .germanGrades : .points
    }

    func setCurrentHalbjahr(_ id: Int) {
        guard (1...4).contains(id) else { return }
        data.currentHalbjahr = id
        persist()
    }

    var canEditCurrentGoal: Bool { false }

    func setHalbjahrGoal(_ value: Double, for halbjahr: Int) {
        guard let index = data.halbjahre.firstIndex(where: { $0.id == halbjahr }) else { return }
        let clamped = clampTarget(value)
        data.halbjahre[index].targetPoints = clamped
        if halbjahr == data.currentHalbjahr {
            profile.targetPoints = clamped
        }
        persist()
    }

    var schoolYearInfo: SchoolYearInfo {
        SchoolYearService.schoolYearInfo(
            bundesland: profile.bundesland,
            schoolYearLabel: profile.schoolYearLabel
        )
    }

    var upcomingEvents: [CalendarEvent] {
        data.events
            .filter { $0.date >= Calendar.current.startOfDay(for: Date()) }
            .sorted { $0.date < $1.date }
    }

    var nextEvent: CalendarEvent? {
        upcomingEvents.first
    }

    var language: AppLanguage { profile.language }

    var currentGradeLevelLabel: String {
        profile.gradeLevel.localizedLabel(language: language)
    }

    var overviewHeaderLabel: String {
        if isAbiturMode {
            return currentHalbjahrTitle
        }
        return currentGradeLevelLabel
    }

    func loc(_ key: String) -> String {
        LocalizationCatalog.localized(key, language: language)
    }

    func loc(_ key: String, _ arguments: CVarArg...) -> String {
        LocalizationCatalog.localized(key, language: language, arguments)
    }

    func nextEventLabel(for event: CalendarEvent) -> String {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let eventDay = cal.startOfDay(for: event.date)
        let days = cal.dateComponents([.day], from: today, to: eventDay).day ?? 0
        if days <= 0 {
            return loc("events.today")
        }
        if days == 1 {
            return loc("events.oneDay")
        }
        return loc("events.days", days)
    }

    func isEventPast(_ event: CalendarEvent) -> Bool {
        event.date < Calendar.current.startOfDay(for: Date())
    }

    func updateTargetPoints(_ value: Double) {
        let clamped = clampTarget(value)
        profile.targetPoints = clamped
        if let index = data.halbjahre.firstIndex(where: { $0.id == data.currentHalbjahr }) {
            data.halbjahre[index].targetPoints = clamped
        }
        persist()
    }

    func updateBundesland(_ bundesland: Bundesland) {
        data.profile.bundesland = bundesland
        data.profile.schoolYearLabel = UserProfile.currentSchoolYearLabel()
        ensureAbiExamStructure()
        ensureRealschuleExamStructure()
        persist()
    }

    func updateSchool(_ schule: String) {
        data.profile.schule = schule.trimmingCharacters(in: .whitespacesAndNewlines)
        persist()
    }

    @discardableResult
    func normalizeEventColors(persistChanges: Bool = true) -> Bool {
        var changed = false
        for index in data.events.indices {
            let expected = data.events[index].kind.defaultColor
            if data.events[index].colorHex != expected {
                data.events[index].colorHex = expected
                changed = true
            }
        }
        if changed, persistChanges { persist() }
        return changed
    }

    func updateProfileSettings(bundesland: Bundesland, targetPoints: Double) {
        let clamped = clampTarget(targetPoints)
        data.profile.bundesland = bundesland
        data.profile.targetPoints = clamped
        data.profile.schoolYearLabel = UserProfile.currentSchoolYearLabel()
        for index in data.halbjahre.indices {
            let halbjahr = data.halbjahre[index].id
            guard !halbjahrHasGrades(halbjahr) else { continue }
            data.halbjahre[index].targetPoints = clamped
        }
        for index in data.subjects.indices {
            for halbjahr in 1...4 where !halbjahrHasGrades(halbjahr) {
                data.subjects[index].setTarget(clamped, for: halbjahr)
            }
        }
        ensureAbiExamStructure()
        ensureRealschuleExamStructure()
        persist()
    }

    private func halbjahrHasGrades(_ halbjahr: Int) -> Bool {
        data.grades.contains { $0.halbjahr == halbjahr }
    }

    @discardableResult
    func syncSchoolYearLabel(persistChanges: Bool = true) -> Bool {
        let current = UserProfile.currentSchoolYearLabel()
        guard data.profile.schoolYearLabel != current else { return false }
        data.profile.schoolYearLabel = current
        if persistChanges { persist() }
        return true
    }

    var currentGoalTarget: Double {
        computedOverallTarget(for: data.currentHalbjahr)
    }

    var absenceSummary: AbsenceSummary {
        AbsenceCalculator.summary(for: data.absences)
    }

    var nextHoliday: SchoolHoliday? {
        HolidayService.nextHoliday(
            bundesland: profile.bundesland,
            schoolYear: profile.schoolYearLabel
        )
    }

    var monthlyDevelopment: [MonthlyAverage] {
        GradeCalculator.monthlyDevelopment(
            subjects: data.subjects,
            grades: data.grades,
            weights: data.gradeTypeWeights
        )
    }

    // MARK: - Subject

    func subjectAverage(for subject: Subject, halbjahr: Int? = nil) -> Double? {
        GradeCalculator.subjectAverage(
            for: subject,
            grades: data.grades,
            halbjahr: halbjahr ?? data.currentHalbjahr,
            mode: profile.mode,
            profile: profile
        )
    }

    func grades(for subject: Subject, halbjahr: Int? = nil) -> [Grade] {
        let halbjahrFilter = halbjahr ?? data.currentHalbjahr
        return data.grades
            .filter { $0.subjectId == subject.id && ($0.halbjahr ?? halbjahrFilter) == halbjahrFilter }
            .sorted { $0.date > $1.date }
    }

    func addSubject(_ subject: Subject) {
        let key = Subject.normalizedName(subject.name)
        guard !data.subjects.contains(where: {
            Subject.normalizedName($0.name) == key
        }) else { return }
        var entry = subject
        if entry.targetPointsByHalbjahr["\(data.currentHalbjahr)"] == nil {
            entry.setTarget(profile.targetPoints, for: data.currentHalbjahr)
        }
        if !isAbiturMode {
            entry.regularSubjectType = Subject.defaultRegularSubjectType(for: entry.name)
            entry.performanceWeights = data.defaultRegularPerformanceWeights
        }
        if entry.timetableColorHex == nil {
            entry.timetableColorHex = Subject.preferredTimetableColorHex(
                among: data.subjects,
                excluding: entry.id
            )
        }
        entry.syncUpdatedAt = Date()
        data.subjects.append(entry)
        if isAbiturMode {
            ensureDefaultSmallGrades(for: entry)
        } else {
            ensureDefaultRegularGrades(for: entry)
        }
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    func setPerformanceWeights(_ weights: SubjectPerformanceWeights, for subjectId: UUID) {
        guard weights.isValid else { return }
        guard let index = data.subjects.firstIndex(where: { $0.id == subjectId }) else { return }
        data.subjects[index].performanceWeights = weights
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    func setDefaultRegularPerformanceWeights(_ weights: SubjectPerformanceWeights) {
        guard !isAbiturMode, weights.isValid else { return }
        data.defaultRegularPerformanceWeights = weights
        persist()
    }

    var defaultRegularPerformanceWeights: SubjectPerformanceWeights {
        data.defaultRegularPerformanceWeights
    }

    func setRegularSubjectType(_ type: RegularSubjectType, for subjectId: UUID) {
        guard let index = data.subjects.firstIndex(where: { $0.id == subjectId }) else { return }
        data.subjects[index].regularSubjectType = type
        if !isAbiturMode, let subject = data.subjects.first(where: { $0.id == subjectId }) {
            ensureDefaultRegularGrades(for: subject)
        }
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    func performanceWeights(for subject: Subject) -> SubjectPerformanceWeights {
        subject.performanceWeights
    }

    func ensureTimetableColor(for subjectId: UUID) {
        guard let index = data.subjects.firstIndex(where: { $0.id == subjectId }) else { return }
        guard data.subjects[index].timetableColorHex == nil else { return }
        data.subjects[index].timetableColorHex = Subject.preferredTimetableColorHex(
            among: data.subjects,
            excluding: subjectId
        )
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    /// Weist fehlende Stundenplanfarben einmalig zu und speichert sie dauerhaft.
    func ensureAllTimetableColors() {
        var changed = false
        for index in data.subjects.indices where data.subjects[index].timetableColorHex == nil {
            data.subjects[index].timetableColorHex = Subject.preferredTimetableColorHex(
                among: data.subjects,
                excluding: data.subjects[index].id
            )
            changed = true
        }
        guard changed else { return }
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    func updateSubject(_ subject: Subject) {
        guard let index = data.subjects.firstIndex(where: { $0.id == subject.id }) else { return }
        data.subjects[index] = subject
        markViewingArchiveModifiedIfNeeded()
        persist()
        Task { await SmartNotificationService.reschedule(appState: self) }
    }

    func setSubjectTarget(_ value: Double, for subjectId: UUID, halbjahr: Int) {
        guard let index = data.subjects.firstIndex(where: { $0.id == subjectId }) else { return }
        let clamped = clampTarget(value)
        data.subjects[index].setTarget(clamped, for: halbjahr)
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    func deleteSubject(_ subject: Subject) {
        data.subjects.removeAll { $0.id == subject.id }
        data.grades.removeAll { $0.subjectId == subject.id }
        data.events.removeAll { $0.subjectId == subject.id }
        data.timetable.assignments.removeAll { $0.subjectId == subject.id }
        for index in data.abiExams.indices where data.abiExams[index].subjectId == subject.id {
            data.abiExams[index].subjectId = nil
            data.abiExams[index].points = nil
        }
        persist()
    }

    func subjectHasStoredData(_ subject: Subject) -> Bool {
        data.grades.contains { $0.subjectId == subject.id && $0.isConfigured }
    }

    // MARK: - Grades

    func addEmptyGrade(for subject: Subject, type: GradeType) {
        addGrade(Grade(
            subjectId: subject.id,
            points: nil,
            type: type,
            date: Date(),
            halbjahr: data.currentHalbjahr
        ))
    }

    func addEmptySmallGrade(for subject: Subject) {
        addGrade(Grade(
            subjectId: subject.id,
            points: nil,
            type: .test,
            date: Date(),
            halbjahr: data.currentHalbjahr
        ))
    }

    func ensureDefaultRegularGrades(for subject: Subject) {
        guard !isAbiturMode else { return }
        let halbjahr = data.currentHalbjahr
        let subjectGrades = grades(for: subject, halbjahr: halbjahr)

        let kleine = subjectGrades.filter { GradeCalculator.regularKleinerTestTypes.contains($0.type) }
        let missingKleine = max(0, 2 - kleine.count)
        for _ in 0..<missingKleine {
            addEmptyGrade(for: subject, type: .test)
        }

        guard subject.regularSubjectType == .main else { return }
        let schulaufgaben = subjectGrades.filter { $0.type == .klausur }
        guard schulaufgaben.isEmpty else { return }
        addEmptyGrade(for: subject, type: .klausur)
    }

    func ensureDefaultSmallGrades(for subject: Subject) {
        let existing = GradeCalculator.smallGrades(
            subject: subject,
            halbjahr: data.currentHalbjahr,
            grades: data.grades
        )
        let missing = max(0, 2 - existing.count)
        guard missing > 0 else { return }
        for _ in 0..<missing {
            addEmptySmallGrade(for: subject)
        }
    }

    func addGrade(_ grade: Grade) {
        var entry = grade
        entry.halbjahr = data.currentHalbjahr
        if let points = entry.points {
            entry.points = clampGradePoints(points)
        }
        entry.syncUpdatedAt = Date()
        data.grades.append(entry)
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    func updateGrade(_ grade: Grade) {
        guard let index = data.grades.firstIndex(where: { $0.id == grade.id }) else { return }
        let halbjahr = data.grades[index].halbjahr ?? data.currentHalbjahr
        guard canMutateGrades(in: halbjahr) else { return }
        var entry = grade
        entry.halbjahr = halbjahr
        if let points = entry.points {
            entry.points = clampGradePoints(points)
        }
        entry.syncUpdatedAt = Date()
        data.grades[index] = entry
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    func deleteGrade(_ grade: Grade) {
        let halbjahr = grade.halbjahr ?? data.currentHalbjahr
        guard canMutateGrades(in: halbjahr) else { return }
        data.grades.removeAll { $0.id == grade.id }
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    func resetGradePoints(_ grade: Grade) {
        guard let index = data.grades.firstIndex(where: { $0.id == grade.id }) else { return }
        let halbjahr = data.grades[index].halbjahr ?? data.currentHalbjahr
        guard canMutateGrades(in: halbjahr) else { return }
        data.grades[index].points = nil
        data.grades[index].isUngraded = false
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    func setGradeCustomTitle(_ title: String?, for gradeId: UUID) {
        guard let index = data.grades.firstIndex(where: { $0.id == gradeId }) else { return }
        let trimmed = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        data.grades[index].customTitle = trimmed.isEmpty ? nil : trimmed
        data.grades[index].syncUpdatedAt = Date()
        persist()
    }

    /// Changes only the label. Points, date, type, and the grade id stay as they are.
    @discardableResult
    func renameSmallGrade(id: UUID, title: String) -> Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        guard let index = data.grades.firstIndex(where: { $0.id == id }) else { return false }
        let halbjahr = data.grades[index].halbjahr ?? data.currentHalbjahr
        guard canMutateGrades(in: halbjahr) else { return false }
        data.grades[index].customTitle = trimmed
        data.grades[index].syncUpdatedAt = Date()
        markViewingArchiveModifiedIfNeeded()
        persist()
        return true
    }

    @discardableResult
    func addSportLeistung(subjectId: UUID, area: SportLeistungArea, halbjahr: Int) -> Grade? {
        guard canMutateGrades(in: halbjahr) else { return nil }
        if area == .theoryExam,
           data.grades.contains(where: {
               $0.subjectId == subjectId && ($0.halbjahr ?? halbjahr) == halbjahr && $0.sportArea == .theoryExam
           }) {
            return nil
        }
        let type: GradeType
        switch area {
        case .theoryExam, .klausur: type = .klausur
        case .practical: type = .sonstige
        case .muendlich: type = .muendlich
        case .referat: type = .referat
        case .sportSmall, .theorySmall, .sonstigeMitarbeit, .abiturExam: type = .test
        }
        var entry = Grade(
            subjectId: subjectId,
            points: nil,
            type: type,
            date: Date(),
            halbjahr: halbjahr,
            sportArea: area,
            sportRuleId: SportRuleCatalog.rule(for: profile).id
        )
        entry.syncUpdatedAt = Date()
        data.grades.append(entry)
        markViewingArchiveModifiedIfNeeded()
        persist()
        return entry
    }

    func updateSportLeistungText(id: UUID, title: String?, note: String?) {
        guard let index = data.grades.firstIndex(where: { $0.id == id }) else { return }
        let halbjahr = data.grades[index].halbjahr ?? data.currentHalbjahr
        guard canMutateGrades(in: halbjahr) else { return }
        let trimmedTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedNote = note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        data.grades[index].customTitle = trimmedTitle.isEmpty ? nil : trimmedTitle
        data.grades[index].note = trimmedNote.isEmpty ? nil : trimmedNote
        data.grades[index].syncUpdatedAt = Date()
        markViewingArchiveModifiedIfNeeded()
        persist()
    }

    func assignedAbiSubjectIds(excludingSlotId: String? = nil) -> Set<UUID> {
        Set(
            data.abiExams.compactMap { slot in
                guard slot.id != excludingSlotId, let subjectId = slot.subjectId else { return nil }
                return subjectId
            }
        )
    }
    func setSmallPerformancesLabel(_ label: String?, for subjectId: UUID, halbjahr: Int) {
        guard let index = data.subjects.firstIndex(where: { $0.id == subjectId }) else { return }
        data.subjects[index].setSmallPerformancesLabel(label, for: halbjahr)
        persist()
    }

    var configuredGradeCount: Int {
        data.grades.filter { !$0.isEmptyPlaceholder }.count
    }

    // MARK: - School Year Management

    var isViewingArchivedYear: Bool { data.viewingArchivedYearId != nil }

    var viewingArchivedYear: ArchivedSchoolYear? {
        guard let id = data.viewingArchivedYearId else { return nil }
        return data.archivedSchoolYears.first { $0.id == id }
    }

    var sortedArchivedSchoolYears: [ArchivedSchoolYear] {
        SchoolYearManager.sortedArchives(data.archivedSchoolYears)
    }

    var canCloseCurrentSchoolYear: Bool {
        guard !isViewingArchivedYear, !data.needsNewYearSetup else { return false }
        return SchoolYearManager.canCloseSchoolYear(subjects: data.subjects, grades: data.grades)
    }

    var subjectsMissingGradesForClose: [Subject] {
        SchoolYearManager.subjectsMissingGrades(subjects: data.subjects, grades: data.grades)
    }

    var canCloseViewingArchivedYear: Bool {
        guard isViewingArchivedYear else { return false }
        return SchoolYearManager.canCloseSchoolYear(subjects: data.subjects, grades: data.grades)
    }

    @discardableResult
    func closeCurrentSchoolYear() -> SchoolYearCloseResult {
        guard !isViewingArchivedYear, !data.needsNewYearSetup else { return .invalidState }
        guard canCloseCurrentSchoolYear else { return .incompleteSubjects }

        let gradeLevel = data.profile.gradeLevel
        if SchoolYearManager.isGradeLevelAlreadyArchived(gradeLevel, in: data.archivedSchoolYears) {
            let displayTitle = SchoolYearManager.displayTitle(for: gradeLevel, language: data.profile.language)
            return .alreadyArchived(displayTitle: displayTitle)
        }

        _ = SchoolYearManager.upsertArchive(in: &data.archivedSchoolYears, from: data, markClosed: true)

        data.pendingSetupGradeLevel = SchoolYearManager.suggestedNextGradeLevel(
            after: data.profile.gradeLevel,
            context: schoolContext
        )

        let preservedBundesland = data.profile.bundesland
        let preservedSchule = data.profile.schule
        let preservedLanguage = data.profile.language
        let preservedSchoolModel = data.profile.schoolModel
        let preservedNotifications = data.notificationSettings
        let nextSchoolYear = SchoolYearManager.suggestedNextSchoolYearLabel(after: data.profile.schoolYearLabel)

        SchoolYearManager.resetCurrentYearData(in: &data, defaultTarget: data.profile.targetPoints)

        data.profile.schoolYearLabel = nextSchoolYear
        data.profile.bundesland = preservedBundesland
        data.profile.schule = preservedSchule
        data.profile.language = preservedLanguage
        data.profile.schoolModel = preservedSchoolModel
        data.notificationSettings = preservedNotifications
        data.needsNewYearSetup = true
        data.pendingSetupKind = .newSchoolYear
        data.activeYearWorkspace = nil
        data.viewingArchivedYearId = nil
        persist()
        return .success
    }

    func completeNewYearSetup(
        gradeLevel: GradeLevelSelection,
        targetPoints: Double,
        selectedSubjects: [String] = ["Mathematik", "Deutsch", "Englisch"]
    ) {
        let mode = gradeLevel.mode
        let scale = GradingScale.forMode(mode)
        let clampedTarget = scale.clamp(targetPoints)
        let resolvedJahrgang = mode == .abitur
            ? data.profile.jahrgangsstufe
            : SchoolSystemConfig.jahrgangsstufeLabel(for: gradeLevel)

        data.profile.mode = mode
        data.profile.gradeLevel = gradeLevel
        data.profile.jahrgangsstufe = resolvedJahrgang
        data.profile.targetPoints = clampedTarget
        data.profile.hasCompletedOnboarding = true
        data.profile.homeScoreDisplayMode = mode == .abitur ? data.profile.homeScoreDisplayMode : .germanGrades

        data.halbjahre = HalbjahrRecord.defaultRecords(defaultTarget: clampedTarget)
        data.currentHalbjahr = 1
        if let index = data.halbjahre.firstIndex(where: { $0.id == 1 }) {
            data.halbjahre[index].targetPoints = clampedTarget
        }

        data.subjects = []
        data.grades = []

        var seenNames = Set<String>()
        let uniqueSubjects = selectedSubjects.filter { name in
            let key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !seenNames.contains(key) else { return false }
            seenNames.insert(key)
            return true
        }

        for name in uniqueSubjects {
            var subject = Subject(
                name: name,
                colorHex: Subject.randomColorHex(),
                targetPoints: clampedTarget,
                plannedPerformances: Subject.defaultPlannedPerformances(for: name)
            )
            subject.setTarget(clampedTarget, for: 1)
            addSubject(subject)
        }

        if mode == .abitur {
            ensureAbiExamStructure()
        }
        if data.profile.schoolType == .realschule {
            ensureRealschuleExamStructure()
        }

        data.needsNewYearSetup = false
        data.pendingSetupGradeLevel = nil
        data.pendingSetupKind = nil
        SchoolYearManager.saveCurrentWorkspace(in: &data)
        persist()
    }

    func completeModeSwitchSetup(
        gradeLevel: GradeLevelSelection,
        targetPoints: Double,
        selectedSubjects: [String] = ["Mathematik", "Deutsch", "Englisch"]
    ) {
        let mode = gradeLevel.mode
        let scale = GradingScale.forMode(mode)
        let clampedTarget = scale.clamp(targetPoints)
        let resolvedJahrgang = mode == .abitur
            ? data.profile.jahrgangsstufe
            : SchoolSystemConfig.jahrgangsstufeLabel(for: gradeLevel)

        SchoolYearManager.resetCurrentYearData(in: &data, defaultTarget: clampedTarget)

        data.profile.mode = mode
        data.profile.gradeLevel = gradeLevel
        data.profile.jahrgangsstufe = resolvedJahrgang
        data.profile.targetPoints = clampedTarget
        data.profile.hasCompletedOnboarding = true
        data.profile.homeScoreDisplayMode = mode == .abitur ? data.profile.homeScoreDisplayMode : .germanGrades

        data.halbjahre = HalbjahrRecord.defaultRecords(defaultTarget: clampedTarget)
        data.currentHalbjahr = 1
        if let index = data.halbjahre.firstIndex(where: { $0.id == 1 }) {
            data.halbjahre[index].targetPoints = clampedTarget
        }

        var seenNames = Set<String>()
        let uniqueSubjects = selectedSubjects.filter { name in
            let key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !seenNames.contains(key) else { return false }
            seenNames.insert(key)
            return true
        }

        for name in uniqueSubjects {
            var subject = Subject(
                name: name,
                colorHex: Subject.randomColorHex(),
                targetPoints: clampedTarget,
                plannedPerformances: Subject.defaultPlannedPerformances(for: name)
            )
            subject.setTarget(clampedTarget, for: 1)
            addSubject(subject)
        }

        if mode == .abitur {
            ensureAbiExamStructure()
        }
        if data.profile.schoolType == .realschule {
            ensureRealschuleExamStructure()
        }

        data.needsNewYearSetup = false
        data.pendingSetupGradeLevel = nil
        data.pendingSetupKind = nil
        SchoolYearManager.saveCurrentWorkspace(in: &data)
        persist()
    }

    func hasSavedWorkspace(for gradeLevel: GradeLevelSelection) -> Bool {
        SchoolYearManager.hasWorkspace(for: gradeLevel, in: data)
    }

    func openArchivedSchoolYear(id: UUID) {
        guard !isViewingArchivedYear else { return }
        guard data.archivedSchoolYears.contains(where: { $0.id == id }) else { return }

        isLoadingArchivedYear = true
        Task { @MainActor in
            defer { isLoadingArchivedYear = false }
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard let archive = data.archivedSchoolYears.first(where: { $0.id == id }) else { return }

            data.activeYearWorkspace = SchoolYearManager.makeSnapshot(from: data)
            SchoolYearManager.applySnapshot(archive.snapshot, to: &data)
            data.viewingArchivedYearId = id
            persist()
            await SmartNotificationService.reschedule(appState: self)
        }
    }

    func returnToCurrentSchoolYear() {
        guard let backup = data.activeYearWorkspace else { return }
        SchoolYearManager.applySnapshot(backup, to: &data)
        data.activeYearWorkspace = nil
        data.viewingArchivedYearId = nil
        persist()
        Task { await SmartNotificationService.reschedule(appState: self) }
    }

    func closeViewingArchivedSchoolYear() {
        guard let viewingId = data.viewingArchivedYearId,
              let index = data.archivedSchoolYears.firstIndex(where: { $0.id == viewingId }) else { return }
        guard canCloseViewingArchivedYear else { return }

        var archive = data.archivedSchoolYears[index]
        archive.snapshot = SchoolYearManager.makeSnapshot(from: data)
        archive.displayTitle = SchoolYearManager.displayTitle(for: data.profile.gradeLevel, language: data.profile.language)
        archive.schoolYearLabel = data.profile.schoolYearLabel
        archive.gradeLevel = data.profile.gradeLevel
        archive.identityKey = SchoolYearManager.archiveIdentityKey(
            gradeLevel: data.profile.gradeLevel,
            schoolYearLabel: data.profile.schoolYearLabel,
            schoolType: data.profile.schoolType
        )
        archive.archivedAt = Date()
        archive.isClosed = true
        data.archivedSchoolYears[index] = archive
        persist()
    }

    func changeCurrentGradeLevel(to newLevel: GradeLevelSelection) {
        guard !isViewingArchivedYear, !data.needsNewYearSetup else { return }
        guard SchoolYearManager.changeKind(from: data.profile.gradeLevel, to: newLevel) == .regularToRegular else { return }

        data.profile.gradeLevel = newLevel
        data.profile.mode = .regular
        data.profile.jahrgangsstufe = SchoolSystemConfig.jahrgangsstufeLabel(for: newLevel)
        data.profile.homeScoreDisplayMode = .germanGrades
        persist()
    }

    func transitionToAbiturMode() {
        guard !isViewingArchivedYear, !data.needsNewYearSetup else { return }
        guard data.profile.mode == .regular, profile.schoolType == .gymnasium else { return }

        let source = data
        SchoolYearManager.saveCurrentWorkspace(in: &data)

        if SchoolYearManager.loadWorkspace(for: .abitur, into: &data, preservingGlobalFrom: source) {
            data.needsNewYearSetup = false
            data.pendingSetupGradeLevel = nil
            data.pendingSetupKind = nil
            data.activeYearWorkspace = nil
            data.viewingArchivedYearId = nil
            ensureAbiExamStructure()
            persist()
            return
        }

        let preservedBundesland = source.profile.bundesland
        let preservedSchule = source.profile.schule
        let preservedLanguage = source.profile.language
        let preservedSchoolModel = source.profile.schoolModel
        let preservedNotifications = source.notificationSettings
        let preservedHomeDisplay = source.profile.homeScoreDisplayMode

        SchoolYearManager.resetCurrentYearData(in: &data, defaultTarget: 12)

        data.profile.bundesland = preservedBundesland
        data.profile.schule = preservedSchule
        data.profile.language = preservedLanguage
        data.profile.schoolModel = preservedSchoolModel
        data.profile.mode = .abitur
        data.profile.gradeLevel = .abitur
        data.profile.targetPoints = 12
        data.profile.homeScoreDisplayMode = preservedHomeDisplay
        data.profile.hasCompletedOnboarding = true
        data.notificationSettings = preservedNotifications
        data.pendingSetupGradeLevel = .abitur
        data.pendingSetupKind = .modeSwitchGoalOnly
        data.needsNewYearSetup = true
        data.activeYearWorkspace = nil
        data.viewingArchivedYearId = nil
        persist()
    }

    func transitionFromAbiturToRegular(gradeLevel: GradeLevelSelection) {
        guard !isViewingArchivedYear, !data.needsNewYearSetup else { return }
        guard data.profile.mode == .abitur else { return }
        guard gradeLevel.mode == .regular else { return }

        let source = data
        SchoolYearManager.saveCurrentWorkspace(in: &data)

        if SchoolYearManager.loadWorkspace(for: gradeLevel, into: &data, preservingGlobalFrom: source) {
            data.needsNewYearSetup = false
            data.pendingSetupGradeLevel = nil
            data.pendingSetupKind = nil
            data.activeYearWorkspace = nil
            data.viewingArchivedYearId = nil
            persist()
            return
        }

        let preservedBundesland = source.profile.bundesland
        let preservedSchule = source.profile.schule
        let preservedLanguage = source.profile.language
        let preservedSchoolModel = source.profile.schoolModel
        let preservedNotifications = source.notificationSettings

        SchoolYearManager.resetCurrentYearData(in: &data, defaultTarget: 2)

        data.profile.bundesland = preservedBundesland
        data.profile.schule = preservedSchule
        data.profile.language = preservedLanguage
        data.profile.schoolModel = preservedSchoolModel
        data.profile.mode = .regular
        data.profile.gradeLevel = gradeLevel
        data.profile.jahrgangsstufe = SchoolSystemConfig.jahrgangsstufeLabel(for: gradeLevel)
        data.profile.targetPoints = 2
        data.profile.homeScoreDisplayMode = .germanGrades
        data.profile.hasCompletedOnboarding = true
        data.notificationSettings = preservedNotifications
        data.pendingSetupGradeLevel = gradeLevel
        data.pendingSetupKind = .modeSwitchGoalOnly
        data.needsNewYearSetup = true
        data.activeYearWorkspace = nil
        data.viewingArchivedYearId = nil
        persist()
    }

    private func markViewingArchiveModifiedIfNeeded() {
        guard let viewingId = data.viewingArchivedYearId,
              let index = data.archivedSchoolYears.firstIndex(where: { $0.id == viewingId }),
              data.archivedSchoolYears[index].isClosed else { return }
        data.archivedSchoolYears[index].isClosed = false
    }

    private func syncViewingArchiveSnapshot() {
        guard let viewingId = data.viewingArchivedYearId,
              let index = data.archivedSchoolYears.firstIndex(where: { $0.id == viewingId }) else { return }
        data.archivedSchoolYears[index].snapshot = SchoolYearManager.makeSnapshot(from: data)
        data.archivedSchoolYears[index].displayTitle = SchoolYearManager.displayTitle(
            for: data.profile.gradeLevel,
            language: data.profile.language
        )
        data.archivedSchoolYears[index].schoolYearLabel = data.profile.schoolYearLabel
        data.archivedSchoolYears[index].gradeLevel = data.profile.gradeLevel
        data.archivedSchoolYears[index].identityKey = SchoolYearManager.archiveIdentityKey(
            gradeLevel: data.profile.gradeLevel,
            schoolYearLabel: data.profile.schoolYearLabel,
            schoolType: data.profile.schoolType
        )
    }

    private func canMutateGrades(in halbjahr: Int) -> Bool {
        if isViewingArchivedYear { return true }
        return halbjahr == data.currentHalbjahr
    }

    // MARK: - Events

    func addEvent(_ event: CalendarEvent) {
        var events = data.events
        events.append(event)
        data.events = events
        persist()
        Task { await SmartNotificationService.reschedule(appState: self) }
    }

    func updateEvent(_ event: CalendarEvent) {
        guard let index = data.events.firstIndex(where: { $0.id == event.id }) else { return }
        var events = data.events
        events[index] = event
        data.events = events
        persist()
        Task { await SmartNotificationService.reschedule(appState: self) }
    }

    func deleteEvent(_ event: CalendarEvent) {
        data.events = data.events.filter { $0.id != event.id }
        persist()
        Task { await SmartNotificationService.reschedule(appState: self) }
    }

    func events(on date: Date) -> [CalendarEvent] {
        let cal = Calendar.current
        return data.events
            .filter { cal.isDate($0.date, inSameDayAs: date) }
            .sorted { $0.date < $1.date }
    }

    // MARK: - Absences

    func addAbsence(_ record: AbsenceRecord) {
        guard record.isFullDay else { return }
        if hasFullDayAbsence(on: record.date, excluding: record.id) {
            return
        }
        var absences = data.absences
        absences.append(record)
        data.absences = absences
        persist()
    }

    func updateAbsence(_ record: AbsenceRecord) {
        guard let index = data.absences.firstIndex(where: { $0.id == record.id }) else { return }
        var absences = data.absences
        absences[index] = record
        data.absences = absences
        persist()
    }

    func deleteAbsence(_ record: AbsenceRecord) {
        if let fileName = record.attestFileName {
            AttestStorage.delete(fileName: fileName)
        }
        data.absences = data.absences.filter { $0.id != record.id }
        persist()
    }

    func absences(on date: Date) -> [AbsenceRecord] {
        let cal = Calendar.current
        return data.absences.filter { cal.isDate($0.date, inSameDayAs: date) }
    }

    func fullDayAbsence(on date: Date) -> AbsenceRecord? {
        let cal = Calendar.current
        return data.absences.first { $0.isFullDay && cal.isDate($0.date, inSameDayAs: date) }
    }

    func hasFullDayAbsence(on date: Date, excluding recordId: UUID? = nil) -> Bool {
        let cal = Calendar.current
        return data.absences.contains {
            $0.isFullDay
                && cal.isDate($0.date, inSameDayAs: date)
                && $0.id != recordId
        }
    }

    // MARK: - Halbjahr

    func updateHalbjahr(_ record: HalbjahrRecord) {
        guard let index = data.halbjahre.firstIndex(where: { $0.id == record.id }) else { return }
        data.halbjahre[index] = record
        persist()
    }

    // MARK: - Timetable

    func updateTimetable(_ timetable: TimetableData) {
        data.timetable = timetable
        persist()
        Task { await SmartNotificationService.reschedule(appState: self) }
    }

    // MARK: - Weights

    func weight(for type: GradeType) -> Double {
        data.gradeTypeWeights[type] ?? type.defaultWeight
    }

    func setWeight(_ weight: Double, for type: GradeType) {
        data.gradeTypeWeights[type] = weight
        persist()
    }

    // MARK: - Notifications

    var notificationSettings: NotificationSettings {
        get { data.notificationSettings }
        set {
            data.notificationSettings = newValue
            persist()
            Task { await SmartNotificationService.reschedule(appState: self) }
        }
    }

    // MARK: - Onboarding

    func completeOnboarding(
        bundesland: Bundesland,
        schule: String,
        jahrgangsstufe: String,
        schoolYear: String,
        targetPoints: Double,
        personalGoal: String,
        selectedSubjects: [String],
        currentHalbjahr: Int = 1
    ) {
        completeOnboarding(
            bundesland: bundesland,
            schule: schule,
            mode: .abitur,
            schoolType: .gymnasium,
            schoolModel: SchoolSystemConfig.defaultModel(for: bundesland),
            gradeLevel: .abitur,
            jahrgangsstufe: jahrgangsstufe,
            schoolYear: schoolYear,
            targetPoints: targetPoints,
            personalGoal: personalGoal,
            selectedSubjects: selectedSubjects,
            currentHalbjahr: currentHalbjahr
        )
    }

    func completeOnboarding(
        bundesland: Bundesland,
        schule: String,
        mode: AppMode,
        schoolType: SchoolType,
        schoolModel: SchoolModel,
        gradeLevel: GradeLevelSelection,
        jahrgangsstufe: String,
        schoolYear: String,
        targetPoints: Double,
        personalGoal: String,
        selectedSubjects: [String],
        currentHalbjahr: Int = 1
    ) {
        let resolvedMode: AppMode = schoolType == .realschule ? .regular : mode
        let resolvedGradeLevel: GradeLevelSelection = {
            if schoolType == .realschule, case .abitur = gradeLevel { return .regular(10) }
            return gradeLevel
        }()
        let scale = GradingScale.forMode(resolvedMode)
        let clampedTarget = scale.clamp(targetPoints)
        let halbjahr = min(max(currentHalbjahr, 1), 4)
        let resolvedJahrgang = resolvedMode == .abitur
            ? jahrgangsstufe
            : SchoolSystemConfig.jahrgangsstufeLabel(for: resolvedGradeLevel)

        profile = UserProfile(
            bundesland: bundesland,
            schule: schule,
            jahrgangsstufe: resolvedJahrgang,
            schoolYearLabel: schoolYear,
            targetPoints: clampedTarget,
            personalGoal: personalGoal,
            hasCompletedOnboarding: true,
            abiturYear: nil,
            homeScoreDisplayMode: resolvedMode == .abitur ? profile.homeScoreDisplayMode : .germanGrades,
            language: profile.language,
            mode: resolvedMode,
            schoolType: schoolType,
            schoolModel: schoolModel,
            gradeLevel: resolvedGradeLevel
        )

        data.halbjahre = HalbjahrRecord.defaultRecords(defaultTarget: clampedTarget)
        data.currentHalbjahr = halbjahr
        if let index = data.halbjahre.firstIndex(where: { $0.id == halbjahr }) {
            data.halbjahre[index].targetPoints = clampedTarget
        }

        var seenNames = Set<String>()
        let uniqueSubjects = selectedSubjects.filter { name in
            let key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !seenNames.contains(key) else { return false }
            seenNames.insert(key)
            return true
        }

        data.subjects = []
        data.grades = []

        for name in uniqueSubjects {
            var subject = Subject(
                name: name,
                colorHex: Subject.randomColorHex(),
                targetPoints: clampedTarget,
                plannedPerformances: Subject.defaultPlannedPerformances(for: name)
            )
            subject.setTarget(clampedTarget, for: halbjahr)
            addSubject(subject)
        }
        if resolvedMode == .abitur {
            ensureAbiExamStructure()
        }
        if schoolType == .realschule {
            ensureRealschuleExamStructure()
        }
        SchoolYearManager.saveCurrentWorkspace(in: &data)
        persist()
    }

    func resetApp() {
        for record in data.absences {
            if let fileName = record.attestFileName {
                AttestStorage.delete(fileName: fileName)
            }
        }
        data = .empty
        persist()
    }

    func importSyncedData(_ imported: AppData) {
        importSyncedData(imported, mergeWithExisting: false)
    }

    /// Applies imported snapshot. When `mergeWithExisting` is true, local and remote are merged (no blind wipe).
    func importSyncedData(_ imported: AppData, mergeWithExisting: Bool) {
        let snapshot: AppData
        if mergeWithExisting {
            snapshot = AppDataMerger.merge(local: data, remote: imported)
        } else {
            snapshot = imported
        }
        applyCloudSnapshot(snapshot)
        finishLaunchSetup()
    }

    func applyCloudSnapshot(_ imported: AppData) {
        for record in data.absences {
            if let fileName = record.attestFileName {
                AttestStorage.delete(fileName: fileName)
            }
        }

        var importedData = imported
        if importedData.dataVersion < AppData.currentVersion {
            AppDataMigration.migrate(&importedData, from: importedData.dataVersion)
        }
        AppDataMigration.ensureHalbjahreStructure(in: &importedData)
        AppDataMigration.deduplicateSubjects(in: &importedData)
        AppDataMigration.normalizeHalbjahre(in: &importedData)

        data = importedData
        normalizeEventColors()
        ensureAbiExamStructure()
        ensureRealschuleExamStructure()
        DataStore.shared.save(data)
        WidgetDataStore.update(from: self)

        Task {
            await SmartNotificationService.reschedule(appState: self)
        }
    }

    func abiRules() -> AbiRulesConfiguration {
        AbiRulesProvider.rules(for: profile)
    }

    func updateAbiExam(_ slot: AbiExamSlot) {
        let rules = abiRules()
        guard let index = data.abiExams.firstIndex(where: { $0.id == slot.id }) else { return }
        if let format = slot.format, slot.category == .regularExam,
           !rules.canAssign(
               format,
               to: slot,
               in: AbiCalculator.regularExams(from: data.abiExams)
           ) {
            return
        }
        data.abiExams[index] = slot
        persist()
    }

    func clearAbiExam(slotId: String) {
        guard let index = data.abiExams.firstIndex(where: { $0.id == slotId }) else { return }
        let slot = data.abiExams[index]
        let rules = abiRules()
        if let template = AbiRulesProvider.templateSlot(id: slotId, rules: rules) {
            data.abiExams[index] = template
        } else if slot.category.isRegular {
            data.abiExams[index] = AbiExamSlot(id: slotId, category: .regularExam)
        }
        persist()
    }

    func assignAbiSubject(slotId: String, subjectId: UUID) {
        guard let index = data.abiExams.firstIndex(where: { $0.id == slotId }),
              data.subjects.contains(where: { $0.id == subjectId }) else { return }
        let alreadyAssigned = data.abiExams.contains { $0.id != slotId && $0.subjectId == subjectId }
        guard !alreadyAssigned else { return }
        let rules = abiRules()
        let defaultFormat = AbiRulesProvider.templateSlot(id: slotId, rules: rules)?.format
        data.abiExams[index].subjectId = subjectId
        data.abiExams[index].format = defaultFormat
        data.abiExams[index].points = nil
        data.abiExams[index].isUngraded = false
        persist()
    }

    func ensureAbiExamStructure() {
        let rules = abiRules()
        var byId: [String: AbiExamSlot] = [:]
        for exam in data.abiExams {
            byId[exam.id] = exam
        }
        var rebuilt: [AbiExamSlot] = []

        for template in AbiRulesProvider.defaultRegularSlots(for: rules) {
            if var existing = byId.removeValue(forKey: template.id) {
                existing.category = .regularExam
                if existing.format == nil {
                    existing.format = template.format
                }
                rebuilt.append(existing)
            } else {
                rebuilt.append(template)
            }
        }

        data.abiExams = rebuilt
    }

    func ensureRealschuleExamStructure() {
        guard isRealschule else { return }
        let config = RealschuleGraduationExamProvider.resolve(profile: profile)
        guard !config.components.isEmpty else {
            return
        }

        var remaining = data.realschuleFinalExams
        var rebuilt: [RealschuleFinalExamSlot] = []

        for component in config.components {
            if let index = remaining.firstIndex(where: { $0.id == component.id }) {
                var slot = remaining.remove(at: index)
                slot.id = component.id
                applyRealschuleDefaults(to: &slot, component: component)
                rebuilt.append(slot)
                continue
            }

            if let legacyIndex = remaining.firstIndex(where: { legacySlot in
                matchesLegacy(slot: legacySlot, component: component)
            }) {
                var slot = remaining.remove(at: legacyIndex)
                slot.id = component.id
                applyRealschuleDefaults(to: &slot, component: component)
                rebuilt.append(slot)
                continue
            }

            var slot = RealschuleFinalExamSlot(
                id: component.id,
                format: component.defaultFormat
            )
            applyRealschuleDefaults(to: &slot, component: component)
            rebuilt.append(slot)
        }

        data.realschuleFinalExams = rebuilt
    }

    private func matchesLegacy(slot: RealschuleFinalExamSlot, component: GraduationExamComponentTemplate) -> Bool {
        if let name = component.fixedSubjectName,
           let subjectId = slot.subjectId,
           let subject = data.subjects.first(where: { $0.id == subjectId }),
           subject.name.caseInsensitiveCompare(name) == .orderedSame {
            return true
        }
        if component.required, component.subjectSelection == .profileElective {
            return slot.id.contains("profile") || slot.id.contains("final-profile")
        }
        return false
    }

    private func applyRealschuleDefaults(to slot: inout RealschuleFinalExamSlot, component: GraduationExamComponentTemplate) {
        if slot.format == nil {
            slot.format = component.defaultFormat
        }
        if slot.subjectId == nil, let name = component.fixedSubjectName,
           let subject = data.subjects.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
            slot.subjectId = subject.id
        }
        if component.parts.isEmpty, slot.grade == nil, !slot.partGrades.isEmpty {
            if component.type == .oral {
                slot.grade = slot.partGrades["oral"] ?? slot.partGrades["written"]
            } else {
                slot.grade = slot.partGrades["written"] ?? slot.partGrades["oral"]
            }
            slot.partGrades = [:]
        }
        if component.usesMultiPartGrading, slot.partGrades["written"] == nil, let grade = slot.grade {
            slot.partGrades["written"] = grade
            slot.grade = nil
        }
    }

    func assignedRealschuleFinalExamSubjectIds(excludingSlotId: String? = nil) -> Set<UUID> {
        Set(
            data.realschuleFinalExams
                .filter { $0.id != excludingSlotId }
                .compactMap(\.subjectId)
        )
    }

    func clearRealschuleFinalExam(slotId: String) {
        guard let index = data.realschuleFinalExams.firstIndex(where: { $0.id == slotId }) else { return }
        let config = RealschuleGraduationExamProvider.resolve(profile: profile)
        guard let component = config.components.first(where: { $0.id == slotId }) else { return }
        guard component.isDeletable else { return }

        var slot = RealschuleFinalExamSlot(id: slotId, format: component.defaultFormat)
        applyRealschuleDefaults(to: &slot, component: component)
        if component.subjectSelection != .fixed {
            slot.subjectId = nil
        }
        slot.grade = nil
        slot.partGrades = [:]
        slot.isUngraded = false
        data.realschuleFinalExams[index] = slot
        persist()
    }

    func assignRealschuleFinalExamSubject(slotId: String, subjectId: UUID) {
        guard let index = data.realschuleFinalExams.firstIndex(where: { $0.id == slotId }),
              data.subjects.contains(where: { $0.id == subjectId }) else { return }
        let alreadyAssigned = assignedRealschuleFinalExamSubjectIds(excludingSlotId: slotId).contains(subjectId)
        guard !alreadyAssigned || sharesExamSubject(slotId: slotId, subjectId: subjectId) else { return }
        data.realschuleFinalExams[index].subjectId = subjectId
        data.realschuleFinalExams[index].grade = nil
        data.realschuleFinalExams[index].partGrades = [:]
        data.realschuleFinalExams[index].isUngraded = false
        syncBadenWuerttembergProfileSubject(from: slotId, subjectId: subjectId)
        persist()
    }

    func canShareRealschuleExamSubject(slotId: String, subjectId: UUID) -> Bool {
        sharesExamSubject(slotId: slotId, subjectId: subjectId)
    }

    private func sharesExamSubject(slotId: String, subjectId: UUID) -> Bool {
        let companions: [String: String] = [
            "bw-profile": "bw-profile-practical",
            "bw-profile-practical": "bw-profile"
        ]
        guard let companionId = companions[slotId],
              let companion = data.realschuleFinalExams.first(where: { $0.id == companionId }) else {
            return false
        }
        return companion.subjectId == subjectId
    }

    private func syncBadenWuerttembergProfileSubject(from slotId: String, subjectId: UUID) {
        let companions: [String: String] = [
            "bw-profile": "bw-profile-practical",
            "bw-profile-practical": "bw-profile"
        ]
        guard let companionId = companions[slotId],
              let companionIndex = data.realschuleFinalExams.firstIndex(where: { $0.id == companionId }),
              data.realschuleFinalExams[companionIndex].subjectId == nil else { return }
        data.realschuleFinalExams[companionIndex].subjectId = subjectId
    }

    func setRealschuleFinalExamGradeSelection(slotId: String, gradePoints: Double?, isUngraded: Bool) {
        guard let index = data.realschuleFinalExams.firstIndex(where: { $0.id == slotId }) else { return }
        let scale = GradingScale.regular
        data.realschuleFinalExams[index].isUngraded = isUngraded
        data.realschuleFinalExams[index].partGrades = [:]
        if isUngraded {
            data.realschuleFinalExams[index].grade = nil
        } else if let gradePoints {
            data.realschuleFinalExams[index].grade = scale.clamp(gradePoints)
        } else {
            data.realschuleFinalExams[index].grade = nil
        }
        persist()
    }

    func updateRealschuleFinalExamGrade(slotId: String, grade: Double?) {
        setRealschuleFinalExamGradeSelection(slotId: slotId, gradePoints: grade, isUngraded: false)
    }

    func updateRealschuleFinalExamPartGrade(slotId: String, partId: String, grade: Double?) {
        guard let index = data.realschuleFinalExams.firstIndex(where: { $0.id == slotId }) else { return }
        let scale = GradingScale.regular
        if let grade {
            data.realschuleFinalExams[index].partGrades[partId] = scale.clamp(grade)
        } else {
            data.realschuleFinalExams[index].partGrades.removeValue(forKey: partId)
        }
        data.realschuleFinalExams[index].grade = nil
        persist()
    }

    func beginSchoolTypeSwitch() {
        guard !isViewingArchivedYear, !data.needsNewYearSetup else { return }
        SchoolYearManager.saveCurrentWorkspace(in: &data)
        data.pendingSetupKind = .schoolTypeSwitch
        persist()
    }

    func completeSchoolTypeSwitchFromOnboarding(
        bundesland: Bundesland,
        schule: String,
        schoolType: SchoolType,
        schoolModel: SchoolModel,
        gradeLevel: GradeLevelSelection,
        targetPoints: Double
    ) {
        guard data.pendingSetupKind == .schoolTypeSwitch else { return }

        let preservedArchives = data.archivedSchoolYears
        let notifications = data.notificationSettings
        let language = data.profile.language

        let resolvedGradeLevel: GradeLevelSelection = {
            if schoolType == .realschule, case .abitur = gradeLevel { return .regular(10) }
            if schoolType == .realschule, case .regular(let grade) = gradeLevel {
                return .regular(min(max(grade, 5), 10))
            }
            return gradeLevel
        }()

        let source = data
        if SchoolYearManager.loadWorkspace(
            for: resolvedGradeLevel,
            schoolType: schoolType,
            into: &data,
            preservingGlobalFrom: source
        ) {
            data.archivedSchoolYears = preservedArchives
            data.notificationSettings = notifications
            data.profile.language = language
            data.profile.bundesland = bundesland
            data.profile.schule = schule
            data.profile.schoolModel = schoolModel
            data.profile.schoolType = schoolType
            data.profile.gradeLevel = resolvedGradeLevel
            data.profile.mode = resolvedGradeLevel.mode
            data.profile.targetPoints = GradingScale.forMode(resolvedGradeLevel.mode).clamp(targetPoints)
            data.profile.jahrgangsstufe = resolvedGradeLevel.mode == .abitur
                ? data.profile.jahrgangsstufe
                : SchoolSystemConfig.jahrgangsstufeLabel(for: resolvedGradeLevel)
            data.profile.homeScoreDisplayMode = resolvedGradeLevel.mode == .abitur
                ? data.profile.homeScoreDisplayMode
                : .germanGrades
            data.profile.hasCompletedOnboarding = true
            SchoolYearManager.saveCurrentWorkspace(in: &data)
        } else {
            let preservedWorkspaces = data.savedWorkspaces
            completeOnboarding(
                bundesland: bundesland,
                schule: schule,
                mode: resolvedGradeLevel.mode,
                schoolType: schoolType,
                schoolModel: schoolModel,
                gradeLevel: resolvedGradeLevel,
                jahrgangsstufe: resolvedGradeLevel.mode == .abitur ? data.profile.jahrgangsstufe : SchoolSystemConfig.jahrgangsstufeLabel(for: resolvedGradeLevel),
                schoolYear: data.profile.schoolYearLabel,
                targetPoints: targetPoints,
                personalGoal: data.profile.personalGoal,
                selectedSubjects: SchoolConfiguration.defaultOnboardingSubjects(
                    context: SchoolConfiguration.Context(
                        schoolType: schoolType,
                        bundesland: bundesland,
                        schoolModel: schoolModel,
                        gradeLevel: resolvedGradeLevel
                    )
                ),
                currentHalbjahr: data.currentHalbjahr
            )
            data.archivedSchoolYears = preservedArchives
            var mergedWorkspaces = preservedWorkspaces.filter {
                $0.key != SchoolConfiguration.workspaceKey(for: resolvedGradeLevel, schoolType: schoolType)
            }
            if let updated = data.savedWorkspaces.first(where: {
                $0.key == SchoolConfiguration.workspaceKey(for: resolvedGradeLevel, schoolType: schoolType)
            }) {
                mergedWorkspaces.append(updated)
            }
            data.savedWorkspaces = mergedWorkspaces
        }

        ensureAbiExamStructure()
        ensureRealschuleExamStructure()
        data.pendingSetupKind = nil
        persist()
    }

    func transitionSchoolType(to newType: SchoolType) {
        guard !isViewingArchivedYear, !data.needsNewYearSetup else { return }
        guard profile.schoolType != newType else { return }

        SchoolYearManager.saveCurrentWorkspace(in: &data)
        let source = data
        let targetGrade: GradeLevelSelection = {
            switch (newType, profile.gradeLevel) {
            case (.realschule, .abitur):
                return .regular(10)
            case (.realschule, .regular(let grade)):
                return .regular(min(max(grade, 5), 10))
            case (.gymnasium, .regular(let grade)):
                return .regular(grade)
            case (.gymnasium, .abitur):
                return .abitur
            }
        }()

        let preservedArchives = data.archivedSchoolYears

        if SchoolYearManager.loadWorkspace(
            for: targetGrade,
            schoolType: newType,
            into: &data,
            preservingGlobalFrom: source
        ) {
            data.archivedSchoolYears = preservedArchives
            data.profile.schoolType = newType
            data.profile.gradeLevel = targetGrade
            data.profile.mode = targetGrade.mode
            if targetGrade.mode == .regular {
                data.profile.jahrgangsstufe = SchoolSystemConfig.jahrgangsstufeLabel(for: targetGrade)
                data.profile.homeScoreDisplayMode = .germanGrades
            }
        } else {
            beginSchoolTypeSwitch()
            return
        }

        ensureAbiExamStructure()
        ensureRealschuleExamStructure()
        persist()
    }

    func persist() {
        if isViewingArchivedYear {
            syncViewingArchiveSnapshot()
        } else if !data.needsNewYearSetup {
            SchoolYearManager.saveCurrentWorkspace(in: &data)
        }
        DataStore.shared.save(data)
        WidgetDataStore.update(from: self)
        CloudSyncService.shared.schedulePush()
    }
}

#if DEBUG
extension AppState {
    static var previewSample: AppState {
        var englisch = Subject(name: "Englisch")
        englisch.setCourseType(.lk, for: 1)
        var mathe = Subject(name: "Mathematik")
        mathe.setIncludedInOverall(false, for: 1)
        let deutsch = Subject(name: "Deutsch")

        var data = AppData.empty
        data.profile.hasCompletedOnboarding = true
        data.subjects = [englisch, mathe, deutsch]
        data.grades = [
            Grade(subjectId: englisch.id, points: 12, type: .test, halbjahr: 1),
            Grade(subjectId: englisch.id, points: 13, type: .klausur, halbjahr: 1),
            Grade(subjectId: mathe.id, points: 10, type: .test, halbjahr: 1),
            Grade(subjectId: deutsch.id, points: 13, type: .test, halbjahr: 1),
            Grade(subjectId: deutsch.id, points: 14, type: .klausur, halbjahr: 1)
        ]
        data.currentHalbjahr = 1
        return AppState(data: data)
    }
}
#endif
