import SwiftUI
import Combine

struct TargetBoardView: View {
    let current: Double?
    let target: Double
    var hitMarkKey: String = "overall"
    var showHitMark: Bool = true
    var showGoalZone: Bool = true
    var goalColor: Color = TargetBoardStyle.glowAccent
    var size: CGFloat = 168
    var showFloor: Bool = false
    var gradingScale: GradingScale = .abitur
    var highlightedRingIndex: Int? = nil
    var ringHighlightStrength: Double = 0
    var highlightCenterStrength: Double = 0
    var fullBoardGlow: Double = 0
    var ringLineWidthScale: CGFloat = 1

    @State private var hitPulseScale: CGFloat = 1
    @State private var hitGlowStrength: Double = 0.52

    private let targetRingRotationPeriod: TimeInterval = 48

    private var diskDiameter: CGFloat {
        TargetBoardStyle.blackDiskDiameter(size: size)
    }

    var body: some View {
        ZStack {
            if showFloor {
                Ellipse()
                    .fill(Color.black.opacity(0.38))
                    .frame(width: diskDiameter * 0.98, height: diskDiameter * 0.17)
                    .offset(y: diskDiameter * 0.44)
                    .blur(radius: 8)
            }

            ZStack {
                Circle()
                    .fill(TargetBoardStyle.boardBlack)
                    .frame(width: diskDiameter, height: diskDiameter)
                    .overlay(Circle().stroke(Color.white.opacity(0.05), lineWidth: 0.8))
                    .shadow(color: .black.opacity(0.45), radius: 8, x: 3, y: 5)

                if fullBoardGlow > 0 {
                    Circle()
                        .fill(TargetBoardStyle.glowAccent.opacity(0.07 + fullBoardGlow * 0.12))
                        .frame(width: diskDiameter * 0.98, height: diskDiameter * 0.98)
                        .blur(radius: 8 + fullBoardGlow * 7)
                }

                ForEach(0..<TargetBoardStyle.ringCount, id: \.self) { index in
                    ringStroke(index: index)
                }

                if showGoalZone {
                    targetRingMarker
                }

                Circle()
                    .fill(TargetBoardStyle.centerDotColor)
                    .frame(width: size * TargetBoardStyle.centerDotScale, height: size * TargetBoardStyle.centerDotScale)
                    .shadow(
                        color: TargetBoardStyle.glowAccent.opacity(
                            TargetBoardStyle.baseRingGlow + highlightCenterStrength * 0.7
                        ),
                        radius: 3 + highlightCenterStrength * 9
                    )

                if showHitMark, let current {
                    let angle = TargetBoardHitStore.angle(for: hitMarkKey, points: current, scale: gradingScale)
                    let offset = TargetBoardStyle.hitOffset(
                        size: size,
                        points: current,
                        angle: angle,
                        gradingScale: gradingScale
                    )
                    HitDotView(
                        diameter: size * 0.042,
                        pulseScale: hitPulseScale,
                        glowStrength: hitGlowStrength,
                        dotColor: targetRingColor
                    )
                    .offset(x: offset.width, y: offset.height)
                }
            }
        }
        .frame(width: diskDiameter, height: diskDiameter)
        .frame(maxWidth: .infinity)
        .onAppear {
            if current != nil {
                playHitImpulse()
            }
        }
        .onChange(of: current) { _, newValue in
            guard newValue != nil else { return }
            playHitImpulse()
        }
    }

    private var isGoalMet: Bool {
        guard let current else { return false }
        return gradingScale.isGoalReached(current: current, target: target)
    }

    private var targetRingColor: Color {
        isGoalMet ? (Color(hex: "#57FF45") ?? AppTheme.success) : .white
    }

    private var targetRingMarker: some View {
        let diameter = max(
            TargetBoardMath.normalizedRadius(for: target, scale: gradingScale) * TargetBoardStyle.outerRingDiameter(size: size),
            size * 0.1
        )

        return RotatingTargetRingMarker(
            diameter: diameter,
            targetRingColor: targetRingColor,
            period: targetRingRotationPeriod,
            glows: true
        )
    }

    private func playHitImpulse() {
        withAnimation(.easeOut(duration: 0.14)) {
            hitPulseScale = 1.3
            hitGlowStrength = 1
        }
        withAnimation(.easeInOut(duration: 0.65).delay(0.14)) {
            hitPulseScale = 1
            hitGlowStrength = 0.52
        }
    }

    private func ringStroke(index: Int) -> some View {
        let color = TargetBoardStyle.ringColor(for: index)
        let glow = ringGlow(for: index)
        let diameter = TargetBoardStyle.ringDiameter(for: index, size: size)
        let innerDiameter = index > 0
            ? TargetBoardStyle.ringDiameter(for: index - 1, size: size)
            : size * TargetBoardStyle.centerDotScale
        let lineWidth = TargetBoardStyle.ringLineWidth(for: index) * ringLineWidthScale
        let ringRadius = diameter * 0.5

        return ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            color.opacity(0),
                            color.opacity(0.06 + glow * 0.05),
                            color.opacity(0.2 + glow * 0.22)
                        ],
                        center: .center,
                        startRadius: innerDiameter * 0.46,
                        endRadius: max(innerDiameter * 0.5 + 1, ringRadius - lineWidth * 0.6)
                    )
                )
                .frame(width: diameter, height: diameter)
                .mask(
                    Circle()
                        .frame(width: diameter - lineWidth * 0.4, height: diameter - lineWidth * 0.4)
                )

            Circle()
                .stroke(color, lineWidth: lineWidth)
                .frame(width: diameter, height: diameter)
        }
    }

    private func ringGlow(for index: Int) -> Double {
        let base = TargetBoardStyle.baseRingGlow
        if fullBoardGlow > 0 { return base + fullBoardGlow * 0.32 }
        guard highlightedRingIndex == index else { return base }
        return base + ringHighlightStrength * 0.72
    }
}

struct HitDotView: View {
    var diameter: CGFloat = 8
    var pulseScale: CGFloat = 1
    var glowStrength: Double = 0.52
    var dotColor: Color = Color(hex: "#FF3B3B") ?? .red

    private var glowColor: Color { dotColor }
    private var midColor: Color { dotColor.opacity(0.92) }
    private var edgeColor: Color { dotColor.opacity(0.72) }

    var body: some View {
        ZStack {
            Circle()
                .fill(glowColor.opacity(0.28 + glowStrength * 0.38))
                .frame(width: diameter * 2.4 * pulseScale, height: diameter * 2.4 * pulseScale)
                .blur(radius: 3 + glowStrength * 5)

            Circle()
                .fill(Color.black.opacity(0.28))
                .frame(width: diameter * 1.35 * pulseScale, height: diameter * 1.35 * pulseScale)
                .blur(radius: 1)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            dotColor.opacity(0.95),
                            midColor,
                            edgeColor
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: diameter * 0.5 * pulseScale
                    )
                )
                .frame(width: diameter * pulseScale, height: diameter * pulseScale)
                .overlay(Circle().stroke(Color.white.opacity(0.3 + glowStrength * 0.25), lineWidth: 0.6))
                .shadow(color: glowColor.opacity(0.35 + glowStrength * 0.45), radius: 1.5)
        }
    }
}

struct GlowScoreBadge: View {
    let points: Double
    var size: CGFloat = 52

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(AppTheme.pointColor(for: points))
                .shadow(color: AppTheme.pointColor(for: points).opacity(0.45), radius: 8)
            Text(GradeCalculator.formatAverage(points))
                .font(.system(size: size * 0.26, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)
        }
        .frame(width: size, height: size)
    }
}

struct BlueStatBox: View {
    let value: Int

    var body: some View {
        Text("\(value)")
            .font(.title2.bold())
            .foregroundStyle(.white)
            .frame(minWidth: 52, minHeight: 44)
            .padding(.horizontal, 10)
            .background(AppTheme.glowAccent)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .shadow(color: AppTheme.glowAccent.opacity(0.4), radius: 8)
    }
}

struct PerformanceBlock: View {
    let title: String
    let points: Int?
    var isUngraded: Bool = false
    var suggestedPoints: Int? = nil
    var gradingScale: GradingScale = .abitur
    var allowsGoldenPerfectGrade: Bool = false
    let action: () -> Void
    var onSwipeDelete: (() -> Void)?
    var allowsSwipeDelete: Bool = false
    var onTitleLongPress: (() -> Void)? = nil
    var onScoreLongPress: (() -> Void)? = nil
    var onRename: (() -> Void)? = nil
    var renameLabel: String = "Namen ändern"

    @State private var offset: CGFloat = 0
    @State private var suppressTap = false

    private let deleteWidth: CGFloat = 72
    private let badgeWidth: CGFloat = 52
    private let badgeHeight: CGFloat = 40

    var body: some View {
        if allowsSwipeDelete, onSwipeDelete != nil {
            swipeableBody
        } else {
            rowContent
        }
    }

    private var swipeableBody: some View {
        ZStack(alignment: .trailing) {
            if offset < 0 {
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        offset = 0
                    }
                    onSwipeDelete?()
                } label: {
                    Image(systemName: "trash.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: deleteWidth)
                        .frame(maxHeight: .infinity)
                        .background(AppTheme.danger)
                }
                .buttonStyle(.plain)
            }

            rowContent
                .frame(maxWidth: .infinity, alignment: .leading)
                .offset(x: offset)
                .gesture(swipeGesture)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var rowContent: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.primaryText)
                .lineLimit(2)
                .contentShape(Rectangle())
                .onTapGesture { openGradeEditor() }
            if onRename != nil {
                Button {
                    guard !suppressTap else { return }
                    onRename?()
                } label: {
                    Image(systemName: "pencil")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(renameLabel)
            }
            Spacer(minLength: 8)
                .frame(maxWidth: .infinity, minHeight: 32)
                .contentShape(Rectangle())
                .onTapGesture { openGradeEditor() }
            scoreBadge
                .contentShape(Rectangle())
                .onTapGesture { openGradeEditor() }
                .onLongPressGesture {
                    onScoreLongPress?()
                }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder))
    }

    private func openGradeEditor() {
        guard !suppressTap else { return }
        action()
    }

    @ViewBuilder
    private var scoreBadge: some View {
        Group {
            if let points {
                Text("\(points)")
                    .font(.headline.bold())
                    .monospacedDigit()
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(
                        Group {
                            if gradingScale.higherIsBetter {
                                AppTheme.pointBadgeBackground(points: points, cornerRadius: 8)
                            } else {
                                AppTheme.regularBadgeBackground(
                                    grade: points,
                                    cornerRadius: 8,
                                    glowWhenAchieved: allowsGoldenPerfectGrade && points == 1
                                )
                            }
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .shadow(
                        color: gradingScale.higherIsBetter
                            ? AppTheme.pointBadgeShadowColor(for: points)
                            : AppTheme.regularBadgeShadowColor(
                                grade: points,
                                glowWhenAchieved: allowsGoldenPerfectGrade && points == 1
                            ),
                        radius: !gradingScale.higherIsBetter && allowsGoldenPerfectGrade && points == 1 ? 11 : 8
                    )
            } else if isUngraded {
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
            } else if let suggestedPoints {
                Text("\(suggestedPoints)")
                    .font(.headline.bold())
                    .monospacedDigit()
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
                    .foregroundStyle(AppTheme.secondaryText.opacity(0.85))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppTheme.cardBorder, lineWidth: 1)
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
        .frame(width: badgeWidth, height: badgeHeight)
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 20, coordinateSpace: .local)
            .onChanged { value in
                guard onSwipeDelete != nil else { return }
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
                guard let onSwipeDelete else { return }
                let horizontal = abs(value.translation.width)
                let vertical = abs(value.translation.height)

                defer {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        suppressTap = false
                    }
                }

                guard horizontal > vertical else {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        offset = 0
                    }
                    return
                }

                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                    if value.translation.width < -deleteWidth * 0.45 || offset <= -deleteWidth * 0.75 {
                        if value.predictedEndTranslation.width < -deleteWidth * 1.2 {
                            onSwipeDelete()
                            offset = 0
                        } else {
                            offset = -deleteWidth
                        }
                    } else {
                        offset = 0
                    }
                }
            }
    }
}

/// Ersetzt TimelineView – verhindert schwarzen Bildschirm in Xcode/Simulator.
private struct RotatingTargetRingMarker: View {
    let diameter: CGFloat
    let targetRingColor: Color
    let period: TimeInterval
    var glows: Bool = false

    @State private var rotation: Double = 0

    var body: some View {
        let dash = StrokeStyle(lineWidth: 2.6, lineCap: .round, dash: [8, 5])
        let outlineDash = StrokeStyle(lineWidth: 4.4, lineCap: .round, dash: [8, 5])

        ZStack {
            Circle()
                .stroke(Color.black.opacity(0.82), style: outlineDash)
            Circle()
                .stroke(Color.white.opacity(0.28), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [8, 5]))
            Circle()
                .stroke(targetRingColor, style: dash)
                .shadow(color: glows ? targetRingColor.opacity(0.42) : .clear, radius: 5)
        }
        .frame(width: diameter, height: diameter)
        .rotationEffect(.degrees(rotation))
        .onReceive(Timer.publish(every: 1 / 30, on: .main, in: .common).autoconnect()) { date in
            let elapsed = date.timeIntervalSinceReferenceDate
            rotation = (elapsed.truncatingRemainder(dividingBy: period) / period) * 360
        }
    }
}
