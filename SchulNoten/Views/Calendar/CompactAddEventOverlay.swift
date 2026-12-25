import SwiftUI

struct CompactAddEventOverlay: View {
    @Environment(AppState.self) private var appState
    @Binding var isPresented: Bool

    let preselectedDate: Date
    var editingEvent: CalendarEvent?

    @State private var title = ""
    @State private var selectedSubjectId: UUID?
    @State private var kind: CalendarEventKind = .klausur
    @State private var notes = ""
    @State private var eventDate = Date()
    @State private var titleManuallyEdited = false
    @State private var showKindPicker = false
    @State private var showSubjectListSheet = false
    @State private var fieldsLoaded = false

    private var isEditing: Bool { editingEvent != nil }

    private var selectedSubjectName: String {
        guard let id = selectedSubjectId,
              let subject = appState.data.subjects.first(where: { $0.id == id }) else {
            return appState.loc("timetable.chooseSubject")
        }
        return subject.name
    }

    private var kindOptions: [String] {
        CalendarEventKind.selectableCases(for: appState.profile).map {
            $0.localizedName(language: appState.language, mode: appState.profile.mode)
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { isPresented = false }

            VStack(spacing: DS.spacingM) {
                Text(isEditing ? appState.loc("calendar.editEvent") : appState.loc("calendar.addEvent"))
                    .font(.headline)
                    .foregroundStyle(DS.textPrimary)

                VStack(alignment: .leading, spacing: 6) {
                    Text(appState.loc("calendar.titleLabel")).font(.caption).foregroundStyle(DS.textSecondary)
                    TextField(appState.loc("calendar.titleLabel"), text: $title)
                        .textFieldStyle(.roundedBorder)
                        .onChange(of: title) { _, newValue in
                            guard fieldsLoaded else { return }
                            if newValue != autoTitle() {
                                titleManuallyEdited = true
                            }
                        }
                }

                HStack(spacing: 12) {
                    selectionField(title: appState.loc("home.subject"), value: selectedSubjectName) {
                        showKindPicker = false
                        showSubjectListSheet = true
                    }
                    selectionField(
                        title: appState.loc("calendar.titleLabel"),
                        value: kind.localizedName(language: appState.language, mode: appState.profile.mode)
                    ) {
                        showSubjectListSheet = false
                        showKindPicker.toggle()
                    }
                }

                if isEditing {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(appState.loc("calendar.dateLabel")).font(.caption).foregroundStyle(DS.textSecondary)
                        DatePicker("", selection: $eventDate, displayedComponents: .date)
                            .labelsHidden()
                            .datePickerStyle(.compact)
                            .tint(DS.accent)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(appState.loc("calendar.notesOptional")).font(.caption).foregroundStyle(DS.textSecondary)
                    TextField(appState.loc("calendar.notesOptional"), text: $notes)
                        .textFieldStyle(.roundedBorder)
                }

                HStack(spacing: 12) {
                    Button(appState.loc("common.cancel")) { isPresented = false }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: DS.radiusS))

                    Button(appState.loc("common.save")) { save() }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(DS.accent)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: DS.radiusS))
                }
            }
            .padding(DS.spacingM)
            .background(DS.card)
            .clipShape(RoundedRectangle(cornerRadius: DS.radiusL))
            .overlay(RoundedRectangle(cornerRadius: DS.radiusL).stroke(DS.border))
            .padding(.horizontal, 24)
            .frame(maxWidth: 420)

            if showKindPicker {
                CompactPickerOverlay(
                    title: appState.loc("calendar.titleLabel"),
                    options: kindOptions,
                    selected: kind.localizedName(language: appState.language, mode: appState.profile.mode),
                    onSelect: { name in
                        if let match = CalendarEventKind.selectableCases(for: appState.profile).first(where: {
                            $0.localizedName(language: appState.language, mode: appState.profile.mode) == name
                        }) {
                            kind = match
                            updateAutoTitle()
                        }
                        showKindPicker = false
                    },
                    onDismiss: { showKindPicker = false }
                )
            }
        }
        .sheet(isPresented: $showSubjectListSheet) {
            EventSubjectPickerSheet(
                selectedSubjectId: $selectedSubjectId,
                onSelect: {
                    updateAutoTitle()
                }
            )
        }
        .onAppear {
            loadFields()
            fieldsLoaded = true
        }
    }

    private func autoTitle() -> String {
        let kindName = kind.localizedName(language: appState.language, mode: appState.profile.mode)
        guard let subjectId = selectedSubjectId,
              let subject = appState.data.subjects.first(where: { $0.id == subjectId }) else {
            return kindName
        }
        return "\(subject.name) - \(kindName)"
    }

    private func selectionField(title: String, value: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(DS.textSecondary)
            Button(action: action) {
                Text(value)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(DS.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: DS.radiusS))
                    .overlay(RoundedRectangle(cornerRadius: DS.radiusS).stroke(DS.border))
            }
            .buttonStyle(.plain)
        }
    }

    private func loadFields() {
        if let event = editingEvent {
            title = event.title
            selectedSubjectId = event.subjectId
            kind = event.kind
            if !CalendarEventKind.selectableCases(for: appState.profile).contains(kind),
               kind != .pruefung,
               kind != .muendlich {
                kind = CalendarEventKind.selectableCases(for: appState.profile).first ?? .sonstiges
            }
            notes = event.notes
            eventDate = event.date
            titleManuallyEdited = true
        } else {
            selectedSubjectId = appState.data.subjects.first?.id
            eventDate = preselectedDate
            titleManuallyEdited = false
            updateAutoTitle()
        }
    }

    private func updateAutoTitle() {
        guard !titleManuallyEdited else { return }
        title = autoTitle()
    }

    private func save() {
        let kindName = kind.localizedName(language: appState.language, mode: appState.profile.mode)
        let subject = selectedSubjectId.flatMap { id in appState.data.subjects.first { $0.id == id } }
        let resolvedTitle = title.trimmingCharacters(in: .whitespaces).isEmpty
            ? (subject.map { "\($0.name) - \(kindName)" } ?? kindName)
            : title.trimmingCharacters(in: .whitespaces)

        let eventDate = Calendar.current.startOfDay(for: self.eventDate)

        if var existing = editingEvent {
            existing.title = resolvedTitle
            existing.subjectId = selectedSubjectId
            existing.date = eventDate
            existing.kind = kind
            existing.hasSpecificTime = false
            existing.notes = notes
            existing.colorHex = kind.defaultColor
            appState.updateEvent(existing)
        } else {
            appState.addEvent(CalendarEvent(
                title: resolvedTitle,
                subjectId: selectedSubjectId,
                date: eventDate,
                colorHex: kind.defaultColor,
                notes: notes,
                kind: kind,
                hasSpecificTime: false
            ))
        }
        isPresented = false
    }
}

struct EventSubjectPickerSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedSubjectId: UUID?
    var onSelect: () -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(appState.data.subjects) { subject in
                    Button {
                        selectedSubjectId = subject.id
                        onSelect()
                        dismiss()
                    } label: {
                        HStack {
                            Text(subject.name)
                                .foregroundStyle(DS.textPrimary)
                            Spacer()
                            if selectedSubjectId == subject.id {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(DS.accent)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(DS.bg)
            .navigationTitle(appState.loc("home.subject"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.cancel")) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
