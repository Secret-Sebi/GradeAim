import SwiftUI
import PhotosUI

struct AddAbsenceView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var preselectedDate: Date = Date()
    var editingRecord: AbsenceRecord?

    @State private var date = Date()
    @State private var isFullDay = false
    @State private var missedHours = 1
    @State private var reason = ""
    @State private var hasAttest = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var attestFileName: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Datum") {
                    DatePicker("Datum", selection: $date, displayedComponents: .date)
                }
                Section("Art") {
                    Toggle("Ganzer Fehltag", isOn: $isFullDay)
                    if !isFullDay {
                        Stepper("Fehlstunden: \(missedHours)", value: $missedHours, in: 1...10)
                    }
                }
                Section("Details") {
                    TextField("Grund (optional)", text: $reason)
                    Toggle("Attest vorhanden", isOn: $hasAttest)
                    if hasAttest {
                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            Label(attestFileName == nil ? "Attest hochladen" : "Attest ersetzen", systemImage: "doc.badge.plus")
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(DS.bg)
            .navigationTitle(editingRecord == nil ? "Fehlzeit eintragen" : "Fehlzeit bearbeiten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Speichern") { Task { await save() } } }
            }
            .onAppear {
                date = preselectedDate
                if let record = editingRecord {
                    date = record.date
                    isFullDay = record.isFullDay
                    missedHours = max(1, record.missedHours)
                    reason = record.reason
                    hasAttest = record.hasAttest
                    attestFileName = record.attestFileName
                }
            }
            .onChange(of: selectedPhoto) { _, item in
                guard let item else { return }
                Task { await importAttest(from: item) }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func importAttest(from item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self) else { return }
        let name = "attest_\(UUID().uuidString).jpg"
        try? AttestStorage.save(data: data, fileName: name)
        attestFileName = name
    }

    private func save() async {
        var record = editingRecord ?? AbsenceRecord(date: date)
        record.date = date
        record.isFullDay = isFullDay
        record.missedHours = isFullDay ? 0 : missedHours
        record.reason = reason
        record.hasAttest = hasAttest
        record.attestFileName = hasAttest ? attestFileName : nil

        if editingRecord != nil {
            appState.updateAbsence(record)
        } else {
            appState.addAbsence(record)
        }
        dismiss()
    }
}
