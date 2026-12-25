import SwiftUI
import PhotosUI

struct ReportCardScanView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isProcessing = false
    @State private var scanResult: ZeugnisScanResult?
    @State private var scanButtonTitle = ""
    @State private var scanIntroTitle = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DS.spacingM) {
                    Text(scanIntroTitle.isEmpty ? appState.loc("onboarding.scanReport") : scanIntroTitle)
                        .font(.subheadline)
                        .foregroundStyle(DS.textSecondary)

                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label(scanButtonTitle, systemImage: "doc.text.viewfinder")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(DS.accent.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: DS.radiusM))
                    }
                    .disabled(scanButtonTitle.isEmpty)
                    .onChange(of: selectedPhoto) { _, item in
                        Task { await process(item) }
                    }

                    if isProcessing { ProgressView(appState.loc("onboarding.scanReportButton")) }

                    if let result = scanResult {
                        if let label = result.detectedHalbjahrLabel {
                            Text(appState.loc("onboarding.detectedHalbjahr", label))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(DS.accent)
                        }

                        previewTable(result)

                        Button(appState.loc("onboarding.importGrades")) { confirmImport() }
                            .buttonStyle(DSPrimaryButton())
                    }
                }
                .padding()
            }
            .background(DS.bg)
            .navigationTitle(appState.loc("onboarding.scanReportTitle"))
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                scanIntroTitle = appState.loc("onboarding.scanReport")
                scanButtonTitle = appState.loc("onboarding.scanReportButton")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(appState.loc("common.close")) { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func previewTable(_ result: ZeugnisScanResult) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(appState.loc("onboarding.subjectColumn")).frame(maxWidth: .infinity, alignment: .leading)
                Text(appState.loc("onboarding.pointsColumn")).frame(width: 60)
                Text(appState.loc("onboarding.halbjahrColumn")).frame(width: 50)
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
                            Text(appState.loc("onboarding.uncertain")).font(.caption2).foregroundStyle(AppTheme.warning)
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
                        Text(appState.loc("onboarding.pointsShort", scanResult?.rows[index].points ?? 0))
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
