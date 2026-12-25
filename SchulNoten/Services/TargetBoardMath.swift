import Foundation
import CoreGraphics

enum TargetBoardMath {
    static let ringCount = 5

    static func scoreBucket(_ points: Double) -> Int {
        Int((min(max(points, 0), 15) * 10).rounded())
    }

    /// Normalisierter Radius 0 = Mitte (15 Pkt.), 1 = Außenrand (0 Pkt.), >1 = außerhalb.
    /// Kontinuierliche lineare Abbildung – keine Ring-Rundung.
    static func normalizedRadius(for points: Double) -> CGFloat {
        let p = min(max(points, 0), 15)
        if p >= 14.75 { return 0.02 }
        if p <= 0.01 { return 1.18 }

        let outer: CGFloat = 1.18
        let inner: CGFloat = 0.02
        let progress = CGFloat(p / 15.0)
        return outer - progress * (outer - inner)
    }

    static func goalZoneRadius(for target: Double, scale: GradingScale = .abitur) -> CGFloat {
        normalizedRadius(for: target, scale: scale)
    }

    static func normalizedRadius(for value: Double, scale: GradingScale) -> CGFloat {
        if scale.higherIsBetter {
            return normalizedRadius(for: value)
        }
        return normalizedRadiusForRegularGrade(value)
    }

    /// Regular 1–6: 1 = exakte Mitte, 2…6 = Ring 2…äußerster Ring.
    static func normalizedRadiusForRegularGrade(_ grade: Double) -> CGFloat {
        let clamped = min(max(grade, 1), 6)
        if clamped <= 1.05 { return 0 }

        func radiusForInteger(_ value: Int) -> CGFloat {
            if value <= 1 { return 0 }
            let ringIndex = min(ringCount - 1, max(0, value - 2))
            return CGFloat(ringIndex + 1) / CGFloat(ringCount)
        }

        let lower = floor(clamped)
        let upper = ceil(clamped)
        if abs(lower - upper) < 0.001 {
            return radiusForInteger(Int(lower.rounded()))
        }

        let progress = clamped - lower
        let lowerRadius = radiusForInteger(Int(lower))
        let upperRadius = radiusForInteger(Int(upper))
        return lowerRadius + (upperRadius - lowerRadius) * CGFloat(progress)
    }

    static func scoreBucket(_ value: Double, scale: GradingScale) -> Int {
        if scale.higherIsBetter {
            return scoreBucket(value)
        }
        return Int((min(max(value, 1), 6) * 10).rounded())
    }

    static func isPerfectHit(_ value: Double, scale: GradingScale) -> Bool {
        if scale.higherIsBetter {
            return isPerfectHit(value)
        }
        return value <= 1.05
    }

    static func hitOffset(size: CGFloat, points: Double, angle: Double) -> CGSize {
        TargetBoardStyle.hitOffset(size: size, points: points, angle: angle)
    }

    static func isPerfectHit(_ points: Double) -> Bool {
        points >= 14.75
    }

    /// Regular 1–6: feste Positionen auf der Zielscheibe (SwiftUI: y nach unten).
    /// 1 = unten rechts, 2 = unten Mitte, 3 = unten links, 4 = oben links, 5 = oben Mitte, 6 = oben rechts.
    static func regularGradeAngle(for grade: Double) -> Double {
        let clamped = min(max(grade, 1), 6)

        func angleForInteger(_ value: Int) -> Double {
            switch value {
            case 1: return .pi / 4
            case 2: return .pi / 2
            case 3: return 3 * .pi / 4
            case 4: return 5 * .pi / 4
            case 5: return 3 * .pi / 2
            case 6: return 7 * .pi / 4
            default: return .pi / 4
            }
        }

        let lower = floor(clamped)
        let upper = ceil(clamped)
        if abs(lower - upper) < 0.001 {
            return angleForInteger(Int(lower.rounded()))
        }

        let progress = clamped - lower
        let lowerAngle = angleForInteger(Int(lower))
        let upperAngle = angleForInteger(Int(upper))
        return lowerAngle + (upperAngle - lowerAngle) * Double(progress)
    }
}
