import SwiftUI

struct AbiSubjectPickerSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let slotId: String

    private var availableSubjects: [Subject] {
        let assignedElsewhere = appState.assignedAbiSubjectIds(excludingSlotId: slotId)
        return appState.data.subjects.filter { !assignedElsewhere.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if appState.data.subjects.isEmpty {
                        Text(appState.loc("abi.noSubjects"))
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .padding()
                    } else {
                        ForEach(availableSubjects) { subject in
                            Button {
                                appState.assignAbiSubject(slotId: slotId, subjectId: subject.id)
                                dismiss()
                            } label: {
                                HStack {
                                    Circle()
                                        .fill(subject.color)
                                        .frame(width: 10, height: 10)
                                    Text(subject.name)
                                        .foregroundStyle(AppTheme.primaryText)
                                    Spacer()
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 12)
                                .background(AppTheme.cardBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding()
            }
            .background(AppTheme.screenBackground)
            .navigationTitle(appState.loc("abi.chooseSubjectTitle"))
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

struct AbiPointSelectionSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let slot: AbiExamSlot

    private let columns = Array(repeating: GridItem(.flexible(minimum: 0, maximum: .infinity), spacing: 10), count: 3)
    private let cellHeight: CGFloat = 50

    private var subjectName: String {
        slot.subjectId
            .flatMap { id in appState.data.subjects.first { $0.id == id }?.name }
            ?? appState.loc("abi.exams")
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text(subjectName)
                    .font(.headline)
                    .foregroundStyle(AppTheme.primaryText)

                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        ungradedButton
                        pointButton(0)
                        PointSelectionDashedPlaceholder(
                            title: appState.loc("points.empty"),
                            cellHeight: cellHeight,
                            action: resetToPlaceholder
                        )
                    }

                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(1...15, id: \.self) { value in
                            pointButton(value)
                        }
                    }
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

    private var ungradedButton: some View {
        Button {
            save(points: nil, isUngraded: true)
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
            save(points: value, isUngraded: false)
        } label: {
            Text("\(value)")
                .font(.headline.bold())
                .monospacedDigit()
                .minimumScaleFactor(0.75)
                .lineLimit(1)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AppTheme.abiPointSelectionButtonBackground(points: value, cornerRadius: 12))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: AppTheme.abiPointSelectionShadowColor(for: value), radius: 8)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, minHeight: cellHeight, maxHeight: cellHeight)
    }

    private func save(points: Int?, isUngraded: Bool) {
        var updated = slot
        updated.points = points
        updated.isUngraded = isUngraded
        appState.updateAbiExam(updated)
        dismiss()
    }

    private func resetToPlaceholder() {
        var updated = slot
        updated.points = nil
        updated.isUngraded = false
        appState.updateAbiExam(updated)
        dismiss()
    }
}

struct AbiColorPickerSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let slot: AbiExamSlot

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 6)

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(appState.loc("abi.chooseColor"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Subject.presetColors, id: \.self) { hex in
                        Button {
                            var updated = slot
                            updated.colorHex = hex
                            appState.updateAbiExam(updated)
                            dismiss()
                        } label: {
                            Circle()
                                .fill(Color(hex: hex) ?? AppTheme.accent)
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Circle()
                                        .stroke(
                                            slot.colorHex == hex ? Color.white.opacity(0.85) : Color.clear,
                                            lineWidth: 2
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(AppTheme.screenBackground)
            .navigationTitle(appState.loc("abi.color"))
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
