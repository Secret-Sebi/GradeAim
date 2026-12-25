import SwiftUI

struct PointSelectionDashedPlaceholder: View {
    let title: String
    var cellHeight: CGFloat = 50
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                        .foregroundStyle(AppTheme.secondaryText.opacity(0.9))
                )
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, minHeight: cellHeight, maxHeight: cellHeight)
        .accessibilityLabel(title)
    }
}

struct GradeAimBrandLogo: View {
    var maxWidth: CGFloat?

    static var preferredMaxWidth: CGFloat {
        max(UIScreen.main.bounds.width, 350) - 24
    }

    var body: some View {
        Image("GradeAimLogo")
            .resizable()
            .scaledToFit()
            .blendMode(.screen)
            .frame(maxWidth: maxWidth ?? Self.preferredMaxWidth)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .center)
    }
}

struct ProfileTargetIcon: View {
    var size: CGFloat = 52

    private var diskDiameter: CGFloat {
        TargetBoardStyle.blackDiskDiameter(size: size)
    }

    var body: some View {
        TargetBoardView(
            current: nil,
            target: 15,
            showHitMark: false,
            showGoalZone: false,
            size: size,
            showFloor: false,
            ringLineWidthScale: 0.72
        )
        .frame(width: diskDiameter, height: diskDiameter)
        .fixedSize()
    }
}

struct BundeslandSelectionGrid: View {
    @Binding var selection: Bundesland

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(Bundesland.allCases) { land in
                selectionBox(
                    title: land.rawValue,
                    isSelected: selection == land
                ) {
                    selection = land
                }
            }
        }
    }

    private func selectionBox(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: 54, maxHeight: 54)
                .padding(.horizontal, 8)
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
}

struct AddRowButton: View {
    let title: String
    var systemImage: String = "plus"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 12)
            .background(AppTheme.glowAccent.opacity(0.15))
            .foregroundStyle(AppTheme.glowAccent)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

struct CourseTypeToggle: View {
    @Environment(AppState.self) private var appState
    let selection: CourseType
    var isInteractive: Bool = true
    let onSelect: (CourseType) -> Void

    var body: some View {
        HStack(spacing: 0) {
            toggleButton(.lk)
            toggleButton(.gk)
        }
        .padding(3)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(AppTheme.cardBorder, lineWidth: 1)
        )
    }

    private func toggleButton(_ type: CourseType) -> some View {
        Button {
            guard isInteractive, selection != type else { return }
            onSelect(type)
        } label: {
            Text(type.localizedDisplayName(language: appState.language))
                .font(.caption.weight(.bold))
                .foregroundStyle(selection == type ? AppTheme.primaryText : AppTheme.secondaryText)
                .frame(width: 34, height: 28)
                .background(
                    selection == type
                        ? (type == .lk ? AppTheme.boardDarkGreen.opacity(0.92) : Color.white.opacity(0.14))
                        : Color.clear
                )
                .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .disabled(!isInteractive)
    }
}

struct RegularSubjectTypeToggle: View {
    @Environment(AppState.self) private var appState
    let selection: RegularSubjectType
    var isInteractive: Bool = true
    let onSelect: (RegularSubjectType) -> Void

    var body: some View {
        HStack(spacing: 0) {
            toggleButton(.main)
            toggleButton(.secondary)
        }
        .padding(3)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(AppTheme.cardBorder, lineWidth: 1)
        )
    }

    private func toggleButton(_ type: RegularSubjectType) -> some View {
        Button {
            guard isInteractive, selection != type else { return }
            onSelect(type)
        } label: {
            Text(type.localizedDisplayName(language: appState.language))
                .font(.caption2.weight(.bold))
                .foregroundStyle(selection == type ? AppTheme.primaryText : AppTheme.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(minWidth: 58, maxWidth: 78, minHeight: 28, maxHeight: 28)
                .background(
                    selection == type
                        ? (type == .main ? AppTheme.boardDarkGreen.opacity(0.92) : Color.white.opacity(0.14))
                        : Color.clear
                )
                .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .disabled(!isInteractive)
    }
}

struct PerformanceWeightRow: View {
    @Environment(AppState.self) private var appState
    let title: String
    @Binding var value: Double
    let options: [Double]
    var isEditable: Bool = true

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(AppTheme.primaryText)
            Spacer()
            if isEditable {
                Stepper("", onIncrement: {
                    stepWeightOption(forward: true)
                }, onDecrement: {
                    stepWeightOption(forward: false)
                })
                .labelsHidden()
                Text(appState.loc(
                    "subject.weightMultiplier",
                    SubjectPerformanceWeights.formatMultiplier(value)
                ))
                .monospacedDigit()
                .frame(width: 44, alignment: .trailing)
                .foregroundStyle(AppTheme.secondaryText)
            } else {
                Text(appState.loc(
                    "subject.weightMultiplier",
                    SubjectPerformanceWeights.formatMultiplier(value)
                ))
                .monospacedDigit()
                .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(AppTheme.cardBackground.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
    }

    private func stepWeightOption(forward: Bool) {
        guard let currentIndex = options.firstIndex(where: { abs($0 - value) < 0.001 }) else {
            value = options.first ?? value
            return
        }
        let nextIndex = forward
            ? min(options.count - 1, currentIndex + 1)
            : max(0, currentIndex - 1)
        value = options[nextIndex]
    }
}

struct RegularPerformanceWeightsEditor: View {
    @Environment(AppState.self) private var appState
    @Binding var weights: SubjectPerformanceWeights
    var showsSchulaufgabe: Bool = true
    var isEditable: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if showsSchulaufgabe {
                PerformanceWeightRow(
                    title: appState.loc("subject.weightSchulaufgaben"),
                    value: $weights.schulaufgabe,
                    options: SubjectPerformanceWeights.schulaufgabeOptions,
                    isEditable: isEditable
                )
            }

            PerformanceWeightRow(
                title: appState.loc("subject.weightKleineTests"),
                value: $weights.kleinerTest,
                options: SubjectPerformanceWeights.kleinerTestOptions,
                isEditable: isEditable
            )
        }
    }
}

struct TargetBoardScoreLabel: View {
    static let horizontalPadding: CGFloat = 14
    static let verticalPadding: CGFloat = 14
    static let titleRowHeight: CGFloat = 22
    static let valueRowHeight: CGFloat = 34
    static let contentSpacing: CGFloat = 6
    static let cornerRadius: CGFloat = 12
    static let borderLineWidth: CGFloat = 1
    static let shadowRadius: CGFloat = 6
    static let shadowOpacity: Double = 0.20
    static var uniformCardHeight: CGFloat {
        (verticalPadding * 2) + titleRowHeight + contentSpacing + valueRowHeight
    }

    let title: String
    let value: String
    let color: Color
    let alignment: HorizontalAlignment
    var tintedBackground: Bool = false
    var tintedGoalValue: Double = 12
    var gradingScale: GradingScale = .abitur
    var showsPointsSuffix: Bool = false
    var titleMinimumScale: CGFloat = 0.8
    var showsWarning: Bool = false

    var body: some View {
        VStack(alignment: alignment, spacing: Self.contentSpacing) {
            HStack(spacing: 6) {
                if alignment == .trailing {
                    Spacer(minLength: 0)
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(titleMinimumScale)
                if showsWarning {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.warning)
                }
                if alignment == .leading {
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, minHeight: Self.titleRowHeight, maxHeight: Self.titleRowHeight)

            Text(formattedValue)
                .font(.title.bold())
                .foregroundStyle(color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: Self.valueRowHeight, maxHeight: Self.valueRowHeight, alignment: valueRowAlignment)
        }
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.vertical, Self.verticalPadding)
        .frame(maxWidth: .infinity, minHeight: Self.uniformCardHeight, maxHeight: Self.uniformCardHeight, alignment: cardAlignment)
        .background(
            RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                .fill(cardBackgroundFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                .strokeBorder(color.opacity(0.40), lineWidth: Self.borderLineWidth)
        )
        .compositingGroup()
        .shadow(color: color.opacity(Self.shadowOpacity), radius: Self.shadowRadius)
    }

    private var cardAlignment: Alignment {
        alignment == .leading ? .topLeading : .topTrailing
    }

    private var valueRowAlignment: Alignment {
        alignment == .leading ? .leading : .trailing
    }

    private var cardBackgroundFill: some ShapeStyle {
        if tintedBackground {
            return AnyShapeStyle(AppTheme.goalAccentBackground(for: tintedGoalValue, scale: gradingScale))
        }
        return AnyShapeStyle(AppTheme.cardBackground.opacity(0.95))
    }

    private var formattedValue: String {
        guard value != "–" else { return "–" }
        return showsPointsSuffix ? "\(value) Pkt." : value
    }
}

struct EditGoalSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.layoutContentWidth) private var layoutContentWidth
    @Binding var target: Double
    let currentAverage: Double?
    let halbjahr: Int
    var previewKey: String = "overall"
    var navigationTitle: String?
    var previewOverallTarget: ((Double) -> Double)? = nil
    let onSave: (Double) -> Void

    private var goalColor: Color { AppTheme.scoreColor(for: target, scale: appState.gradingScale) }
    private var scale: GradingScale { appState.gradingScale }
    private var liveOverallHalbjahrTarget: Double {
        previewOverallTarget?(target) ?? target
    }
    private var liveOverallColor: Color {
        AppTheme.scoreColor(for: liveOverallHalbjahrTarget, scale: scale)
    }

    var body: some View {
        NavigationStack {
            Group {
                if ResponsiveLayout.isPad {
                    padLayout
                } else {
                    ScrollView {
                        goalEditorStack(boardSize: phoneBoardSize, spacing: 20)
                            .padding()
                    }
                }
            }
            .background(AppTheme.screenBackground)
            .navigationTitle(navigationTitle ?? appState.loc("editGoal.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.cancel")) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var phoneBoardSize: CGFloat {
        min(max(layoutContentWidth - 48, 260), 300)
    }

    private var padLayout: some View {
        GeometryReader { geo in
            let size = geo.size
            let boardSize = padBoardSize(in: size)
            let landscape = size.width > size.height

            Group {
                if landscape {
                    HStack(alignment: .top, spacing: 20) {
                        boardSection(boardSize: boardSize)
                            .frame(width: boardSize + 8)
                        editorSection
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    }
                } else {
                    VStack(spacing: 14) {
                        boardSection(boardSize: boardSize)
                        editorSection
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(width: size.width, height: size.height, alignment: .top)
        }
    }

    private func padBoardSize(in size: CGSize) -> CGFloat {
        let landscape = size.width > size.height
        if landscape {
            return min(size.height - 100, size.width * 0.34, 220)
        }
        return min(size.width - 72, size.height * 0.24, 196)
    }

    private func goalEditorStack(boardSize: CGFloat, spacing: CGFloat) -> some View {
        VStack(spacing: spacing) {
            boardSection(boardSize: boardSize)
            editorSection
        }
    }

    private var sliderBinding: Binding<Double> {
        if scale.higherIsBetter {
            return $target
        }
        return Binding(
            get: { 7 - target },
            set: { target = 7 - $0 }
        )
    }

    private func boardSection(boardSize: CGFloat) -> some View {
        VStack(spacing: 12) {
            TargetBoardView(
                current: currentAverage,
                target: target,
                hitMarkKey: "\(previewKey).preview.\(halbjahr)",
                goalColor: goalColor,
                size: boardSize,
                gradingScale: scale
            )

            scoreLabelsSection
        }
    }

    private var editorSection: some View {
        VStack(spacing: 12) {
            sliderSection
            saveButton
        }
    }

    private var scoreLabelsSection: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                TargetBoardScoreLabel(
                    title: appState.loc("halbjahr.overallAverage"),
                    value: currentAverage.map { scale.formatGradeAverage($0) } ?? "–",
                    color: currentAverage.map { AppTheme.scoreColor(for: $0, scale: scale) } ?? AppTheme.secondaryText,
                    alignment: .leading,
                    gradingScale: scale
                )

                TargetBoardScoreLabel(
                    title: appState.loc("halbjahr.targetAverage"),
                    value: scale.formatGradeAverage(target),
                    color: goalColor,
                    alignment: .trailing,
                    tintedBackground: true,
                    tintedGoalValue: target,
                    gradingScale: scale
                )
            }

            if previewOverallTarget != nil {
                TargetBoardScoreLabel(
                    title: appState.loc("editGoal.overallHalbjahrTarget"),
                    value: scale.formatScoreDisplay(liveOverallHalbjahrTarget),
                    color: liveOverallColor,
                    alignment: .leading,
                    titleMinimumScale: 0.65
                )
            }
        }
    }

    private var sliderSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(appState.loc("shared.goal", scale.formatGradeAverage(target)))
                .font(.headline)
                .foregroundStyle(goalColor)
            Slider(
                value: sliderBinding,
                in: scale.min...scale.max,
                step: scale.step
            )
                .tint(goalColor)
        }
    }

    private var saveButton: some View {
        Button {
            onSave(target)
            dismiss()
        } label: {
            Text(appState.loc("common.save"))
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .foregroundStyle(.white)
                .background(goalColor)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

struct SubjectRow: View {
    @Environment(AppState.self) private var appState
    let subject: Subject
    let average: Double?
    var target: Double?
    var showWarning: Bool = false
    var onWarningTap: (() -> Void)?

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(subject.color)
                        .frame(width: 10, height: 10)
                    Text(subject.name.uppercased())
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.primaryText)
                    if showWarning {
                        Button {
                            onWarningTap?()
                        } label: {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundStyle(AppTheme.warning)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let target {
                    Text(appState.loc("shared.goal", GradeCalculator.formatAverage(target)))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.pointColor(for: target))
                }
            }

            Spacer(minLength: 12)

            if let average {
                Text(GradeCalculator.formatAverage(average))
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(AppTheme.pointColor(for: average))
                            .shadow(color: AppTheme.pointColor(for: average).opacity(0.55), radius: 10)
                    )
            } else {
                Text("–")
                    .font(.title.bold())
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(width: 72, height: 52)
                    .background(AppTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.vertical, 12)
    }
}

struct PointBadge: View {
    let points: Int

    var body: some View {
        Text(GradeCalculator.formatPoints(points))
            .font(.headline.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(AppTheme.pointColor(for: Double(points)))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .shadow(color: AppTheme.pointColor(for: Double(points)).opacity(0.4), radius: 6)
    }

    init(points: Int) { self.points = points }
    init(grade: Double) { self.points = Int(grade.rounded()) }
}
