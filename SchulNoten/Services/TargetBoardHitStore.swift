import Foundation

enum TargetBoardHitStore {
    private static let defaults = UserDefaults.standard

    /// Abitur: zufälliger Winkel pro Ring. Regular: feste Zuordnung nach Notenwert.
    static func angle(for key: String, points: Double?, scale: GradingScale = .abitur) -> Double {
        guard let points else { return 0 }
        if !scale.higherIsBetter {
            return TargetBoardMath.regularGradeAngle(for: points)
        }
        let bucket = TargetBoardMath.scoreBucket(points, scale: scale)
        let storageKey = "targetHit.\(key).\(bucket)"
        if let stored = defaults.object(forKey: storageKey) as? Double {
            return stored
        }
        let angle = Double.random(in: 0..<(2 * Double.pi))
        defaults.set(angle, forKey: storageKey)
        return angle
    }
}
