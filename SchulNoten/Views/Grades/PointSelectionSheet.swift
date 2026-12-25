import SwiftUI

/// Gemeinsame 1–6-Notenauswahl wie bei Schulaufgabe/Test (Regular Mode).
struct RegularGradeSelectionGrid: View {
    @Environment(AppState.self) private var appState

    let scale: GradingScale
    var onSelect: (Int?, Bool) -> Void
    var onClearPlaceholder: () -> Void

    private var gridValues: [Int] {
        if scale.higherIsBetter {
            return Array(1...Int(scale.max))
        }
        return scale.regularPickerGridValues
    }

    private let columns = Array(repeating: GridItem(.flexible(minimum: 0, maximum: .infinity), spacing: 10), count: 3)
    private let cellHeight: CGFloat = 50

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                ungradedButton
                if scale.higherIsBetter {
                    pointButton(0)
                }
                PointSelectionDashedPlaceholder(
                    title: appState.loc("points.empty"),
                    cellHeight: cellHeight,
                    action: onClearPlaceholder
                )
            }

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(gridValues, id: \.self) { value in
                    pointButton(value)
                }
            }
        }
    }

    private var ungradedButton: some View {
        Button {
            onSelect(nil, true)
        } label: {
            Text("/")
                .font(.headline.bold())
                .foregroundStyle(AppTheme.secondaryText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppTheme.cardBorder, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, minHeight: cellHeight, maxHeight: cellHeight)
    }

    private func pointButton(_ value: Int) -> some View {
        Button {
            onSelect(value, false)
        } label: {
            Text("\(value)")
                .font(.headline.bold())
                .monospacedDigit()
                .minimumScaleFactor(0.75)
                .lineLimit(1)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    AppTheme.selectionButtonBackground(
                        value: value,
                        scale: scale,
                        cornerRadius: 12,
                        glowWhenAchieved: false
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(
                    color: AppTheme.selectionShadowColor(
                        value: value,
                        scale: scale,
                        glowWhenAchieved: false
                    ),
                    radius: 8
                )
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, minHeight: cellHeight, maxHeight: cellHeight)
    }
}

struct PointSelectionSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let subject: Subject
    var editingGrade: Grade?
    let gradeType: GradeType

    private var halbjahr: Int { appState.data.currentHalbjahr }
    private var scale: GradingScale { appState.gradingScale }
    private var performanceTitle: String {
        if gradeType == .klausur {
            return AssessmentTerminology.mainAssessmentTitle(language: appState.language, mode: appState.profile.mode)
        }
        return gradeType.localizedName(language: appState.language)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text(subject.name)
                    .font(.headline)
                    .foregroundStyle(AppTheme.primaryText)
                Text(performanceTitle)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)

                RegularGradeSelectionGrid(scale: scale) { points, isUngraded in
                    save(points: points, isUngraded: isUngraded)
                } onClearPlaceholder: {
                    resetToPlaceholder()
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(AppTheme.screenBackground)
            .navigationTitle(appState.loc("points.choose"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.cancel")) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save(points: Int?, isUngraded: Bool) {
        guard halbjahr == appState.data.currentHalbjahr else { return }

        if gradeType == .klausur,
           appState.isAbiturMode,
           GradeCalculator.hasKlausur(subject: subject, halbjahr: halbjahr, grades: appState.data.grades),
           editingGrade?.type != .klausur {
            return
        }

        if var existing = editingGrade {
            existing.points = points
            existing.isUngraded = isUngraded
            existing.halbjahr = halbjahr
            appState.updateGrade(existing)
        } else {
            appState.addGrade(Grade(
                subjectId: subject.id,
                points: points,
                isUngraded: isUngraded,
                type: gradeType,
                halbjahr: halbjahr
            ))
        }
        dismiss()
    }

    private func resetToPlaceholder() {
        guard halbjahr == appState.data.currentHalbjahr else { return }

        if var existing = editingGrade {
            existing.points = nil
            existing.isUngraded = false
            existing.halbjahr = halbjahr
            appState.updateGrade(existing)
        }
        dismiss()
    }
}
