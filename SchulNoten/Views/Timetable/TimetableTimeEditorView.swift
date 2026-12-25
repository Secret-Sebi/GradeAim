import SwiftUI

struct TimetableTimeEditorView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @Binding var slots: [TimeSlot]
    @Binding var assignments: [TimetableAssignment]

    @State private var selectedSlotIds: Set<UUID> = []

    private var lessonSlots: [TimeSlot] {
        slots.filter { !$0.isBreak }.sorted { $0.startMinutes < $1.startMinutes }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(appState.loc("timetable.timeEditorHint"))
                        .font(.caption)
                        .foregroundStyle(DS.textSecondary)

                    ForEach(lessonSlots) { slot in
                        slotEditorRow(slot)
                    }

                    if selectedSlotIds.count >= 2 {
                        Button {
                            mergeSelectedSlots()
                        } label: {
                            Label(appState.loc("timetable.mergeBlocks"), systemImage: "rectangle.merge")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(AppTheme.glowAccent.opacity(0.15))
                                .foregroundStyle(AppTheme.glowAccent)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .background(DS.bg)
            .navigationTitle(appState.loc("timetable.changeTimes"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(appState.loc("common.save")) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func slotEditorRow(_ slot: TimeSlot) -> some View {
        let isSelected = selectedSlotIds.contains(slot.id)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button {
                    toggleSelection(slot.id)
                } label: {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isSelected ? DS.accent : DS.textSecondary)
                }
                .buttonStyle(.plain)

                Text(slot.label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DS.textPrimary)
                Spacer()
            }

            HStack(spacing: 12) {
                timePicker(
                    title: appState.loc("timetable.startTime"),
                    minutes: bindingForSlot(slot.id, keyPath: \.startMinutes)
                )
                timePicker(
                    title: appState.loc("timetable.endTime"),
                    minutes: bindingForSlot(slot.id, keyPath: \.endMinutes)
                )
            }
        }
        .padding(12)
        .background(DS.card)
        .clipShape(RoundedRectangle(cornerRadius: DS.radiusM))
        .overlay(RoundedRectangle(cornerRadius: DS.radiusM).stroke(DS.border))
    }

    private func timePicker(title: String, minutes: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(DS.textSecondary)
            DatePicker(
                "",
                selection: dateBinding(for: minutes),
                displayedComponents: .hourAndMinute
            )
            .labelsHidden()
            .datePickerStyle(.compact)
            .tint(DS.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func bindingForSlot(_ id: UUID, keyPath: WritableKeyPath<TimeSlot, Int>) -> Binding<Int> {
        Binding(
            get: { slots.first(where: { $0.id == id })?[keyPath: keyPath] ?? 0 },
            set: { newValue in
                guard let index = slots.firstIndex(where: { $0.id == id }) else { return }
                slots[index][keyPath: keyPath] = newValue
                slots = TimetableLogic.normalize(slots)
            }
        )
    }

    private func dateBinding(for minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                let cal = Calendar.current
                let start = cal.startOfDay(for: Date())
                return cal.date(byAdding: .minute, value: minutes.wrappedValue, to: start) ?? start
            },
            set: { newDate in
                let cal = Calendar.current
                let start = cal.startOfDay(for: newDate)
                minutes.wrappedValue = cal.dateComponents([.minute], from: start, to: newDate).minute ?? 0
            }
        )
    }

    private func toggleSelection(_ id: UUID) {
        if selectedSlotIds.contains(id) {
            selectedSlotIds.remove(id)
        } else {
            selectedSlotIds.insert(id)
        }
    }

    private func mergeSelectedSlots() {
        let result = TimetableLogic.mergeConsecutiveSlots(
            slots,
            selectedIds: selectedSlotIds,
            assignments: assignments
        )
        slots = result.slots
        assignments = result.assignments
        selectedSlotIds.removeAll()
    }
}
