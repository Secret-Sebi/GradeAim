import SwiftUI

enum TargetBoardStyle {
    static let ringCount = 5
    static let boardBlack = Color(hex: "#0C0C0C") ?? .black
    static let centerDotColor = AppTheme.boardCenterDotColor
    static let glowAccent = Color(hex: "#57FF45") ?? .green

    static let ringAreaScale: CGFloat = 0.96
    static let boardPadding: CGFloat = 0.108
    static let baseRingGlow: Double = 0.42
    static let centerDotScale: CGFloat = 0.075

    static let innerRingLine: CGFloat = 3.7
    static let outerRingLine: CGFloat = 5.6

    static let splashHitRingIndices: [Int?] = [3, 1, nil]
    static let splashHitAngles: [Double] = [-0.45, 2.05, 0]

    static func ringDiameter(for index: Int, size: CGFloat) -> CGFloat {
        size * ringAreaScale * CGFloat(index + 1) / CGFloat(ringCount)
    }

    static func outerRingDiameter(size: CGFloat) -> CGFloat {
        ringDiameter(for: ringCount - 1, size: size)
    }

    static func blackDiskDiameter(size: CGFloat) -> CGFloat {
        outerRingDiameter(size: size) + size * boardPadding
    }

    static func ringColor(for index: Int) -> Color {
        AppTheme.boardRingColor(for: index)
    }

    static func ringLineWidth(for index: Int) -> CGFloat {
        index == ringCount - 1 ? outerRingLine : innerRingLine
    }

    static func hitPulseScale(at localTime: TimeInterval, peak: CGFloat) -> CGFloat {
        guard localTime >= 0 else { return 1 }
        let rise: TimeInterval = 0.08
        let fall: TimeInterval = 0.15
        if localTime < rise {
            return 1 + (peak - 1) * CGFloat(localTime / rise)
        }
        if localTime < rise + fall {
            let progress = (localTime - rise) / fall
            return peak - (peak - 1) * CGFloat(progress)
        }
        return 1
    }

    static func hitGlowStrength(at localTime: TimeInterval, peak: Double, base: Double = 0.52) -> Double {
        guard localTime >= 0 else { return base }
        let rise: TimeInterval = 0.1
        let fall: TimeInterval = 0.55
        if localTime < rise {
            return base + (peak - base) * (localTime / rise)
        }
        if localTime < rise + fall {
            let progress = (localTime - rise) / fall
            return peak - (peak - base) * progress
        }
        return base
    }

    static func hitOffset(size: CGFloat, ringIndex: Int?, angle: Double) -> CGSize {
        if ringIndex == nil { return .zero }
        guard let ringIndex else { return .zero }
        let radius = ringDiameter(for: ringIndex, size: size) * 0.5
        return CGSize(width: cos(angle) * radius, height: sin(angle) * radius)
    }

    static func hitOffset(size: CGFloat, points: Double, angle: Double, gradingScale: GradingScale = .abitur) -> CGSize {
        if gradingScale.higherIsBetter {
            if points >= 14.75 { return .zero }
            let boardRadius = outerRingDiameter(size: size) * 0.5
            let radius = TargetBoardMath.normalizedRadius(for: points) * boardRadius
            return CGSize(width: cos(angle) * radius, height: sin(angle) * radius)
        }

        if gradingScale.clamp(points) <= 1.05 { return .zero }
        let boardRadius = outerRingDiameter(size: size) * 0.5
        let radius = TargetBoardMath.normalizedRadius(for: points, scale: gradingScale) * boardRadius
        return CGSize(width: cos(angle) * radius, height: sin(angle) * radius)
    }
}
