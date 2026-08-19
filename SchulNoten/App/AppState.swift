import Foundation
import SwiftUI

@MainActor
@Observable
final class AppState {
    var data: AppData

    init(data: AppData? = nil) {
        self.data = data ?? DataStore.shared.load()
    }

    // MARK: - Computed

    var profile: UserProfile {
        get { data.profile }
        set { data.profile = newValue; persist() }
    }

    var overallAverage: Double? {
        GradeCalculator.overallAverage(
            subjects: data.subjects,
            grades: data.grades,
            weights: data.gradeTypeWeights
        )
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

    func nextEventLabel(for event: CalendarEvent) -> String {
        let cal = Calendar.current
        let day: String
        if cal.isDateInToday(event.date) {
            day = "Heute"
        } else if cal.isDateInTomorrow(event.date) {
            day = "Morgen"
        } else {
            day = event.date.formatted(date: .abbreviated, time: .omitted)
        }
        if event.hasSpecificTime {
            return "\(day) · \(event.date.formatted(date: .omitted, time: .shortened)) Uhr"
        }
        return day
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

    func subjectAverage(for subject: Subject) -> Double? {
        GradeCalculator.subjectAverage(
            subjectId: subject.id,
            grades: data.grades,
            weights: data.gradeTypeWeights
        )
    }

    func grades(for subject: Subject) -> [Grade] {
        data.grades
            .filter { $0.subjectId == subject.id }
            .sorted { $0.date > $1.date }
    }

    func addSubject(_ subject: Subject) {
        data.subjects.append(subject)
        persist()
    }

    func updateSubject(_ subject: Subject) {
        guard let index = data.subjects.firstIndex(where: { $0.id == subject.id }) else { return }
        data.subjects[index] = subject
        persist()
        Task { await SmartNotificationService.reschedule(appState: self) }
    }

    func deleteSubject(_ subject: Subject) {
        data.subjects.removeAll { $0.id == subject.id }
        data.grades.removeAll { $0.subjectId == subject.id }
        persist()
    }

    // MARK: - Grades

    func addGrade(_ grade: Grade) {
        data.grades.append(grade)
        persist()
    }

    func updateGrade(_ grade: Grade) {
        guard let index = data.grades.firstIndex(where: { $0.id == grade.id }) else { return }
        data.grades[index] = grade
        persist()
    }

    func deleteGrade(_ grade: Grade) {
        data.grades.removeAll { $0.id == grade.id }
        persist()
    }

    // MARK: - Events

    func addEvent(_ event: CalendarEvent) {
        data.events.append(event)
        persist()
        Task { await SmartNotificationService.reschedule(appState: self) }
    }

    func updateEvent(_ event: CalendarEvent) {
        guard let index = data.events.firstIndex(where: { $0.id == event.id }) else { return }
        data.events[index] = event
        persist()
    }

    func deleteEvent(_ event: CalendarEvent) {
        data.events.removeAll { $0.id == event.id }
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
        data.absences.append(record)
        persist()
    }

    func updateAbsence(_ record: AbsenceRecord) {
        guard let index = data.absences.firstIndex(where: { $0.id == record.id }) else { return }
        data.absences[index] = record
        persist()
    }

    func deleteAbsence(_ record: AbsenceRecord) {
        if let fileName = record.attestFileName {
            AttestStorage.delete(fileName: fileName)
        }
        data.absences.removeAll { $0.id == record.id }
        persist()
    }

    func absences(on date: Date) -> [AbsenceRecord] {
        let cal = Calendar.current
        return data.absences.filter { cal.isDate($0.date, inSameDayAs: date) }
    }

    // MARK: - Halbjahr

    func updateHalbjahr(_ record: HalbjahrRecord) {
        guard let index = data.halbjahre.firstIndex(where: { $0.id == record.id }) else { return }
        data.halbjahre[index] = record
        persist()
    }

    func completeHalbjahr(_ id: Int) {
        guard let index = data.halbjahre.firstIndex(where: { $0.id == id }) else { return }
        let achieved = GradeCalculator.halbjahrAverage(
            halbjahr: id,
            subjects: data.subjects,
            grades: data.grades,
            weights: data.gradeTypeWeights
        ) ?? overallAverage
        data.halbjahre[index].achievedPoints = achieved
        data.halbjahre[index].isCompleted = true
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
        selectedSubjects: [String]
    ) {
        profile = UserProfile(
            bundesland: bundesland,
            schule: schule,
            jahrgangsstufe: jahrgangsstufe,
            schoolYearLabel: schoolYear,
            targetPoints: targetPoints,
            personalGoal: personalGoal,
            hasCompletedOnboarding: true
        )

        data.halbjahre = HalbjahrRecord.defaultRecords(defaultTarget: targetPoints)

        for (index, name) in selectedSubjects.enumerated() {
            let color = Subject.presetColors[index % Subject.presetColors.count]
            addSubject(Subject(
                name: name,
                colorHex: color,
                targetPoints: targetPoints,
                plannedPerformances: Subject.defaultPlannedPerformances()
            ))
        }
        persist()
    }

    func resetOnboarding() {
        profile.hasCompletedOnboarding = false
        persist()
    }

    func persist() {
        DataStore.shared.save(data)
        WidgetDataStore.update(from: self)
    }
}
