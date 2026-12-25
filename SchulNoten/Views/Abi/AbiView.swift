import SwiftUI

struct AbiView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.layoutContentWidth) private var layoutContentWidth
    @State private var activeSheet: AbiSheet?
    @State private var showEinbringungenInfo = false
    @State private var isPadLandscapeLayout = false

    private var rules: AbiRulesConfiguration {
        appState.abiRules()
    }

    private var regularExams: [AbiExamSlot] {
        AbiCalculator.regularExams(from: appState.data.abiExams)
    }

    private var abiAverage: Double? {
        AbiCalculator.average(from: appState.data.abiExams, rules: rules)
    }

    private var overallScore: Double? {
        AbiCalculator.overallScore(
            subjects: appState.data.subjects,
            grades: appState.data.grades,
            weights: appState.data.gradeTypeWeights,
            exams: appState.data.abiExams,
            rules: rules
        )
    }

    private var fourHalbjahreAverage: Double? {
        AbiCalculator.fourHalbjahreAverage(
            subjects: appState.data.subjects,
            grades: appState.data.grades,
            weights: appState.data.gradeTypeWeights
        )
    }

    private var einbringungCount: Int {
        AbiCalculator.einbringungCount(
            subjects: appState.data.subjects,
            grades: appState.data.grades,
            weights: appState.data.gradeTypeWeights
        )
    }

    private var requiredEinbringungen: Int {
        rules.requiredEinbringungen
    }

    private var boardMarks: [AbiBoardMark] {
        AbiCalculator.boardMarks(
            from: appState.data.abiExams,
            subjects: appState.data.subjects,
            rules: rules
        )
    }

    private var boardSize: CGFloat {
        min(max(layoutContentWidth - 48, 220), 280)
    }

    private var headerTitleFont: Font {
        .subheadline.weight(.semibold)
    }

    private var isEinbringungenComplete: Bool {
        einbringungCount == 40 && requiredEinbringungen == 40
    }

    private var infoBubbleMaxWidth: CGFloat {
        min(208, layoutContentWidth - 56)
    }

    private var padLandscapeInfoBubbleMaxWidth: CGFloat {
        let sideSpace = max(0, (layoutContentWidth - boardSize - 56) / 2)
        return min(220, max(120, sideSpace - 12))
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
            .navigationTitle(appState.loc("abi.title"))
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .subject(let slotId):
                    AbiSubjectPickerSheet(slotId: slotId)
                case .points(let slot):
                    AbiPointSelectionSheet(slot: slot)
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    scoreRow(
                        title: appState.loc("abi.fourHalbjahreAverage"),
                        points: fourHalbjahreAverage
                    )

                    scoreRow(
                        title: appState.loc("abi.average"),
                        points: abiAverage
                    )

                    einbringungenRow
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                overallGradeBadge
            }
            .frame(maxWidth: .infinity)

            if showEinbringungenInfo && !isPadLandscapeLayout {
                einbringungenInfoBubble
                    .frame(maxWidth: infoBubbleMaxWidth, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .zIndex(100)
            }

            ZStack {
                AbiBoardView(examMarks: boardMarks, size: boardSize)
                    .frame(maxWidth: .infinity)

                if showEinbringungenInfo && isPadLandscapeLayout {
                    HStack(spacing: 8) {
                        einbringungenInfoBubble
                            .frame(maxWidth: padLandscapeInfoBubbleMaxWidth, alignment: .leading)
                        Spacer(minLength: boardSize)
                    }
                    .padding(.leading, 4)
                }
            }
            .frame(minHeight: boardSize)

            if AbiCalculator.allComplete(appState.data.abiExams, rules: rules), let abiAverage {
                Text(appState.loc("abi.goldenPointHint", formatAbiPoints(abiAverage)))
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .darkCard()
        .background {
            GeometryReader { geo in
                Color.clear
                    .onAppear {
                        isPadLandscapeLayout = isPadLandscape(size: geo.size)
                    }
                    .onChange(of: geo.size) { _, size in
                        isPadLandscapeLayout = isPadLandscape(size: size)
                    }
            }
        }
        .onTapGesture {
            if showEinbringungenInfo {
                showEinbringungenInfo = false
            }
        }
    }

    private func isPadLandscape(size: CGSize) -> Bool {
        ResponsiveLayout.isPad && size.width > size.height
    }

    private var overallGradeBadge: some View {
        VStack(alignment: .trailing, spacing: 6) {
            Text(appState.loc("abi.overallGrade"))
                .font(headerTitleFont)
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.trailing)

            if let points = overallScore {
                Text(GradeCalculator.formatGermanGrade(points))
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.pointColor(for: points))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .shadow(color: AppTheme.pointColor(for: points).opacity(0.4), radius: 6)
            } else {
                Text("–")
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.secondaryText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    private func scoreRow(title: String, points: Double?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title)
                .font(headerTitleFont)
                .foregroundStyle(AppTheme.secondaryText)
            if let points {
                Text(formatAbiPoints(points))
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.pointColor(for: points))
            } else {
                Text("–")
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer(minLength: 0)
        }
    }

    private var einbringungenRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(appState.loc("abi.einbringungenLabel"))
                .font(headerTitleFont)
                .foregroundStyle(AppTheme.secondaryText)

            Text("\(einbringungCount)/\(requiredEinbringungen)")
                .font(headerTitleFont)
                .foregroundStyle(isEinbringungenComplete ? AppTheme.success : AppTheme.secondaryText)

            if einbringungCount != requiredEinbringungen {
                Button {
                    showEinbringungenInfo.toggle()
                } label: {
                    Image(systemName: "info.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)
        }
    }

    private var einbringungenInfoBubble: some View {
        Text(
            appState.loc(
                "abi.einbringungenInfo",
                requiredEinbringungen,
                einbringungCount
            )
        )
        .font(.caption)
        .lineSpacing(3)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(AppTheme.primaryText)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(AppTheme.cardBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.35), radius: 8, y: 4)
        .onTapGesture {}
    }

    private var examListSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(appState.loc("abi.exams"))
                .font(.headline)

            Text(rules.localizedSummary(language: appState.language))
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)

            ForEach(regularExams) { slot in
                examRow(slot)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .darkCard()
    }

    private func examRow(_ slot: AbiExamSlot) -> some View {
        AbiExamRow(
            slot: slot,
            rules: rules,
            onSelectSubject: {
                activeSheet = .subject(slotId: slot.id)
            },
            onSelectPoints: {
                guard let current = appState.data.abiExams.first(where: { $0.id == slot.id }) else { return }
                activeSheet = .points(current)
            },
            onDelete: {
                appState.clearAbiExam(slotId: slot.id)
            }
        )
    }

    private func formatAbiPoints(_ points: Double) -> String {
        if abs(points - points.rounded()) < 0.05 {
            return "\(Int(points.rounded()))"
        }
        return GradeCalculator.formatAverage(points)
    }
}

private enum AbiSheet: Identifiable {
    case subject(slotId: String)
    case points(AbiExamSlot)

    var id: String {
        switch self {
        case .subject(let slotId):
            return "subject.\(slotId)"
        case .points(let slot):
            return "points.\(slot.id)"
        }
    }
}
