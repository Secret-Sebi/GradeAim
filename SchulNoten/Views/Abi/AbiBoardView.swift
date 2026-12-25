import SwiftUI

struct AbiBoardMark: Identifiable {
    let id: String
    let points: Double
    var abbreviation: String?
    let isGolden: Bool
}

struct AbiBoardView: View {
    let examMarks: [AbiBoardMark]
    var size: CGFloat = 220
    var gradingScale: GradingScale = .abitur

    private var diskDiameter: CGFloat {
        TargetBoardStyle.blackDiskDiameter(size: size)
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(TargetBoardStyle.boardBlack)
                .frame(width: diskDiameter, height: diskDiameter)
                .overlay(Circle().stroke(Color.white.opacity(0.05), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.45), radius: 8, x: 3, y: 5)

            ForEach(0..<TargetBoardStyle.ringCount, id: \.self) { index in
                ringStroke(index: index)
            }

            Circle()
                .fill(TargetBoardStyle.centerDotColor)
                .frame(width: size * TargetBoardStyle.centerDotScale, height: size * TargetBoardStyle.centerDotScale)
                .shadow(color: TargetBoardStyle.glowAccent.opacity(TargetBoardStyle.baseRingGlow), radius: 3)

            ForEach(examMarks.filter { !$0.isGolden }) { mark in
                let angle = TargetBoardHitStore.angle(for: mark.id, points: mark.points, scale: gradingScale)
                let offset = TargetBoardStyle.hitOffset(
                    size: size,
                    points: mark.points,
                    angle: angle,
                    gradingScale: gradingScale
                )
                LetterExamDotView(
                    label: mark.abbreviation ?? "?",
                    diameter: size * 0.052
                )
                .offset(x: offset.width, y: offset.height)
            }

            if let golden = examMarks.first(where: \.isGolden) {
                let angle = TargetBoardHitStore.angle(for: golden.id, points: golden.points, scale: gradingScale)
                let offset = TargetBoardStyle.hitOffset(
                    size: size,
                    points: golden.points,
                    angle: angle,
                    gradingScale: gradingScale
                )
                GoldenExamDotView(diameter: size * 0.062)
                    .offset(x: offset.width, y: offset.height)
            }
        }
        .frame(width: diskDiameter, height: diskDiameter)
        .frame(maxWidth: .infinity)
    }

    private func ringStroke(index: Int) -> some View {
        let color = TargetBoardStyle.ringColor(for: index)
        let glow = TargetBoardStyle.baseRingGlow
        let diameter = TargetBoardStyle.ringDiameter(for: index, size: size)
        let innerDiameter = index > 0
            ? TargetBoardStyle.ringDiameter(for: index - 1, size: size)
            : size * TargetBoardStyle.centerDotScale
        let lineWidth = TargetBoardStyle.ringLineWidth(for: index)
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
}

struct LetterExamDotView: View {
    let label: String
    let diameter: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white)
                .frame(width: diameter, height: diameter)
                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 0.6))
                .shadow(color: .black.opacity(0.35), radius: 2)
            Text(label)
                .font(.system(size: max(diameter * 0.42, 9), weight: .bold))
                .foregroundStyle(Color.black.opacity(0.82))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
        }
    }
}

struct ExamDotView: View {
    let color: Color
    let diameter: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.35))
                .frame(width: diameter * 2.1, height: diameter * 2.1)
                .blur(radius: 2)
            Circle()
                .fill(color)
                .frame(width: diameter, height: diameter)
                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 0.6))
                .shadow(color: color.opacity(0.45), radius: 2)
        }
    }
}

struct GoldenExamDotView: View {
    let diameter: CGFloat

    private var gold: Color { Color(hex: "#FFD700") ?? .yellow }

    var body: some View {
        ZStack {
            Circle()
                .fill(gold.opacity(0.42))
                .frame(width: diameter * 2.8, height: diameter * 2.8)
                .blur(radius: 5)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(hex: "#FFF4B0") ?? .yellow, gold, Color(hex: "#C9A100") ?? .orange],
                        center: .center,
                        startRadius: 0,
                        endRadius: diameter * 0.5
                    )
                )
                .frame(width: diameter, height: diameter)
                .overlay(Circle().stroke(Color.white.opacity(0.55), lineWidth: 1))
                .shadow(color: gold.opacity(0.75), radius: 6)
        }
    }
}
