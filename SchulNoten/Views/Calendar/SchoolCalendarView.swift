import SwiftUI

struct SchoolCalendarView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedDate = Date()
    @State private var viewMode: CalendarViewMode = .month
    @State private var showAddEvent = false
    @State private var showAddAbsence = false
    @State private var showExamScan = false

    private var holidays: [SchoolHoliday] {
        HolidayService.holidays(
            for: appState.profile.bundesland,
            schoolYear: appState.profile.schoolYearLabel
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(spacing: DS.spacingM) {
                        DSSegmentPicker(selection: $viewMode)

                        if viewMode == .month {
                            CustomMonthCalendarView(
                                selectedDate: $selectedDate,
                                events: appState.data.events,
                                holidays: holidays,
                                onSingleTap: { _ in },
                                onDoubleTap: { date in
                                    selectedDate = date
                                    showAddEvent = true
                                }
                            )
                        } else {
                            CustomWeekCalendarView(
                                selectedDate: $selectedDate,
                                events: appState.data.events,
                                subjects: appState.data.subjects
                            )
                        }

                        hintCard
                        dayDetailCard
                        absenceSummaryCard
                        holidaysSection
                    }
                    .padding()
                }
                .background(DS.bg)

                if showAddEvent {
                    CompactAddEventOverlay(isPresented: $showAddEvent, preselectedDate: selectedDate)
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }
            }
            .navigationTitle("Kalender")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { showAddEvent = true } label: {
                            Label("Termin hinzufügen", systemImage: "plus")
                        }
                        Button { showAddAbsence = true } label: {
                            Label("Fehlzeit eintragen", systemImage: "person.fill.xmark")
                        }
                        Button { showExamScan = true } label: {
                            Label("Prüfungsplan scannen", systemImage: "doc.viewfinder")
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(DS.accent)
                    }
                }
            }
            .sheet(isPresented: $showAddAbsence) {
                AddAbsenceView(preselectedDate: selectedDate)
            }
            .sheet(isPresented: $showExamScan) {
                ExamPlanScanView()
            }
        }
    }

    private var hintCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "hand.tap.fill")
                .foregroundStyle(DS.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("1× Tippen = Termine anzeigen")
                Text("2× Tippen = neuen Termin erstellen")
            }
            .font(.caption)
            .foregroundStyle(DS.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.spacingM)
        .background(DS.accent.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: DS.radiusM))
    }

    private var dayDetailCard: some View {
        let dayEvents = appState.events(on: selectedDate)
        let dayAbsences = appState.absences(on: selectedDate)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(selectedDate.formatted(date: .complete, time: .omitted))
                    .font(.headline)
                    .foregroundStyle(DS.textPrimary)
                Spacer()
                Button { showAddEvent = true } label: {
                    Image(systemName: "plus.circle.fill").foregroundStyle(DS.accent)
                }
            }

            if dayEvents.isEmpty && dayAbsences.isEmpty {
                Text("Keine Termine – doppeltippe auf einen Tag oder nutze +.")
                    .font(.subheadline)
                    .foregroundStyle(DS.textSecondary)
            } else {
                ForEach(dayEvents) { event in
                    EventRow(event: event, subject: subject(for: event))
                        .contextMenu {
                            Button(role: .destructive) { appState.deleteEvent(event) } label: {
                                Label("Löschen", systemImage: "trash")
                            }
                        }
                }
                ForEach(dayAbsences) { absence in
                    AbsenceRow(absence: absence)
                        .contextMenu {
                            Button(role: .destructive) { appState.deleteAbsence(absence) } label: {
                                Label("Löschen", systemImage: "trash")
                            }
                        }
                }
            }
        }
        .darkCard()
    }

    private var absenceSummaryCard: some View {
        let summary = appState.absenceSummary
        return VStack(alignment: .leading, spacing: 8) {
            Text("Fehlzeiten")
                .font(.headline)
                .foregroundStyle(DS.textPrimary)
            HStack {
                Label("\(summary.missedDays) Fehltage", systemImage: "calendar.badge.minus")
                Spacer()
                Label("\(summary.missedHours) Fehlstunden", systemImage: "clock.badge.xmark")
            }
            .font(.subheadline)
            .foregroundStyle(DS.textSecondary)
            Button("Fehlzeit eintragen") { showAddAbsence = true }
                .font(.caption.weight(.semibold))
                .foregroundStyle(DS.accent)
        }
        .darkCard()
    }

    private var holidaysSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Nächste Schulferien")
                .font(.headline)
                .foregroundStyle(DS.textPrimary)

            if let next = appState.nextHoliday {
                Text(next.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(DS.textPrimary)
                Text("\(next.startDate.formatted(date: .numeric, time: .omitted)) – \(next.endDate.formatted(date: .numeric, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(DS.textSecondary)
            } else {
                Text("Keine weiteren Ferien in diesem Schuljahr.")
                    .font(.subheadline)
                    .foregroundStyle(DS.textSecondary)
            }
        }
        .darkCard()
    }

    private func subject(for event: CalendarEvent) -> Subject? {
        guard let id = event.subjectId else { return nil }
        return appState.data.subjects.first { $0.id == id }
    }
}

struct EventRow: View {
    let event: CalendarEvent
    let subject: Subject?

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(hex: event.colorHex) ?? DS.subjectColor(subject))
                .frame(width: 4, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(subject?.name ?? event.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(DS.textPrimary)
                HStack(spacing: 6) {
                    Text(event.kind.rawValue)
                    if let time = event.timeLabel {
                        Text("·")
                        Text(time)
                    }
                }
                .font(.caption)
                .foregroundStyle(DS.textSecondary)
            }
            Spacer()
        }
    }
}

struct AbsenceRow: View {
    let absence: AbsenceRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: absence.hasAttest ? "doc.text.fill" : "person.fill.xmark")
                .foregroundStyle(DS.warning)
            VStack(alignment: .leading, spacing: 2) {
                Text(absence.isFullDay ? "Fehltag" : "Fehlstunden: \(absence.missedHours)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(DS.textPrimary)
                if !absence.reason.isEmpty {
                    Text(absence.reason)
                        .font(.caption)
                        .foregroundStyle(DS.textSecondary)
                }
                if absence.hasAttest {
                    Text("Attest vorhanden")
                        .font(.caption2)
                        .foregroundStyle(DS.accent)
                }
            }
            Spacer()
        }
    }
}
