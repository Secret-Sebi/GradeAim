import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.layoutContentWidth) private var layoutContentWidth
    @State private var showAddSubject = false
    @State private var warningSubject: Subject?
    @State private var subjectPendingDelete: Subject?

    private static let homeHintSequence: [TutorialStep] = [.homeAverage, .abi, .homeGrade, .addSubject]

    private var goalTarget: Double { appState.currentGoalTarget }
    private var goalColor: Color { AppTheme.scoreColor(for: goalTarget, scale: appState.gradingScale) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    homeHeaderSection
                    halbjahrAndSubjectsSection
                    holidaySection
                    schoolYearSection
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
                .overlayPreferenceValue(HintAnchorKey.self) { anchors in
                    HintBubbleLayer(
                        anchors: anchors,
                        items: [
                            HintBubbleItem(step: .homeAverage, sequence: Self.homeHintSequence, anchor: .homeAverage, side: .below),
                            HintBubbleItem(step: .abi, sequence: Self.homeHintSequence, anchor: .homeTarget, side: .below),
                            HintBubbleItem(step: .homeGrade, sequence: Self.homeHintSequence, anchor: .homeSubjectGrade, side: .leading),
                            HintBubbleItem(step: .addSubject, sequence: Self.homeHintSequence, anchor: .addSubject, side: .above)
                        ]
                    )
                }
            }
            .contentMargins(.top, 0, for: .scrollContent)
            .background(AppTheme.screenBackground)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showAddSubject) { AddSubjectView() }
            .alert(
                warningSubject?.name ?? appState.loc("home.subject"),
                isPresented: Binding(
                    get: { warningSubject != nil },
                    set: { if !$0 { warningSubject = nil } }
                )
            ) {
                Button(appState.loc("common.ok"), role: .cancel) { warningSubject = nil }
            } message: {
                if let subject = warningSubject {
                    let target = appState.subjectTarget(for: subject)
                    Text(appState.loc("home.goalUnreachable", GradeCalculator.formatAverage(target)))
                }
            }
            .alert(
                appState.loc("home.deleteSubject"),
                isPresented: Binding(
                    get: { subjectPendingDelete != nil },
                    set: { if !$0 { subjectPendingDelete = nil } }
                )
            ) {
                Button(appState.loc("common.no"), role: .cancel) { subjectPendingDelete = nil }
                Button(appState.loc("common.yes"), role: .destructive) {
                    if let subject = subjectPendingDelete {
                        appState.deleteSubject(subject)
                    }
                    subjectPendingDelete = nil
                }
            }
        }
    }

    private var homeHeaderSection: some View {
        VStack(spacing: 8) {
            GradeAimBrandLogo(maxWidth: min((layoutWidth - 24) * 0.72, 320))

            overallTargetCard
        }
    }

    private var overallTargetCard: some View {
        let boardSize = effectiveBoardSize
        let panelHeight = targetPanelHeight(boardSize: boardSize)

        return VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                targetBoardColumn(boardSize: boardSize, panelHeight: panelHeight)
                eventsSidePanel(panelHeight: panelHeight)
                    .frame(width: eventsColumnWidth, height: panelHeight)
            }
            .frame(height: panelHeight)
        }
        .darkCard()
    }

    private func targetBoardColumn(boardSize: CGFloat, panelHeight: CGFloat) -> some View {
        VStack(spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text(appState.loc("home.overallAverage"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
                    .tracking(1.1)
                Spacer()
                Text(appState.overviewHeaderLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
                    .tracking(1.1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            TargetBoardView(
                current: appState.homeOverallAverage,
                target: goalTarget,
                hitMarkKey: "overall.\(appState.data.currentHalbjahr)",
                goalColor: goalColor,
                size: boardSize,
                gradingScale: appState.gradingScale
            )
            .frame(maxWidth: .infinity)

            HStack(alignment: .top, spacing: 12) {
                homeScoreLabel(
                    title: appState.loc("halbjahr.overallAverage"),
                    value: appState.homeOverallAverage.map { appState.formatHomeYearAverageDisplay($0) } ?? "–",
                    color: appState.homeOverallAverage.map {
                        AppTheme.scoreColor(for: $0, scale: appState.gradingScale)
                    } ?? AppTheme.secondaryText,
                    alignment: .leading,
                    tintedBackground: appState.homeOverallAverage != nil,
                    tintedGoalValue: appState.homeOverallAverage ?? goalTarget,
                    onTap: {
                        guard appState.isAbiturMode else { return }
                        appState.toggleHomeScoreDisplayMode()
                    }
                )
                .hintAnchor(.homeAverage)

                homeScoreLabel(
                    title: appState.loc("home.targetAverage"),
                    value: appState.formatHomeTargetDisplay(goalTarget),
                    color: goalColor,
                    alignment: .trailing,
                    tintedBackground: true,
                    tintedGoalValue: goalTarget,
                    onTap: {
                        guard appState.isAbiturMode else { return }
                        appState.toggleHomeScoreDisplayMode()
                    }
                )
                .hintAnchor(.homeTarget)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: panelHeight, alignment: .top)
    }

    private func eventsSidePanel(panelHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(appState.loc("home.appointments"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1)

            Group {
                if appState.homeUpcomingEvents.isEmpty {
                    Text(appState.loc("home.noUpcomingEvents"))
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                } else {
                    ScrollView(.vertical, showsIndicators: true) {
                        VStack(spacing: 8) {
                            ForEach(appState.homeUpcomingEvents) { event in
                                homeEventRow(event)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppTheme.cardBackground.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
        .clipped()
    }

    /// Zeichengröße der Zielscheibe – passt zur tatsächlichen Scheibenbreite (Ringe + Rand).
    private var boardDrawSize: CGFloat {
        max(180, min(280, targetColumnWidth))
    }

    private var layoutWidth: CGFloat {
        max(layoutContentWidth, 350)
    }

    private var eventsColumnWidth: CGFloat {
        max(128, (layoutWidth - 48) * 0.36)
    }

    private var targetColumnWidth: CGFloat {
        max(180, layoutWidth - 48 - 12 - eventsColumnWidth)
    }

    private var effectiveBoardSize: CGFloat {
        max(120, min(boardDrawSize, targetColumnWidth))
    }

    private func targetPanelHeight(boardSize: CGFloat) -> CGFloat {
        let overviewHeaderHeight: CGFloat = 18
        let sectionSpacing: CGFloat = 16
        let scoreLabelsHeight = TargetBoardScoreLabel.uniformCardHeight
        let boardDiameter = TargetBoardStyle.blackDiskDiameter(size: boardSize)
        return overviewHeaderHeight
            + sectionSpacing
            + boardDiameter
            + sectionSpacing
            + scoreLabelsHeight
    }

    private func homeScoreLabel(
        title: String,
        value: String,
        color: Color,
        alignment: HorizontalAlignment,
        tintedBackground: Bool,
        tintedGoalValue: Double,
        onTap: @escaping () -> Void
    ) -> some View {
        TargetBoardScoreLabel(
            title: title,
            value: value,
            color: color,
            alignment: alignment,
            tintedBackground: tintedBackground,
            tintedGoalValue: tintedGoalValue,
            gradingScale: appState.gradingScale,
            showsPointsSuffix: false,
            titleMinimumScale: 0.65
        )
        .frame(
            minWidth: 0,
            maxWidth: .infinity,
            minHeight: TargetBoardScoreLabel.uniformCardHeight,
            maxHeight: TargetBoardScoreLabel.uniformCardHeight
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }

    private func homeEventRow(_ event: CalendarEvent) -> some View {
        let subject = appState.data.subjects.first { $0.id == event.subjectId }
        let eventBorderColor = Color(hex: event.displayColorHex) ?? AppTheme.glowAccent
        let kindLabel = event.kind.localizedName(language: appState.language, mode: appState.profile.mode)
        return VStack(alignment: .leading, spacing: 4) {
            Text(subject?.name ?? event.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.primaryText)
                .lineLimit(2)
            Text(appState.nextEventLabel(for: event))
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
                .lineLimit(1)
            HStack(spacing: 4) {
                if event.kind.usesAbiturEventHighlight {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.abiturEventAccent)
                }
                Text(kindLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(
                        event.kind.usesAbiturEventHighlight
                            ? AppTheme.abiturEventAccent
                            : AppTheme.glowAccent
                    )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(AppTheme.cardBackground.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(eventBorderColor.opacity(0.85), lineWidth: 2.5)
        )
        .shadow(
            color: event.kind.usesAbiturEventHighlight ? AppTheme.abiturEventGlowColor : .clear,
            radius: event.kind.usesAbiturEventHighlight ? 8 : 0
        )
    }

    private var holidaySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(appState.loc("home.nextHolidays"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.1)

            if let holiday = appState.nextHoliday {
                Text(holiday.name)
                    .font(.headline)
                Text("\(holiday.startDate.formatted(date: .numeric, time: .omitted)) – \(holiday.endDate.formatted(date: .numeric, time: .omitted))")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            } else {
                Text(appState.loc("home.noMoreHolidays"))
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .darkCard()
    }

    private var schoolYearSection: some View {
        let info = appState.schoolYearInfo
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(appState.loc("home.schoolYear", appState.profile.schoolYearLabel))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
                    .tracking(1.1)
                Spacer()
                Text(appState.loc("home.schoolDayProgress", info.daysElapsed, info.totalDays))
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(AppTheme.glowAccent.opacity(0.85))
                        .frame(width: geo.size.width * info.progress)
                }
            }
            .frame(height: 8)
        }
        .darkCard()
    }

    private var halbjahrAndSubjectsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            if appState.isAbiturMode {
                Text(appState.loc("home.halbjahr"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
                    .tracking(1.1)
                    .padding(.bottom, 18)

                HStack(spacing: 8) {
                    ForEach(appState.data.halbjahre) { record in
                        halbjahrChip(record)
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 20)
            } else {
                Text(appState.loc("home.subjects"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
                    .tracking(1.1)
                    .padding(.bottom, 18)
            }

            if !appState.data.subjects.isEmpty {
                subjectsColumnHeader
                    .padding(.bottom, 10)
            }

            if appState.data.subjects.isEmpty {
                Text(appState.loc("home.noSubjects"))
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(appState.data.subjects.enumerated()), id: \.element.id) { index, subject in
                        subjectPreviewRow(subject, showsGradeHint: index == 0)
                    }
                }
            }

            AddRowButton(title: appState.loc("home.addSubject")) {
                showAddSubject = true
            }
            .hintAnchor(.addSubject)
            .padding(.top, 10)
            .padding(.bottom, 10)
        }
        .darkCard()
    }

    private func halbjahrChip(_ record: HalbjahrRecord) -> some View {
        let isSelected = record.id == appState.data.currentHalbjahr
        let halbjahrAverage = appState.homeOverallAverage(for: record.id)
        return Button {
            appState.setCurrentHalbjahr(record.id)
        } label: {
            VStack(spacing: 4) {
                Text(record.title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(halbjahrAverage.map { appState.formatHomeYearAverageDisplay($0) } ?? "–")
                    .font(.caption2.weight(.semibold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
                .foregroundStyle(isSelected ? AppTheme.primaryText : AppTheme.secondaryText)
                .background(
                    isSelected
                        ? Color(hex: "#3A3A3C") ?? Color.white.opacity(0.14)
                        : Color.white.opacity(0.06)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(hex: "#555555") ?? AppTheme.cardBorder, lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
    }

    private enum SubjectListLayout {
        static let lkColumnWidth: CGFloat = 36
        static let inclusionWidth: CGFloat = 92
        static let scoreWidth: CGFloat = 48
        static let scoreHeight: CGFloat = 36
        static let columnSpacing: CGFloat = 6
    }

    private var subjectsColumnHeader: some View {
        HStack(spacing: SubjectListLayout.columnSpacing) {
            Text(appState.loc("home.subject"))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)

            if appState.isAbiturMode {
                Text(appState.loc("home.lkGk"))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .frame(width: SubjectListLayout.lkColumnWidth)
            }

            if appState.isAbiturMode {
                Text(appState.loc("home.inclusion"))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .frame(width: SubjectListLayout.inclusionWidth)
            }

            Text(appState.loc("home.grade"))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
                .frame(width: SubjectListLayout.scoreWidth)
        }
        .padding(.horizontal, 12)
    }

    private func subjectPreviewRow(_ subject: Subject, showsGradeHint: Bool = false) -> some View {
        let average = appState.subjectAverage(for: subject)
        let courseType = appState.subjectCourseType(subject)
        let included = appState.isAbiturMode ? appState.isSubjectIncluded(subject) : true
        let effectivelyIncluded = appState.isAbiturMode ? appState.isSubjectEffectivelyIncluded(subject) : true

        return SwipeableRow {
            requestDeleteSubject(subject)
        } content: {
            HStack(spacing: SubjectListLayout.columnSpacing) {
            NavigationLink {
                SubjectDetailView(subject: subject)
            } label: {
                Text(subject.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.primaryText)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            if appState.isAbiturMode {
                Group {
                    if courseType == .lk {
                        Text(appState.loc("courseType.lk"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .frame(width: SubjectListLayout.lkColumnWidth, alignment: .center)
            }

            if appState.isAbiturMode {
                Button {
                    appState.toggleSubjectInclusion(subject)
                } label: {
                    Text(included ? "✓" : "✕")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(included ? AppTheme.success : AppTheme.danger)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .frame(width: SubjectListLayout.inclusionWidth, alignment: .center)
            }

            NavigationLink {
                SubjectDetailView(subject: subject)
            } label: {
                subjectScoreBadge(average: average, included: effectivelyIncluded)
            }
            .buttonStyle(.plain)
            .frame(width: SubjectListLayout.scoreWidth, alignment: .trailing)
            .modifier(OptionalHintAnchor(enabled: showsGradeHint, anchor: .homeSubjectGrade))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .frame(minHeight: 58)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
        }
    }

    private func requestDeleteSubject(_ subject: Subject) {
        if appState.subjectHasStoredData(subject) {
            subjectPendingDelete = subject
        } else {
            appState.deleteSubject(subject)
        }
    }

    @ViewBuilder
    private func subjectScoreBadge(average: Double?, included: Bool) -> some View {
        if let average {
            let scale = appState.gradingScale
            Text(appState.formatHomeSubjectDisplay(average))
                .font(.headline.bold())
                .monospacedDigit()
                .foregroundStyle(included ? .white : AppTheme.secondaryText)
                .frame(width: SubjectListLayout.scoreWidth, height: SubjectListLayout.scoreHeight)
                .background {
                    included
                        ? AppTheme.scoreColor(for: average, scale: scale).opacity(0.88)
                        : Color.white.opacity(0.12)
                }
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .shadow(
                    color: included
                        ? AppTheme.scoreColor(for: average, scale: scale).opacity(0.42)
                        : .clear,
                    radius: 8
                )
        } else {
            Text("–")
                .font(.headline.bold())
                .foregroundStyle(AppTheme.secondaryText)
                .frame(width: SubjectListLayout.scoreWidth, height: SubjectListLayout.scoreHeight)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

#if DEBUG
#Preview("Home – iPhone") {
    HomeView()
        .environment(AppState.previewSample)
        .preferredColorScheme(.dark)
}
#endif
