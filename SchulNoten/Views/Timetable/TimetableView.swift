import SwiftUI

struct TimetableView: View {
    @Environment(AppState.self) private var appState
    @State private var isEditing = false
    @State private var selectedCell: (slotId: UUID, weekday: Weekday)?
    @State private var showSubjectPicker = false
    @State private var editingSlots: [TimeSlot] = []

    private let weekdays = Weekday.allCases

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                editModeBar
                ScrollView([.horizontal, .vertical]) {
                    VStack(alignment: .leading, spacing: 0) {
                        headerRow
                        ForEach(lessonSlots) { slot in
                            slotRow(slot)
                        }
                        if isEditing {
                            Button {
                                editingSlots = TimetableLogic.addSlot(editingSlots)
                            } label: {
                                Label("Block hinzufügen", systemImage: "plus.circle")
                                    .font(.caption)
                                    .foregroundStyle(DS.accent)
                            }
                            .padding(.top, 8)
                        }
                    }
                    .padding()
                }
            }
            .background(DS.bg)
            .navigationTitle("Stundenplan")
            .onChange(of: isEditing) { _, editing in
                if editing {
                    editingSlots = appState.data.timetable.slots.isEmpty
                        ? TimeSlot.defaultLessonSlots
                        : appState.data.timetable.slots
                }
            }
            .sheet(isPresented: $showSubjectPicker) {
                SubjectPickerSheet(
                    selectedCell: selectedCell,
                    onSelect: assignSubject,
                    onAddSubject: { name in
                        let subject = Subject(name: name)
                        appState.addSubject(subject)
                        if let cell = selectedCell {
                            assignSubject(subject.id, cell: cell)
                        }
                    }
                )
            }
        }
    }

    private var editModeBar: some View {
        HStack {
            if isEditing {
                Text("Bearbeitungsmodus")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DS.accent)
            }
            Spacer()
            Button(isEditing ? "Fertig" : "Bearbeiten") {
                withAnimation(.spring(response: 0.3)) {
                    if isEditing { saveSlotEdits() }
                    isEditing.toggle()
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(DS.accent)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private var lessonSlots: [TimeSlot] {
        let slots = isEditing ? editingSlots : appState.data.timetable.slots
        return slots.filter { !$0.isBreak }
    }

    private var headerRow: some View {
        HStack(spacing: 0) {
            Text("Zeit")
                .font(.caption.weight(.semibold))
                .foregroundStyle(DS.textSecondary)
                .frame(width: 72, alignment: .leading)
            ForEach(weekdays) { day in
                Text(day.shortName)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(DS.textPrimary)
                    .frame(width: 88)
            }
            if isEditing { Color.clear.frame(width: 32) }
        }
        .padding(.bottom, 8)
    }

    private func slotRow(_ slot: TimeSlot) -> some View {
        HStack(spacing: 0) {
            if isEditing {
                VStack(spacing: 2) {
                    Stepper("", value: bindingForSlot(slot.id, keyPath: \.startMinutes), in: 360...1320, step: 5)
                        .labelsHidden()
                    Text(TimeSlot.format(slot.startMinutes))
                        .font(.system(size: 9, design: .monospaced))
                    Text("–")
                        .font(.caption2)
                        .foregroundStyle(DS.textSecondary)
                    Stepper("", value: bindingForSlot(slot.id, keyPath: \.endMinutes), in: 360...1320, step: 5)
                        .labelsHidden()
                    Text(TimeSlot.format(slot.endMinutes))
                        .font(.system(size: 9, design: .monospaced))
                }
                .frame(width: 72)
            } else {
                Text(slot.label)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(DS.textSecondary)
                    .frame(width: 72, alignment: .leading)
                    .padding(.vertical, 12)
            }

            ForEach(weekdays) { day in
                cellView(slot: slot, weekday: day)
            }

            if isEditing {
                Button { editingSlots = TimetableLogic.removeSlot(editingSlots, id: slot.id) } label: {
                    Image(systemName: "minus.circle.fill").foregroundStyle(.red.opacity(0.8))
                }
                .frame(width: 32)
            }
        }
    }

    private func bindingForSlot(_ id: UUID, keyPath: WritableKeyPath<TimeSlot, Int>) -> Binding<Int> {
        Binding(
            get: { editingSlots.first(where: { $0.id == id })?[keyPath: keyPath] ?? 0 },
            set: { newValue in
                guard let index = editingSlots.firstIndex(where: { $0.id == id }) else { return }
                editingSlots[index][keyPath: keyPath] = newValue
                editingSlots = TimetableLogic.normalize(editingSlots)
            }
        )
    }

    private func cellView(slot: TimeSlot, weekday: Weekday) -> some View {
        let subjectId = appState.data.timetable.subjectId(slotId: slot.id, weekday: weekday)
        let subject = appState.data.subjects.first { $0.id == subjectId }

        return Button {
            guard isEditing else { return }
            selectedCell = (slot.id, weekday)
            showSubjectPicker = true
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: DS.radiusS)
                    .fill(subject != nil ? subject!.color.opacity(0.25) : Color.white.opacity(0.04))
                    .overlay(RoundedRectangle(cornerRadius: DS.radiusS).stroke(subject?.color.opacity(0.5) ?? DS.border, lineWidth: 1))
                if let subject {
                    Text(subject.name)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(DS.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .padding(4)
                } else if isEditing {
                    Image(systemName: "plus").font(.caption).foregroundStyle(DS.textSecondary)
                }
            }
            .frame(width: 84, height: 52)
            .padding(2)
            .editShake(isActive: isEditing)
        }
        .buttonStyle(.plain)
        .disabled(!isEditing)
    }

    private func assignSubject(_ subjectId: UUID?, cell: (slotId: UUID, weekday: Weekday)) {
        var timetable = appState.data.timetable
        timetable.assignments.removeAll { $0.slotId == cell.slotId && $0.weekday == cell.weekday }
        if let subjectId {
            timetable.assignments.append(TimetableAssignment(slotId: cell.slotId, weekday: cell.weekday, subjectId: subjectId))
        }
        appState.updateTimetable(timetable)
    }

    private func saveSlotEdits() {
        var timetable = appState.data.timetable
        let removed = Set(timetable.slots.map(\.id)).subtracting(editingSlots.map(\.id))
        for id in removed {
            timetable.assignments = TimetableLogic.remapAssignments(timetable.assignments, removedSlotId: id)
        }
        timetable.slots = TimetableLogic.normalize(editingSlots)
        appState.updateTimetable(timetable)
    }
}

struct SubjectPickerSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let selectedCell: (slotId: UUID, weekday: Weekday)?
    let onSelect: (UUID?, (slotId: UUID, weekday: Weekday)) -> Void
    let onAddSubject: (String) -> Void

    @State private var newSubjectName = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Fach auswählen") {
                    Button("Leer lassen") {
                        if let cell = selectedCell { onSelect(nil, cell) }
                        dismiss()
                    }
                    ForEach(appState.data.subjects) { subject in
                        Button {
                            if let cell = selectedCell { onSelect(subject.id, cell) }
                            dismiss()
                        } label: {
                            HStack {
                                Circle().fill(subject.color).frame(width: 10, height: 10)
                                Text(subject.name).foregroundStyle(DS.textPrimary)
                            }
                        }
                    }
                }
                Section("Neues Fach") {
                    HStack {
                        TextField("Fachname", text: $newSubjectName)
                        Button("Anlegen") {
                            guard !newSubjectName.isEmpty else { return }
                            onAddSubject(newSubjectName)
                            dismiss()
                        }
                        .disabled(newSubjectName.isEmpty)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(DS.bg)
            .navigationTitle("Fach wählen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
    }
}
