import SwiftUI

private enum RealschuleGraduationSheet: Identifiable {
    case subject(slotId: String, candidates: [Subject])
    case grade(slot: RealschuleFinalExamSlot, component: GraduationExamComponentTemplate)

    var id: String {
        switch self {
        case .subject(let slotId, _): return "subject.\(slotId)"
        case .grade(let slot, _): return "grade.\(slot.id)"
        }
    }
}

struct RealschuleExamsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.layoutContentWidth) private var layoutContentWidth
    @State private var activeSheet: RealschuleGraduationSheet?

    private var examConfig: RealschuleGraduationExamConfiguration {
        RealschuleGraduationExamProvider.resolve(profile: appState.profile)
    }

    private var slots: [RealschuleFinalExamSlot] {
        appState.data.realschuleFinalExams
    }

    private var examAverageStrict: Double? {
        RealschuleAbschlussCalculator.pruefungsDurchschnitt(slots: slots, config: examConfig)
    }

    private var examAverageDisplay: Double? {
        if examConfig.bundesland == .saarland {
            return examAverageStrict
        }
        return examAverageStrict ?? RealschuleGraduationExamCalculator.prognosticAverage(slots: slots, config: examConfig)
    }

    private var examAverage: Double? {
        examAverageDisplay
    }

    private var overallScore: Double? {
        RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots,
            config: examConfig,
            subjects: appState.data.subjects,
            grades: appState.data.grades
        )
    }

    private var boardMarks: [AbiBoardMark] {
        RealschuleGraduationExamCalculator.boardMarks(
            slots: slots,
            subjects: appState.data.subjects,
            config: examConfig
        )
    }

    private var boardSize: CGFloat {
        min(max(layoutContentWidth - 48, 220), 280)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerSection
                    examListSection
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .background(AppTheme.screenBackground)
            .navigationTitle(appState.loc("realschule.exams.title"))
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .subject(let slotId, let candidates):
                    RealschuleGraduationSubjectPickerSheet(slotId: slotId, candidates: candidates)
                case .grade(let slot, let component):
                    RealschuleGraduationGradeSheet(slot: slot, component: component)
                }
            }
        }
    }

    private var headerSection: some View {
        GraduationExamsHeaderSection(
            metrics: headerMetrics,
            showEinbringungen: examConfig.showEinbringungenUI,
            einbringungenCurrent: 0,
            einbringungenRequired: 0,
            boardMarks: boardMarks,
            boardSize: boardSize,
            boardGradingScale: .regular,
            footerHint: footerHint
        )
    }

    private var headerMetrics: [GraduationExamMetric] {
        var items: [GraduationExamMetric] = []
        items.append(
            GraduationExamMetric(
                id: "year",
                title: appState.loc("realschule.exams.yearAverage"),
                value: yearAverage
            )
        )
        items.append(
            GraduationExamMetric(
                id: "exam",
                title: appState.loc("realschule.exams.average"),
                value: examAverageDisplay
            )
        )
        items.append(
            GraduationExamMetric(
                id: "overall",
                title: appState.loc("realschule.exams.overallGrade"),
                value: overallScore,
                role: .overall
            )
        )
        return items
    }

    private var yearAverage: Double? {
        let values = appState.data.subjects.compactMap {
            RealschuleAbschlussCalculator.yearGrade(subject: $0, grades: appState.data.grades)
        }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    private var footerHint: String? {
        if overallScore != nil {
            return appState.loc("realschule.exams.abschlussHint")
        }
        guard RealschuleGraduationExamCalculator.allRequiredScored(slots: slots, config: examConfig),
              let average = examAverageStrict else {
            return examConfig.requiresOfficialVerification
                ? appState.loc("realschule.exams.verificationHint")
                : nil
        }
        return appState.loc("realschule.exams.completeHint", GradingScale.regular.formatGradeAverage(average))
    }

    private var examListSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(appState.loc("realschule.exams.title"))
                .font(.headline)

            Text(appState.loc(examConfig.displayNameKey))
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)

            ForEach(examConfig.components) { component in
                if let slot = slots.first(where: { $0.id == component.id }) {
                    examRow(slot: slot, component: component)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .darkCard()
    }

    private func examRow(slot: RealschuleFinalExamSlot, component: GraduationExamComponentTemplate) -> some View {
        RealschuleGraduationExamRow(
            slot: slot,
            component: component,
            isDeletable: component.isDeletable,
            onSelectSubject: {
                let candidates = RealschuleGraduationExamCalculator.subjectCandidates(
                    for: component,
                    subjects: appState.data.subjects,
                    bundesland: appState.profile.bundesland
                )
                activeSheet = .subject(slotId: slot.id, candidates: candidates)
            },
            onSelectGrade: {
                guard let current = appState.data.realschuleFinalExams.first(where: { $0.id == slot.id }) else { return }
                activeSheet = .grade(slot: current, component: component)
            },
            onDelete: {
                appState.clearRealschuleFinalExam(slotId: slot.id)
            }
        )
    }
}

private struct RealschuleGraduationExamRow: View {
    @Environment(AppState.self) private var appState

    let slot: RealschuleFinalExamSlot
    let component: GraduationExamComponentTemplate
    let isDeletable: Bool
    var onSelectSubject: () -> Void
    var onSelectGrade: () -> Void
    var onDelete: () -> Void

    @State private var offset: CGFloat = 0
    @State private var suppressTap = false
    private let deleteWidth: CGFloat = 72

    private var subject: Subject? {
        slot.subjectId.flatMap { id in appState.data.subjects.first { $0.id == id } }
    }

    private var needsSubjectPick: Bool {
        component.subjectSelection != .fixed && slot.subjectId == nil
    }

    private var displaySubjectName: String? {
        if needsSubjectPick { return nil }
        return subject?.name ?? component.fixedSubjectName
    }

    private var resolvedGrade: Double? {
        RealschuleGraduationExamCalculator.resolvedGrade(for: slot, component: component)
    }

    var body: some View {
        if displaySubjectName == nil {
            Button(action: onSelectSubject) {
                HStack {
                    Text(appState.loc("abi.chooseSubject"))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                    Spacer()
                    Text(appState.loc(component.localizationTitleKey))
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText.opacity(0.8))
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 12)
                .background(AppTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder))
            }
            .buttonStyle(.plain)
        } else if isDeletable {
            ZStack(alignment: .trailing) {
                Button(action: onDelete) {
                    Image(systemName: "trash.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: deleteWidth)
                        .frame(maxHeight: .infinity)
                        .background(AppTheme.danger)
                }
                .buttonStyle(.plain)

                examRowContent
                    .offset(x: offset)
                    .gesture(swipeGesture)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
        } else {
            examRowContent
        }
    }

    private var examRowContent: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(displaySubjectName ?? appState.loc("home.subject"))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.primaryText)
                if component.subjectSelection == .fixed {
                    Text(appState.loc(component.localizationTitleKey))
                        .font(.caption2)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let format = slot.format ?? component.defaultFormat {
                typeBadgeText(format.shortLabel)
            }

            Button(action: onSelectGrade) {
                gradeBadge
            }
            .buttonStyle(.plain)
            .disabled(suppressTap || (component.subjectSelection != .fixed && slot.subjectId == nil))
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder))
    }

    private func typeBadgeText(_ label: String) -> some View {
        Text(label)
            .font(.caption.bold())
            .foregroundStyle(AppTheme.secondaryText)
            .frame(width: 34, height: 34)
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.cardBorder, lineWidth: 1))
    }

    @ViewBuilder
    private var gradeBadge: some View {
        Group {
            if slot.isUngraded {
                Text("/")
                    .font(.headline.bold())
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppTheme.cardBorder, lineWidth: 1)
                    )
            } else if let grade = resolvedGrade {
                let points = Int(grade.rounded())
                Text("\(points)")
                    .font(.headline.bold())
                    .monospacedDigit()
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(
                        AppTheme.regularBadgeBackground(
                            grade: points,
                            cornerRadius: 8,
                            glowWhenAchieved: points == 1
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .shadow(
                        color: AppTheme.regularBadgeShadowColor(
                            grade: points,
                            glowWhenAchieved: points == 1
                        ),
                        radius: points == 1 ? 11 : 8
                    )
            } else {
                Text("– –")
                    .font(.headline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .frame(width: 52, height: 40)
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 20, coordinateSpace: .local)
            .onChanged { value in
                let horizontal = abs(value.translation.width)
                let vertical = abs(value.translation.height)
                guard horizontal > vertical else { return }
                suppressTap = true
                if value.translation.width < 0 {
                    offset = max(value.translation.width, -deleteWidth)
                } else if offset < 0 {
                    offset = min(0, offset + value.translation.width)
                }
            }
            .onEnded { value in
                defer {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { suppressTap = false }
                }
                if value.translation.width < -deleteWidth * 0.45
                    || value.predictedEndTranslation.width < -deleteWidth {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) { offset = 0 }
                    onDelete()
                } else {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) { offset = 0 }
                }
            }
    }
}
