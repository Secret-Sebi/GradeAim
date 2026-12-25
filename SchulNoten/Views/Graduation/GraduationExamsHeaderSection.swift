import SwiftUI

struct GraduationExamMetric: Identifiable {
    enum Role {
        case standard
        case overall
    }

    let id: String
    let title: String
    let value: Double?
    let role: Role

    init(id: String, title: String, value: Double?, role: Role = .standard) {
        self.id = id
        self.title = title
        self.value = value
        self.role = role
    }
}

struct GraduationExamsHeaderSection: View {
    @Environment(AppState.self) private var appState

    let metrics: [GraduationExamMetric]
    let showEinbringungen: Bool
    let einbringungenCurrent: Int
    let einbringungenRequired: Int
    let boardMarks: [AbiBoardMark]
    let boardSize: CGFloat
    let boardGradingScale: GradingScale
    let footerHint: String?

    @State private var showEinbringungenInfo = false
    @State private var isPadLandscapeLayout = false

    private var headerTitleFont: Font { .subheadline.weight(.semibold) }
    private var valueFont: Font { .title3.bold() }
    private let metricRowSpacing: CGFloat = 8
    private let valueColumnMinWidth: CGFloat = 72

    private var infoBubbleMaxWidth: CGFloat {
        min(208, layoutContentWidth - 56)
    }

    private var padLandscapeInfoBubbleMaxWidth: CGFloat {
        let sideSpace = max(0, (layoutContentWidth - boardSize - 56) / 2)
        return min(220, max(120, sideSpace - 12))
    }

    @Environment(\.layoutContentWidth) private var layoutContentWidth

    var body: some View {
        VStack(spacing: 14) {
            metricsBlock
                .frame(maxWidth: .infinity, alignment: .leading)

            if showEinbringungen, showEinbringungenInfo, !isPadLandscapeLayout {
                einbringungenInfoBubble
                    .frame(maxWidth: infoBubbleMaxWidth, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .zIndex(100)
            }

            ZStack {
                AbiBoardView(examMarks: boardMarks, size: boardSize, gradingScale: boardGradingScale)
                    .frame(maxWidth: .infinity)

                if showEinbringungen, showEinbringungenInfo, isPadLandscapeLayout {
                    HStack(spacing: 8) {
                        einbringungenInfoBubble
                            .frame(maxWidth: padLandscapeInfoBubbleMaxWidth, alignment: .leading)
                        Spacer(minLength: boardSize)
                    }
                    .padding(.leading, 4)
                }
            }
            .frame(minHeight: boardSize)

            if let footerHint {
                Text(footerHint)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .darkCard()
        .background {
            GeometryReader { geo in
                Color.clear
                    .onAppear { isPadLandscapeLayout = isPadLandscape(size: geo.size) }
                    .onChange(of: geo.size) { _, size in isPadLandscapeLayout = isPadLandscape(size: size) }
            }
        }
        .onTapGesture {
            if showEinbringungenInfo { showEinbringungenInfo = false }
        }
    }

    private var metricsBlock: some View {
        VStack(alignment: .leading, spacing: metricRowSpacing) {
            ForEach(Array(metrics.enumerated()), id: \.element.id) { index, metric in
                if metric.role == .overall, index > 0 {
                    Divider()
                        .overlay(AppTheme.cardBorder)
                        .padding(.vertical, 2)
                }
                metricRow(metric)
            }
            if showEinbringungen {
                einbringungenRow
            }
        }
    }

    private func isPadLandscape(size: CGSize) -> Bool {
        ResponsiveLayout.isPad && size.width > size.height
    }

    private func metricRow(_ metric: GraduationExamMetric) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(metric.title)
                .font(metric.role == .overall ? headerTitleFont.weight(.bold) : headerTitleFont)
                .foregroundStyle(AppTheme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)

            metricValue(metric)
                .frame(minWidth: valueColumnMinWidth, alignment: .trailing)
        }
    }

    @ViewBuilder
    private func metricValue(_ metric: GraduationExamMetric) -> some View {
        if let value = metric.value {
            let formatted = boardGradingScale.formatGradeAverage(value)
            let color = AppTheme.scoreColor(for: value, scale: boardGradingScale)
            if metric.role == .overall {
                Text(formatted)
                    .font(valueFont)
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(color)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .shadow(color: color.opacity(0.4), radius: 6)
            } else {
                Text(formatted)
                    .font(valueFont)
                    .monospacedDigit()
                    .foregroundStyle(color)
            }
        } else {
            Text("–")
                .font(valueFont)
                .monospacedDigit()
                .foregroundStyle(AppTheme.secondaryText)
        }
    }

    private var einbringungenRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(appState.loc("abi.einbringungenLabel"))
                .font(headerTitleFont)
                .foregroundStyle(AppTheme.secondaryText)
            Spacer(minLength: 0)
            Text("\(einbringungenCurrent)/\(einbringungenRequired)")
                .font(headerTitleFont)
                .monospacedDigit()
                .foregroundStyle(AppTheme.secondaryText)
                .frame(minWidth: valueColumnMinWidth, alignment: .trailing)
            Button { showEinbringungenInfo.toggle() } label: {
                Image(systemName: "info.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .buttonStyle(.plain)
        }
    }

    private var einbringungenInfoBubble: some View {
        Text(appState.loc("abi.einbringungenInfo", einbringungenRequired, einbringungenCurrent))
            .font(.caption)
            .lineSpacing(3)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(AppTheme.primaryText)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.cardBorder, lineWidth: 1))
            .shadow(color: Color.black.opacity(0.35), radius: 8, y: 4)
            .onTapGesture {}
    }
}

struct GraduationExamRowView: View {
    @Environment(AppState.self) private var appState

    let subjectName: String?
    let formatLabel: String?
    let scoreText: String
    let scoreBackground: AnyView
    let showsFormatMenu: Bool
    let formatOptions: [(AbiExamFormat, Bool)]
    var onSelectSubject: () -> Void
    var onSelectScore: () -> Void
    var onDelete: () -> Void
    var onSelectFormat: ((AbiExamFormat) -> Void)?

    @State private var offset: CGFloat = 0
    @State private var suppressTap = false
    private let deleteWidth: CGFloat = 72

    var body: some View {
        if subjectName == nil {
            Button(action: onSelectSubject) {
                HStack {
                    Text(appState.loc("abi.chooseSubject"))
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                    Spacer()
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 12)
                .background(AppTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder))
            }
            .buttonStyle(.plain)
        } else {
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

                HStack(spacing: 12) {
                    Text(subjectName ?? appState.loc("home.subject"))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.primaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if showsFormatMenu, let formatLabel {
                        Menu {
                            ForEach(formatOptions.filter(\.1), id: \.0) { option in
                                Button(option.0.rawValue) { onSelectFormat?(option.0) }
                            }
                        } label: {
                            typeBadgeText(formatLabel)
                        }
                    } else if let formatLabel {
                        typeBadgeText(formatLabel)
                    }

                    Button(action: onSelectScore) {
                        scoreBackground
                            .frame(width: 52, height: 40)
                    }
                    .buttonStyle(.plain)
                    .disabled(suppressTap)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(AppTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder))
                .offset(x: offset)
                .gesture(swipeGesture)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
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
