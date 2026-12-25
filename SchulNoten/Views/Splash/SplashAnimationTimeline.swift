import Foundation
import CoreGraphics

enum SplashSequence {
    static let appearDuration: TimeInterval = 0.25
    /// +0.5 s pro Lücke zwischen den Treffern (~1 s länger insgesamt).
    static let hitInterval: TimeInterval = 0.86
    static let hitPulseDuration: TimeInterval = 0.23
    static let hitHoldDuration: TimeInterval = 0.24
    static let fullGlowDuration: TimeInterval = 0.42
    static let cleanupDuration: TimeInterval = 0.28
    static let boardHoldDuration: TimeInterval = 0.32

    static var hitStartTimes: [TimeInterval] {
        [
            appearDuration,
            appearDuration + hitInterval,
            appearDuration + hitInterval * 2
        ]
    }

    static var fullGlowStart: TimeInterval {
        hitStartTimes[2]
    }

    static var cleanupStart: TimeInterval {
        fullGlowStart + fullGlowDuration
    }

    static var totalDuration: TimeInterval {
        cleanupStart + cleanupDuration + boardHoldDuration
    }

    static func isDotVisible(at elapsed: TimeInterval, hitIndex: Int) -> Bool {
        guard hitIndex >= 0, hitIndex < hitStartTimes.count else { return false }
        return elapsed >= hitStartTimes[hitIndex] && elapsed < cleanupStart
    }

    private static func pulsePeak(for hitIndex: Int) -> CGFloat {
        hitIndex == 2 ? 1.28 : 1.18
    }

    private static func glowPeak(for hitIndex: Int) -> Double {
        hitIndex == 2 ? 1.0 : 0.92
    }

    static func dotPulseScale(at elapsed: TimeInterval, hitIndex: Int) -> CGFloat {
        let impact = hitStartTimes[hitIndex]
        guard elapsed >= impact else { return 0 }
        return TargetBoardStyle.hitPulseScale(
            at: elapsed - impact,
            peak: pulsePeak(for: hitIndex)
        )
    }

    static func dotGlowStrength(at elapsed: TimeInterval, hitIndex: Int) -> Double {
        let impact = hitStartTimes[hitIndex]
        guard elapsed >= impact else { return 0 }
        return TargetBoardStyle.hitGlowStrength(
            at: elapsed - impact,
            peak: glowPeak(for: hitIndex)
        )
    }

    static func highlightedRingIndex(at elapsed: TimeInterval) -> Int? {
        for index in hitStartTimes.indices.reversed() {
            guard let ringIndex = TargetBoardStyle.splashHitRingIndices[index] else { continue }
            let impact = hitStartTimes[index]
            if elapsed >= impact && elapsed < impact + hitHoldDuration {
                return ringIndex
            }
        }
        return nil
    }

    static func ringHighlightStrength(at elapsed: TimeInterval) -> Double {
        guard let ringIndex = highlightedRingIndex(at: elapsed) else { return 0 }
        for index in hitStartTimes.indices where TargetBoardStyle.splashHitRingIndices[index] == ringIndex {
            let impact = hitStartTimes[index]
            let fade = impact + hitHoldDuration
            let progress = (elapsed - impact) / max(fade - impact, 0.001)
            return max(0, 1 - progress)
        }
        return 0
    }

    static func centerHighlightStrength(at elapsed: TimeInterval) -> Double {
        let impact = hitStartTimes[2]
        guard elapsed >= impact else { return 0 }
        if elapsed < cleanupStart {
            let holdProgress = min(1, (elapsed - impact) / 0.12)
            let fadeProgress = elapsed >= fullGlowStart + fullGlowDuration * 0.55
                ? max(0, 1 - (elapsed - (fullGlowStart + fullGlowDuration * 0.55)) / 0.28)
                : 1
            return min(holdProgress, fadeProgress)
        }
        return 0
    }

    static func fullBoardGlowStrength(at elapsed: TimeInterval) -> Double {
        guard elapsed >= fullGlowStart, elapsed < cleanupStart else { return 0 }
        let local = (elapsed - fullGlowStart) / fullGlowDuration
        if local < 0.35 { return local / 0.35 }
        return max(0, 1 - (local - 0.35) / 0.65) * 0.9
    }

    static func showEffects(at elapsed: TimeInterval) -> Bool {
        elapsed < cleanupStart
    }

    static func isComplete(at elapsed: TimeInterval) -> Bool {
        elapsed >= totalDuration
    }

    static func hitImpactTime(for hitIndex: Int) -> TimeInterval {
        hitStartTimes[hitIndex]
    }

    static func hitOffset(size: CGFloat, hitIndex: Int) -> CGSize {
        let ringIndex = TargetBoardStyle.splashHitRingIndices[hitIndex]
        let angle = TargetBoardStyle.splashHitAngles[hitIndex]
        return TargetBoardStyle.hitOffset(size: size, ringIndex: ringIndex, angle: angle)
    }
}
