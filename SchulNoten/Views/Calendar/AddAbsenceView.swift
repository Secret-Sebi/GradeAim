import SwiftUI

struct AddAbsenceView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var preselectedDate: Date = Date()
    var editingRecord: AbsenceRecord?

    @State private var reason = ""
    @State private var hasAttest = false

    var body: some View {
        NavigationStack {
            Form {
                Section(appState.loc("calendar.details")) {
                    TextField(appState.loc("calendar.reasonOptional"), text: $reason)
                }
            }
            .scrollContentBackground(.hidden)
            .background(DS.bg)
            .navigationTitle(editingRecord == nil
                             ? appState.loc("calendar.addAbsence")
                             : appState.loc("calendar.editAbsence"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(appState.loc("common.cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(appState.loc("common.save")) { save() } }
            }
            .onAppear {
                if let record = editingRecord {
                    reason = record.reason
                    hasAttest = record.hasAttest
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save() {
        let date = Calendar.current.startOfDay(for: preselectedDate)
        var record = editingRecord ?? AbsenceRecord(date: date)
        record.date = date
        record.isFullDay = true
        record.missedHours = 0
        record.reason = reason
        record.hasAttest = hasAttest
        record.attestFileName = hasAttest ? record.attestFileName : nil

        if editingRecord != nil {
            appState.updateAbsence(record)
        } else if appState.hasFullDayAbsence(on: date) {
            return
        } else {
            appState.addAbsence(record)
        }
        dismiss()
    }
}

struct AbsenceDaysListView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let selectedDate: Date
    let onAddAbsence: () -> Void

    private var fullDayAbsences: [AbsenceRecord] {
        appState.data.absences
            .filter(\.isFullDay)
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if fullDayAbsences.isEmpty {
                    Text(appState.loc("calendar.noAbsenceDays"))
                        .font(.subheadline)
                        .foregroundStyle(DS.textSecondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding()
                } else {
                    List {
                        ForEach(fullDayAbsences) { absence in
                            AbsenceRow(absence: absence)
                                .swipeActions {
                                    Button(role: .destructive) {
                                        appState.deleteAbsence(absence)
                                    } label: {
                                        Label(appState.loc("common.delete"), systemImage: "trash")
                                    }
                                    .tint(AppTheme.danger)
                                }
                        }
                    }
                    .scrollContentBackground(.hidden)
                }

                Button {
                    onAddAbsence()
                } label: {
                    Text(appState.loc("calendar.addAbsence"))
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.glowAccent.opacity(0.15))
                        .foregroundStyle(AppTheme.glowAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .padding()
            }
            .background(DS.bg)
            .navigationTitle(appState.loc("calendar.absenceDays"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(appState.loc("common.done")) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct AbsenceRow: View {
    @Environment(AppState.self) private var appState
    let absence: AbsenceRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: absence.hasAttest ? "doc.text.fill" : "person.fill.xmark")
                .foregroundStyle(DS.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(absence.date.formatted(date: .complete, time: .omitted))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(DS.textPrimary)
                if !absence.reason.isEmpty {
                    Text(absence.reason)
                        .font(.caption)
                        .foregroundStyle(DS.textSecondary)
                }
                if absence.hasAttest {
                    Text(appState.loc("calendar.attestPresent"))
                        .font(.caption2)
                        .foregroundStyle(DS.textSecondary)
                }
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }
}
