import SwiftUI

struct RealschuleGraduationSubjectPickerSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let slotId: String
    let candidates: [Subject]

    private var availableSubjects: [Subject] {
        let assignedElsewhere = appState.assignedRealschuleFinalExamSubjectIds(excludingSlotId: slotId)
        return candidates.filter { subject in
            !assignedElsewhere.contains(subject.id) || appState.canShareRealschuleExamSubject(slotId: slotId, subjectId: subject.id)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if availableSubjects.isEmpty {
                        Text(appState.loc("abi.noSubjects"))
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .padding()
                    } else {
                        ForEach(availableSubjects) { subject in
                            Button {
                                appState.assignRealschuleFinalExamSubject(slotId: slotId, subjectId: subject.id)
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

struct RealschuleGraduationGradeSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let slot: RealschuleFinalExamSlot
    let component: GraduationExamComponentTemplate

    private let scale = GradingScale.regular

    private var subjectName: String {
        slot.subjectId
            .flatMap { id in appState.data.subjects.first { $0.id == id }?.name }
            ?? appState.loc(component.localizationTitleKey)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text(subjectName)
                    .font(.headline)
                    .foregroundStyle(AppTheme.primaryText)
                if component.usesMultiPartGrading {
                    Text(appState.loc("realschule.exams.gradeTitle"))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }

                if component.usesMultiPartGrading {
                    multipartSections
                } else {
                    RegularGradeSelectionGrid(scale: scale) { points, isUngraded in
                        applySelection(points: points, isUngraded: isUngraded)
                        dismiss()
                    } onClearPlaceholder: {
                        appState.setRealschuleFinalExamGradeSelection(
                            slotId: slot.id,
                            gradePoints: nil,
                            isUngraded: false
                        )
                        dismiss()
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

    private var multipartSections: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(component.parts, id: \.id) { part in
                VStack(alignment: .leading, spacing: 8) {
                    Text(appState.loc(part.localizationTitleKey))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                    RegularGradeSelectionGrid(scale: scale) { points, isUngraded in
                        if isUngraded {
                            appState.updateRealschuleFinalExamPartGrade(slotId: slot.id, partId: part.id, grade: nil)
                        } else if let points {
                            appState.updateRealschuleFinalExamPartGrade(
                                slotId: slot.id,
                                partId: part.id,
                                grade: Double(points)
                            )
                        } else {
                            appState.updateRealschuleFinalExamPartGrade(slotId: slot.id, partId: part.id, grade: nil)
                        }
                    } onClearPlaceholder: {
                        appState.updateRealschuleFinalExamPartGrade(slotId: slot.id, partId: part.id, grade: nil)
                    }
                }
            }

            if RealschuleGraduationExamCalculator.resolvedGrade(for: slot, component: component) != nil {
                Button(appState.loc("common.done")) { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.accent)
            }
        }
    }

    private func applySelection(points: Int?, isUngraded: Bool) {
        if isUngraded {
            appState.setRealschuleFinalExamGradeSelection(slotId: slot.id, gradePoints: nil, isUngraded: true)
        } else if let points {
            appState.setRealschuleFinalExamGradeSelection(
                slotId: slot.id,
                gradePoints: Double(points),
                isUngraded: false
            )
        } else {
            appState.setRealschuleFinalExamGradeSelection(slotId: slot.id, gradePoints: nil, isUngraded: false)
        }
    }
}
