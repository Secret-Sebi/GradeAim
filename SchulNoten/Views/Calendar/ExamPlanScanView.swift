import SwiftUI
import PhotosUI

struct ExamPlanScanView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isProcessing = false
    @State private var scanResult: ExamPlanScanResult?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DS.spacingM) {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label("Prüfungsplan fotografieren", systemImage: "camera.viewfinder")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(DS.accent.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: DS.radiusM))
                    }
                    .onChange(of: selectedPhoto) { _, item in
                        Task { await process(item) }
                    }

                    if isProcessing { ProgressView("Analysiere Prüfungsplan…") }

                    if let result = scanResult {
                        Text("Erkannte Termine – bitte prüfen")
                            .font(.headline)
                            .foregroundStyle(DS.textPrimary)

                        ForEach(result.rows.indices, id: \.self) { index in
                            examRowBinding(index: index)
                        }

                        Button("Termine übernehmen") {
                            confirmImport()
                        }
                        .buttonStyle(DSPrimaryButton())
                    }
                }
                .padding()
            }
            .background(DS.bg)
            .navigationTitle("Prüfungsplan scannen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Schließen") { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func examRowBinding(index: Int) -> some View {
        if let result = scanResult {
            let row = result.rows[index]
            DSCard {
                VStack(alignment: .leading, spacing: 8) {
                    Toggle(isOn: bindingForRow(index)) {
                        Text(row.title).foregroundStyle(DS.textPrimary)
                    }
                    if row.confidence == .low {
                        Label("Unsicher erkannt", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.warning)
                    }
                    if let date = row.date {
                        Text(date.formatted(date: .complete, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(DS.textSecondary)
                    } else {
                        Text("Datum fehlt – bitte manuell im Kalender ergänzen")
                            .font(.caption)
                            .foregroundStyle(AppTheme.warning)
                    }
                }
            }
        }
    }

    private func bindingForRow(_ index: Int) -> Binding<Bool> {
        Binding(
            get: { scanResult?.rows[index].isSelected ?? false },
            set: { newValue in
                guard var result = scanResult else { return }
                result.rows[index].isSelected = newValue
                scanResult = result
            }
        )
    }

    private func process(_ item: PhotosPickerItem?) async {
        guard let item, let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }
        isProcessing = true
        defer { isProcessing = false }
        let lines = await DocumentScanService.recognizeText(from: image)
        scanResult = DocumentScanService.parseExamPlan(lines: lines, subjects: appState.data.subjects)
    }

    private func confirmImport() {
        guard let result = scanResult else { return }
        for row in result.rows where row.isSelected {
            guard let date = row.date else { continue }
            appState.addEvent(CalendarEvent(
                title: row.title,
                subjectId: row.matchedSubjectId,
                date: date,
                colorHex: row.colorHex,
                kind: row.kind,
                hasSpecificTime: true
            ))
        }
        Task { await SmartNotificationService.reschedule(appState: appState) }
        dismiss()
    }
}
