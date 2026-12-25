import SwiftUI

struct SchoolCalendarView: View {
    @Environment(AppState.self) private var appState
    @AppStorage("calendarHintDismissed") private var calendarHintDismissed = false
    @State private var selectedDate = Date()
    @State private var viewMode: CalendarViewMode = .appointments
    @State private var termineLayout: TermineCalendarLayout = .month
    @State private var showAddEvent = false
    @State private var showAbsenceList = false
    @State private var showAddAbsence = false
    @State private var editingEvent: CalendarEvent?

    private var showsCalendarSpeechBubble: Bool {
        TutorialStore().shouldShowHint(
            .calendar,
            hasCompletedSchoolSetup: appState.profile.hasCompletedOnboarding,
            isAbiturMode: appState.isAbiturMode
        )
    }

    private var holidays: [SchoolHoliday] {
        HolidayService.holidays(
            for: appState.profile.bundesland,
            schoolYear: appState.profile.schoolYearLabel
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 0) {
                        calendarSegmentPicker
                            .padding(.horizontal)
                            .padding(.top, 8)
                            .padding(.bottom, 8)

                        if viewMode == .appointments {
                            VStack(spacing: DS.spacingM) {
                                appointmentsContent
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal)
                            .padding(.bottom)
                            .overlayPreferenceValue(HintAnchorKey.self) { anchors in
                                if showsCalendarSpeechBubble {
                                    HintBubbleLayer(
                                        anchors: anchors,
                                        items: [
                                            HintBubbleItem(step: .calendar, sequence: [.calendar], anchor: .calendarDay, side: .above)
                                        ],
                                        onDismiss: { _ in calendarHintDismissed = true }
                                    )
                                }
                            }
                        } else {
                            TimetableView(embedded: true)
                        }
                    }
                }
                .background(DS.bg)

                if showAddEvent {
                    CompactAddEventOverlay(
                        isPresented: $showAddEvent,
                        preselectedDate: selectedDate,
                        editingEvent: editingEvent
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }
            }
            .navigationTitle(appState.loc("calendar.title"))
            .sheet(isPresented: $showAbsenceList) {
                AbsenceDaysListView(
                    selectedDate: selectedDate,
                    onAddAbsence: {
                        showAbsenceList = false
                        showAddAbsence = true
                    }
                )
            }
            .sheet(isPresented: $showAddAbsence) {
                AddAbsenceView(preselectedDate: selectedDate)
            }
            .onChange(of: showAddEvent) { _, open in
                if !open { editingEvent = nil }
            }
        }
    }

    @ViewBuilder
    private var appointmentsContent: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if termineLayout == .month {
                    CustomMonthCalendarView(
                        selectedDate: $selectedDate,
                        subjects: appState.data.subjects,
                        holidays: holidays,
                        onSingleTap: { _ in },
                        onDoubleTap: { date in
                            selectedDate = date
                            editingEvent = nil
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
            }

            termineLayoutToggle
        }

        if !showsCalendarSpeechBubble && !calendarHintDismissed {
            hintCard
        }

        absenceSummaryCard
        dayDetailCard
    }

    private var calendarSegmentPicker: some View {
        HStack(spacing: 4) {
            ForEach(CalendarViewMode.allCases) { mode in
                Button {
                    withAnimation(.spring(response: 0.3)) { viewMode = mode }
                } label: {
                    Text(mode.localizedName(language: appState.language))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(viewMode == mode ? .white : DS.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(viewMode == mode ? DS.accent : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: DS.radiusS))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: DS.radiusM))
        .frame(maxWidth: .infinity)
    }

    private var termineLayoutToggle: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                termineLayout = termineLayout == .month ? .week : .month
            }
        } label: {
            Text(termineLayout == .month
                 ? appState.loc("calendar.weekView")
                 : appState.loc("calendar.monthView"))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(DS.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(DS.card.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(DS.border))
        }
        .buttonStyle(.plain)
        .padding(10)
    }

    private var hintCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "hand.tap.fill")
                .foregroundStyle(DS.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(appState.loc("calendar.hintTapSelect"))
                Text(appState.loc("calendar.hintTapCreate"))
            }
            .font(.caption)
            .foregroundStyle(DS.textSecondary)

            Spacer(minLength: 8)

            Button(appState.loc("common.ignore")) {
                calendarHintDismissed = true
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(DS.textSecondary)
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.spacingM)
        .background(DS.accent.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: DS.radiusM))
    }

    private var absenceSummaryCard: some View {
        let summary = appState.absenceSummary

        return Button {
            showAbsenceList = true
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(appState.loc("calendar.absenceDays"))
                        .font(.headline)
                        .foregroundStyle(DS.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(DS.textSecondary)
                }

                Label(
                    appState.loc("calendar.absenceDayCount", summary.missedDays),
                    systemImage: "calendar.badge.minus"
                )
                .font(.subheadline)
                .foregroundStyle(DS.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
        .darkCard()
    }

    private var dayDetailCard: some View {
        let dayEvents = appState.events(on: selectedDate)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(selectedDate.formatted(date: .complete, time: .omitted))
                    .font(.headline)
                    .foregroundStyle(DS.textPrimary)
                Spacer()
                Button {
                    editingEvent = nil
                    showAddEvent = true
                } label: {
                    Image(systemName: "plus.circle.fill").foregroundStyle(DS.accent)
                }
            }

            if dayEvents.isEmpty {
                Text(appState.loc("calendar.noEvents"))
                    .font(.subheadline)
                    .foregroundStyle(DS.textSecondary)
            } else {
                ForEach(dayEvents) { event in
                    SwipeableRow(
                        onDelete: { appState.deleteEvent(event) },
                        deleteOnFullSwipe: false
                    ) {
                        EventRow(event: event, subject: subject(for: event), isPast: appState.isEventPast(event))
                            .contentShape(Rectangle())
                            .onTapGesture(count: 2) {
                                editingEvent = event
                                selectedDate = event.date
                                showAddEvent = true
                            }
                    }
                }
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
    @Environment(AppState.self) private var appState
    let event: CalendarEvent
    let subject: Subject?
    var isPast: Bool = false

    var body: some View {
        let eventColor = Color(hex: event.displayColorHex) ?? DS.accent
        let fadedColor = eventColor.opacity(isPast ? 0.42 : 1)
        let kindLabel = event.kind.localizedName(language: appState.language, mode: appState.profile.mode)

        return HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(fadedColor)
                .frame(width: 4, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(DS.textPrimary.opacity(isPast ? 0.72 : 1))
                HStack(spacing: 6) {
                    if event.kind.usesAbiturEventHighlight {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.abiturEventAccent.opacity(isPast ? 0.72 : 1))
                    }
                    Text(kindLabel)
                        .foregroundStyle(
                            event.kind.usesAbiturEventHighlight
                                ? AppTheme.abiturEventAccent.opacity(isPast ? 0.72 : 1)
                                : DS.textSecondary.opacity(isPast ? 0.72 : 1)
                        )
                    if !isPast {
                        Text("·")
                        Text(appState.nextEventLabel(for: event))
                    }
                    if !event.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("·")
                        Text(event.notes)
                    }
                }
                .font(.caption)
                .foregroundStyle(DS.textSecondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(fadedColor.opacity(isPast ? 0.12 : 0))
        )
        .shadow(
            color: event.kind.usesAbiturEventHighlight && !isPast ? AppTheme.abiturEventGlowColor : .clear,
            radius: event.kind.usesAbiturEventHighlight ? 6 : 0
        )
    }
}
