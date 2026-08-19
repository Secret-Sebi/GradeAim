import SwiftUI
import PhotosUI

struct ReportCardScanView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isProcessing = false
    @State private var scanResult: ZeugnisScanResult?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DS.spacingM) {
                    Text("Halbjahreszeugnis fotografieren. Die App erkennt Fächer und Punkte – du bestätigst vor dem Speichern.")
                        .font(.subheadline)
                        .foregroundStyle(DS.textSecondary)

                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label("Zeugnis scannen", systemImage: "doc.text.viewfinder")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(DS.accent.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: DS.radiusM))
                    }
                    .onChange(of: selectedPhoto) { _, item in
                        Task { await process(item) }
                    }

                    if isProcessing { ProgressView("Analysiere Zeugnis…") }

                    if let result = scanResult {
                        if let label = result.detectedHalbjahrLabel {
                            Text("Erkanntes Halbjahr: \(label)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(DS.accent)
                        }

                        previewTable(result)

                        Button("Noten übernehmen") { confirmImport() }
                            .buttonStyle(DSPrimaryButton())
                    }
                }
                .padding()
            }
            .background(DS.bg)
            .navigationTitle("Zeugnis scannen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Schließen") { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func previewTable(_ result: ZeugnisScanResult) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("Fach").frame(maxWidth: .infinity, alignment: .leading)
                Text("Punkte").frame(width: 60)
                Text("HJ").frame(width: 50)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(DS.textSecondary)
            .padding(.vertical, 8)

            ForEach(result.rows.indices, id: \.self) { index in
                let row = result.rows[index]
                HStack {
                    VStack(alignment: .leading) {
                        Text(row.subjectName).foregroundStyle(DS.textPrimary)
                        if row.confidence == .low {
                            Text("Unsicher").font(.caption2).foregroundStyle(AppTheme.warning)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Stepper(
                        value: Binding(
                            get: { scanResult?.rows[index].points ?? 0 },
                            set: { newValue in
                                guard var result = scanResult else { return }
                                result.rows[index].points = newValue
                                scanResult = result
                            }
                        ),
                        in: 0...15
                    ) {
                        Text("\(scanResult?.rows[index].points ?? 0) Pkt.")
                    }
                    .frame(width: 80)

                    Text(row.halbjahrLabel ?? "–")
                        .font(.caption)
                        .frame(width: 50)
                }
                .padding(.vertical, 6)
                Divider().background(DS.border)
            }
        }
        .darkCard()
    }

    private func process(_ item: PhotosPickerItem?) async {
        guard let item, let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }
        isProcessing = true
        defer { isProcessing = false }
        let lines = await DocumentScanService.recognizeText(from: image)
        scanResult = DocumentScanService.parseZeugnis(lines: lines, subjects: appState.data.subjects)
    }

    private func confirmImport() {
        guard let result = scanResult else { return }
        for row in result.rows {
            guard let points = row.points else { continue }
            let subjectId: UUID
            if let matched = row.matchedSubjectId {
                subjectId = matched
            } else if let existing = appState.data.subjects.first(where: { $0.name == row.subjectName }) {
                subjectId = existing.id
            } else {
                let newSubject = Subject(name: row.subjectName)
                appState.addSubject(newSubject)
                subjectId = newSubject.id
            }
            appState.addGrade(Grade(
                subjectId: subjectId,
                points: points,
                type: .sonstige,
                date: Date(),
                halbjahr: row.halbjahrId ?? appState.data.currentHalbjahr
            ))
        }
        dismiss()
    }
}
