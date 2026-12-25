import SwiftUI

struct SubjectDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.layoutContentWidth) private var layoutContentWidth
    @State var subject: Subject
    var viewingHalbjahr: Int?

    @State private var showPointSelection = false
    @State private var showEditGoal = false
    @State private var showEditSmallLabel = false
    @State private var draftTarget = 12.0
    @State private var draftSmallLabel = ""
    @State private var draftGradeTitle = ""
    @State private var renamingGrade: Grade?
    @State private var addGradeType: GradeType?
    @State private var editingGrade: Grade?
    @State private var gradePendingDelete: Grade?
    @State private var klausurPendingReset = false
    @State private var draftPerformanceWeights = SubjectPerformanceWeights.default

    init(subject: Subject, viewingHalbjahr: Int? = nil) {
        _subject = State(initialValue: subject)
        self.viewingHalbjahr = viewingHalbjahr
    }

    private var halbjahr: Int { viewingHalbjahr ?? appState.data.currentHalbjahr }
    private var halbjahrTitle: String {
        appState.data.halbjahre.first { $0.id == halbjahr }?.title
            ?? appState.loc("halbjahr.fallbackTitle", halbjahr)
    }

    private var headerContextTitle: String {
        appState.isAbiturMode ? halbjahrTitle : appState.currentGradeLevelLabel
    }

    private var target: Double { appState.subjectTarget(for: subject, halbjahr: halbjahr) }
    private var isEditable: Bool {
        if appState.isViewingArchivedYear { return true }
        return halbjahr == appState.data.currentHalbjahr
    }

    private var subjectAverage: Double? {
        appState.subjectAverage(for: subject, halbjahr: halbjahr)
    }

    private var smallPerformancesTitle: String {
        subject.smallPerformancesLabel(
            for: halbjahr,
            default: AssessmentTerminology.smallPerformancesTitle(
                language: appState.language,
                mode: appState.profile.mode
            )
        )
    }

    private var klausur: Grade? {
        GradeCalculator.klausurGrade(subject: subject, halbjahr: halbjahr, grades: appState.data.grades)
    }

    private var halbjahrGrades: [Grade] {
        appState.grades(for: subject, halbjahr: halbjahr)
    }

    private var subjectHintSteps: [TutorialStep] {
        let hasSavedGrade = halbjahrGrades.contains { $0.points != nil && !$0.isEmptyPlaceholder }
        return hasSavedGrade ? [.editGrade] : [.addGrade]
    }

    private var schulaufgabenGrades: [Grade] {
        halbjahrGrades.filter { $0.type == .klausur }
    }

    private var kleinerTestGrades: [Grade] {
        halbjahrGrades.filter { GradeCalculator.regularKleinerTestTypes.contains($0.type) }
    }

    private var isMainSubject: Bool {
        subject.regularSubjectType == .main
    }

    private var goalAdvice: SubjectGoalAdvice {
        GradeCalculator.subjectGoalAdvice(
            subject: subject,
            grades: appState.data.grades,
            halbjahr: halbjahr,
            target: target,
            mode: appState.profile.mode,
            profile: appState.profile
        )
    }

    private var scale: GradingScale { appState.gradingScale }

    private var klausurSuggestion: Int? {
        guard isEditable, goalAdvice.shouldShowWarning, !goalAdvice.isUnreachable else { return nil }
        if let klausur {
            if klausur.isEmptyPlaceholder {
                return goalAdvice.suggestedGrade(for: klausur.id) ?? goalAdvice.suggestedKlausur
            }
            return nil
        }
        return subject.gradingRule == .standard ? goalAdvice.suggestedKlausur : nil
    }

    private func smallGradeSuggestion(for grade: Grade) -> Int? {
        suggestedPoints(for: grade)
    }

    private func suggestedPoints(for grade: Grade) -> Int? {
        guard isEditable, grade.isEmptyPlaceholder, goalAdvice.shouldShowWarning, !goalAdvice.isUnreachable else { return nil }
        if let suggested = goalAdvice.suggestedGrade(for: grade.id) {
            return suggested
        }
        if grade.type == .klausur {
            return goalAdvice.suggestedKlausur
        }
        if grade.type == .test || GradeCalculator.smallGradeTypes.contains(grade.type) {
            return goalAdvice.suggestedSmall
        }
        return nil
    }

    private func allowsGoldenPerfectGrade(for grade: Grade) -> Bool {
        guard grade.points == 1, !grade.isEmptyPlaceholder else { return false }
        if grade.type == .klausur { return true }
        return GradeCalculator.regularKleinerTestTypes.contains(grade.type)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerSection
                performancesSection
                if !appState.isAbiturMode && isMainSubject {
                    performanceWeightsSection
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .overlayPreferenceValue(HintAnchorKey.self) { anchors in
                HintBubbleLayer(
                    anchors: anchors,
                    items: [
                        HintBubbleItem(step: .goal, sequence: [.goal], anchor: .subjectGoal, side: .above)
                    ]
                )
            }
        }
        .background(AppTheme.screenBackground)
        .navigationTitle(subject.name)
        .onAppear {
            TutorialStore().markSeen(.homeGrade)
        }
        .onAppear {
            if isEditable {
                if appState.isAbiturMode {
                    appState.ensureDefaultSmallGrades(for: subject)
                } else {
                    appState.ensureDefaultRegularGrades(for: subject)
                }
            }
            draftPerformanceWeights = subject.performanceWeights
        }
        .sheet(isPresented: $showEditGoal) {
            EditGoalSheet(
                target: $draftTarget,
                currentAverage: subjectAverage,
                halbjahr: halbjahr,
                previewKey: subject.id.uuidString,
                navigationTitle: nil,
                previewOverallTarget: { draft in
                    appState.computedOverallTarget(
                        for: halbjahr,
                        replacingSubjectTarget: subject.id,
                        with: draft
                    )
                }
            ) { newValue in
                appState.setSubjectTarget(newValue, for: subject.id, halbjahr: halbjahr)
                refreshSubject()
            }
        }
        .sheet(isPresented: $showEditSmallLabel) {
            EditSmallPerformancesLabelSheet(
                label: $draftSmallLabel,
                defaultLabel: AssessmentTerminology.smallPerformancesTitle(
                    language: appState.language,
                    mode: appState.profile.mode
                )
            ) { savedLabel in
                appState.setSmallPerformancesLabel(savedLabel, for: subject.id, halbjahr: halbjahr)
                refreshSubject()
            }
        }
        .sheet(isPresented: $showPointSelection) {
            if let grade = editingGrade {
                PointSelectionSheet(subject: subject, editingGrade: grade, gradeType: grade.type)
            } else if let gradeType = addGradeType {
                PointSelectionSheet(subject: subject, editingGrade: nil, gradeType: gradeType)
            }
        }
        .onChange(of: showPointSelection) { _, open in
            if !open {
                addGradeType = nil
                editingGrade = nil
                refreshSubject()
            }
        }
        .onChange(of: appState.data.currentHalbjahr) { _, _ in
            refreshSubject()
        }
        .alert(
            appState.loc("subject.deletePerformance"),
            isPresented: Binding(
                get: { gradePendingDelete != nil },
                set: { if !$0 { gradePendingDelete = nil } }
            )
        ) {
            Button(appState.loc("common.no"), role: .cancel) { gradePendingDelete = nil }
            Button(appState.loc("common.yes"), role: .destructive) {
                if let grade = gradePendingDelete {
                    appState.deleteGrade(grade)
                }
                gradePendingDelete = nil
                refreshSubject()
            }
        }
        .alert(appState.loc("subject.resetExamPoints"), isPresented: $klausurPendingReset) {
            Button(appState.loc("common.cancel"), role: .cancel) {}
            Button(appState.loc("subject.resetExamPointsAction"), role: .destructive) {
                if let klausur {
                    appState.resetGradePoints(klausur)
                    refreshSubject()
                }
            }
        } message: {
            Text(appState.loc("subject.resetExamPointsMessage"))
        }
    }

    private func refreshSubject() {
        if let updated = appState.data.subjects.first(where: { $0.id == subject.id }) {
            subject = updated
        }
    }

    private var subjectBoardSize: CGFloat {
        let layoutWidth = max(layoutContentWidth - 48, 300)
        return min(layoutWidth * 0.72, 250)
    }

    private var headerSection: some View {
        VStack(spacing: 16) {
            if appState.isAbiturMode {
                HStack(alignment: .top) {
                    Text(halbjahrTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                    Spacer()
                    if isEditable {
                        CourseTypeToggle(
                            selection: appState.subjectCourseType(subject, halbjahr: halbjahr)
                        ) { newType in
                            appState.setSubjectCourseType(newType, for: subject.id, halbjahr: halbjahr)
                            refreshSubject()
                        }
                    } else {
                        CourseTypeToggle(
                            selection: appState.subjectCourseType(subject, halbjahr: halbjahr),
                            isInteractive: false
                        ) { _ in }
                    }
                }
            } else {
                HStack(alignment: .top) {
                    Text(headerContextTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                    Spacer()
                    if isEditable {
                        RegularSubjectTypeToggle(selection: subject.regularSubjectType) { newType in
                            appState.setRegularSubjectType(newType, for: subject.id)
                            refreshSubject()
                        }
                    } else {
                        RegularSubjectTypeToggle(
                            selection: subject.regularSubjectType,
                            isInteractive: false
                        ) { _ in }
                    }
                }
            }

            TargetBoardView(
                current: subjectAverage,
                target: target,
                hitMarkKey: "\(subject.id.uuidString).\(halbjahr)",
                goalColor: AppTheme.scoreColor(for: target, scale: scale),
                size: subjectBoardSize,
                gradingScale: scale
            )
            .frame(maxWidth: .infinity)

            VStack(spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    TargetBoardScoreLabel(
                        title: AssessmentTerminology.currentScoreTitle(
                            language: appState.language,
                            mode: appState.profile.mode
                        ),
                        value: subjectAverage.map { scale.formatDetailedScore($0) } ?? "–",
                        color: subjectAverage.map { AppTheme.scoreColor(for: $0, scale: scale) } ?? AppTheme.secondaryText,
                        alignment: .leading,
                        gradingScale: scale
                    )

                    TargetBoardScoreLabel(
                        title: AssessmentTerminology.targetScoreTitle(
                            language: appState.language,
                            mode: appState.profile.mode
                        ),
                        value: scale.formatScoreDisplay(target),
                        color: AppTheme.scoreColor(for: target, scale: scale),
                        alignment: .trailing,
                        tintedBackground: true,
                        tintedGoalValue: target,
                        gradingScale: scale,
                        showsWarning: goalAdvice.shouldShowWarning && goalAdvice.isUnreachable
                    )
                    .onTapGesture {
                        guard isEditable else { return }
                        draftTarget = target
                        showEditGoal = true
                    }
                    .hintAnchor(.subjectGoal)
                }

                if goalAdvice.shouldShowWarning && goalAdvice.isUnreachable {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(appState.loc("subject.goalUnreachable"), systemImage: "exclamationmark.triangle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.warning)
                        Text(appState.loc("subject.maxAchievableGoal", scale.formatScoreDisplay(goalAdvice.maxAchievable)))
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .darkCard()
    }

    private var hasSportAreaGrades: Bool {
        appState.grades(for: subject, halbjahr: halbjahr).contains { $0.sportArea != nil }
    }

    private var performancesSection: some View {
        Group {
            if SportLeistungsfachPolicy.applies(subject: subject, profile: appState.profile, halbjahr: halbjahr),
               hasSportAreaGrades {
                SportLeistungsfachSection(subject: subject, halbjahr: halbjahr, isEditable: isEditable)
            }
            if appState.isAbiturMode {
                abiturPerformancesSection
            } else {
                regularPerformancesSection
            }
        }
    }

    private var abiturPerformancesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(appState.loc("subject.grades"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)

            if subject.gradingRule == .standard {
                Text(AssessmentTerminology.mainAssessmentTitle(language: appState.language, mode: appState.profile.mode))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
                PerformanceBlock(
                    title: AssessmentTerminology.mainAssessmentTitle(language: appState.language, mode: appState.profile.mode),
                    points: klausur?.points,
                    isUngraded: klausur?.isUngraded ?? false,
                    suggestedPoints: klausurSuggestion,
                    gradingScale: scale,
                    action: { if isEditable { openKlausur() } },
                    onScoreLongPress: isEditable && klausur?.points != nil ? { klausurPendingReset = true } : nil
                )
            }

            smallPerformancesHeader

            let smallGrades = GradeCalculator.smallGrades(
                subject: subject,
                halbjahr: halbjahr,
                grades: appState.data.grades
            )

            if smallGrades.isEmpty && !isEditable {
                Text(appState.loc("subject.noSmallPerformances"))
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }

            ForEach(Array(smallGrades.enumerated()), id: \.element.id) { index, grade in
                performanceRow(for: grade, defaultTitle: smallGradeTitle(for: grade, index: index + 1))
            }

            if isEditable {
                AddRowButton(title: appState.loc("subject.addSmallPerformance")) {
                    appState.addEmptySmallGrade(for: subject)
                    refreshSubject()
                }
            }
        }
        .darkCard()
    }

    private var regularPerformancesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(appState.loc("subject.grades"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)

            if isMainSubject {
                regularPerformanceGroup(
                    title: appState.loc("subject.weightSchulaufgaben"),
                    grades: schulaufgabenGrades,
                    titleBuilder: { index in appState.loc("subject.schoolAssignmentN", index) }
                )

                if isEditable {
                    AddRowButton(title: appState.loc("subject.addSchoolAssignment")) {
                        appState.addEmptyGrade(for: subject, type: .klausur)
                        refreshSubject()
                    }
                }
            }

            regularPerformanceGroup(
                title: AssessmentTerminology.smallPerformancesTitle(
                    language: appState.language,
                    mode: appState.profile.mode
                ),
                grades: kleinerTestGrades,
                titleBuilder: { index in appState.loc("subject.smallTestN", index) }
            )

            if isEditable {
                AddRowButton(title: appState.loc("subject.addSmallPerformance")) {
                    appState.addEmptyGrade(for: subject, type: .test)
                    refreshSubject()
                }
            }
        }
        .darkCard()
    }

    private func regularPerformanceGroup(
        title: String,
        grades: [Grade],
        titleBuilder: @escaping (Int) -> String
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)

            if grades.isEmpty && !isEditable {
                Text(appState.loc("subject.noSmallPerformances"))
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }

            ForEach(Array(grades.enumerated()), id: \.element.id) { index, grade in
                performanceRow(for: grade, defaultTitle: titleBuilder(index + 1))
            }
        }
    }

    private func performanceRow(for grade: Grade, defaultTitle: String) -> some View {
        let displayedTitle = grade.customTitle?.isEmpty == false ? grade.customTitle! : defaultTitle
        let canRename = isEditable && GradeCalculator.smallGradeTypes.contains(grade.type)
        return PerformanceBlock(
            title: displayedTitle,
            points: grade.points,
            isUngraded: grade.isUngraded,
            suggestedPoints: suggestedPoints(for: grade),
            gradingScale: scale,
            allowsGoldenPerfectGrade: allowsGoldenPerfectGrade(for: grade),
            action: {
                guard isEditable else { return }
                if grade.points == nil && grade.isEmptyPlaceholder {
                    editingGrade = grade
                    addGradeType = grade.type
                } else {
                    editingGrade = grade
                    addGradeType = nil
                }
                showPointSelection = true
            },
            onSwipeDelete: isEditable ? { requestDelete(grade) } : nil,
            allowsSwipeDelete: isEditable,
            onRename: canRename ? {
                renamingGrade = grade
                draftGradeTitle = displayedTitle
            } : nil,
            renameLabel: appState.loc("subject.renameSmallPerformance")
        )
        .popover(isPresented: Binding(
            get: { renamingGrade?.id == grade.id },
            set: { if !$0 { renamingGrade = nil } }
        )) {
            SmallGradeRenamePopover(
                label: $draftGradeTitle,
                defaultLabel: defaultTitle,
                onSave: {
                    guard appState.renameSmallGrade(id: grade.id, title: draftGradeTitle) else { return }
                    renamingGrade = nil
                    refreshSubject()
                },
                onCancel: { renamingGrade = nil }
            )
            .presentationCompactAdaptation(.popover)
        }
    }

    private var performanceWeightsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(appState.loc("subject.weighting"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.1)

            RegularPerformanceWeightsEditor(
                weights: $draftPerformanceWeights,
                showsSchulaufgabe: isMainSubject,
                isEditable: isEditable
            )
        }
        .darkCard()
        .onChange(of: draftPerformanceWeights.schulaufgabe) { _, _ in
            persistPerformanceWeightsIfNeeded()
        }
        .onChange(of: draftPerformanceWeights.kleinerTest) { _, _ in
            persistPerformanceWeightsIfNeeded()
        }
        .onChange(of: subject.performanceWeights) { _, newValue in
            draftPerformanceWeights = newValue
        }
    }

    private func persistPerformanceWeightsIfNeeded() {
        guard isEditable, draftPerformanceWeights.isValid else { return }
        appState.setPerformanceWeights(draftPerformanceWeights, for: subject.id)
        refreshSubject()
    }

    private var smallPerformancesHeader: some View {
        Group {
            if isEditable {
                Button {
                    draftSmallLabel = subject.smallPerformancesLabelByHalbjahr["\(halbjahr)"] ?? ""
                    showEditSmallLabel = true
                } label: {
                    Text(smallPerformancesTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            } else {
                Text(smallPerformancesTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
    }

    private func smallGradeTitle(for grade: Grade, index: Int) -> String {
        if let customTitle = grade.customTitle, !customTitle.isEmpty {
            return customTitle
        }
        return AssessmentTerminology.smallPerformanceTitle(
            language: appState.language,
            mode: appState.profile.mode,
            index: index
        )
    }


    private func openKlausur() {
        if let klausur {
            editingGrade = klausur
            showPointSelection = true
        } else {
            addGradeType = .klausur
            showPointSelection = true
        }
    }

    private func requestDelete(_ grade: Grade) {
        if grade.points == nil {
            appState.deleteGrade(grade)
            refreshSubject()
        } else {
            gradePendingDelete = grade
        }
    }
}

struct SmallGradeRenamePopover: View {
    @Environment(AppState.self) private var appState

    @Binding var label: String
    let defaultLabel: String
    let onSave: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(appState.loc("subject.renameSmallPerformances"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.primaryText)

            TextField(defaultLabel, text: $label)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()

            HStack {
                Button(appState.loc("common.cancel"), action: onCancel)
                    .buttonStyle(.bordered)
                Spacer()
                Button(appState.loc("common.save"), action: onSave)
                    .buttonStyle(.borderedProminent)
                    .disabled(label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(16)
        .frame(width: 280)
        .background(AppTheme.cardBackground)
    }
}

struct EditSmallPerformancesLabelSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @Binding var label: String
    let defaultLabel: String
    let onSave: (String?) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(defaultLabel, text: $label)
                }
            }
            .navigationTitle(appState.loc("subject.renameSmallPerformances"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(appState.loc("common.save")) {
                        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(trimmed.isEmpty ? nil : trimmed)
                        dismiss()
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
