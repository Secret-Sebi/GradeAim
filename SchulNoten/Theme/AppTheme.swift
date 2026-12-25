import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum AppTheme {
    static let accent = Color(hex: "#5E5CE6") ?? .purple
    static let success = Color(hex: "#30D158") ?? .green
    static let warning = Color(hex: "#FF9F0A") ?? .orange
    static let danger = Color(hex: "#FF453A") ?? .red

    static let screenBackground = Color(hex: "#0A0A0F") ?? .black
    static let cardBackground = Color(hex: "#1C1C1E") ?? Color(.secondarySystemBackground)
    static let cardBorder = Color.white.opacity(0.08)
    static let secondaryText = Color(hex: "#98989D") ?? .secondary
    static let primaryText = Color.white

    // Zielscheiben-Palette: innen (Index 0) → außen (Index 4)
    static let boardDarkGreen = Color(hex: "#0F8A32") ?? .green
    static let boardGreen = Color(hex: "#34C759") ?? .green
    static let boardLightGreen = Color(hex: "#A8E063") ?? .green
    static let boardYellow = Color(hex: "#FFD60A") ?? .yellow
    static let boardOrange = Color(hex: "#FF9F0A") ?? .orange
    static let boardRed = Color(hex: "#FF4A0B") ?? .orange
    static let abiScoreRedOrange = Color(hex: "#FA402B") ?? boardRed

    static func boardRingColor(for index: Int) -> Color {
        switch index {
        case 0: return boardGreen
        case 1: return boardLightGreen
        case 2: return boardYellow
        case 3: return boardOrange
        default: return boardRed
        }
    }

    static var boardCenterDotColor: Color { boardDarkGreen }

    /// Farbverlauf 0–15 passend zur Zielscheiben-Skala.
    static func pointColor(for points: Double) -> Color {
        let p = min(max(points, 0), 15)
        if p == 0 { return boardRed }
        if p <= 3 { return boardRed }
        if p <= 6 { return boardOrange }
        if p <= 9 { return boardYellow }
        if p <= 12 { return boardLightGreen }
        return boardDarkGreen
    }

    private static let green = Color(hex: "#30D158") ?? .green
    private static let yellow = Color(hex: "#FFD60A") ?? .yellow

    /// Hintergrund für Ziel-/Schnittboxen im Regular Mode.
    static func regularGoalAccentBackground(for grade: Double) -> Color {
        regularGradeColor(for: grade).opacity(0.14)
    }

    static func goalAccentBackground(for value: Double, scale: GradingScale) -> Color {
        if scale.higherIsBetter {
            return pointColor(for: value).opacity(0.14)
        }
        return regularGoalAccentBackground(for: value)
    }

    static func targetRingColor(progress: Double) -> Color {
        pointColor(for: progress * 15)
    }

    static func gradeColor(for grade: Double) -> Color {
        pointColor(for: grade)
    }

    static func scoreColor(for value: Double, scale: GradingScale) -> Color {
        if scale.higherIsBetter {
            return pointColor(for: value)
        }
        return regularGradeColor(for: value)
    }

    static func regularGradeColor(for grade: Double) -> Color {
        let clamped = min(max(grade, 1), 6)
        let lower = Int(floor(clamped))
        let upper = Int(ceil(clamped))
        if lower == upper {
            return regularGradeColorInteger(lower)
        }
        let progress = clamped - Double(lower)
        return blendColors(
            regularGradeColorInteger(lower),
            regularGradeColorInteger(upper),
            progress: progress
        )
    }

    static func regularGradeColorInteger(_ grade: Int) -> Color {
        switch grade {
        case 1:
            return boardDarkGreen
        case 2:
            return boardGreen
        case 3:
            return boardLightGreen
        case 4:
            return boardYellow
        case 5:
            return boardOrange
        default:
            return boardRed
        }
    }

    static func goldenPerfectBadgeBackground(cornerRadius: CGFloat, intensity: Double = 1) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(
                LinearGradient(
                    colors: [
                        Color(hex: "#6B4F0A") ?? .brown,
                        Color(hex: "#9A7B0A") ?? .orange,
                        Color(hex: "#7A5C08") ?? .brown
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        (Color(hex: "#C9A227") ?? Color.yellow).opacity(0.55 * intensity),
                        lineWidth: 1
                    )
            )
    }

    static func goldenPerfectBadgeShadowColor(intensity: Double = 1) -> Color {
        (Color(hex: "#9A7B0A") ?? .orange).opacity(0.55 * intensity)
    }

    static func regularBadgeBackground(
        grade: Int,
        cornerRadius: CGFloat = 12,
        glowWhenAchieved: Bool = false
    ) -> some View {
        Group {
            if grade == 1 && glowWhenAchieved {
                goldenPerfectBadgeBackground(cornerRadius: cornerRadius, intensity: 0.9)
            } else {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(regularGradeColorInteger(grade))
            }
        }
    }

    static func regularBadgeShadowColor(grade: Int, glowWhenAchieved: Bool = false) -> Color {
        if grade == 1 && glowWhenAchieved {
            return goldenPerfectBadgeShadowColor(intensity: 0.9)
        }
        if grade == 1 {
            return boardDarkGreen.opacity(0.42)
        }
        return regularGradeColorInteger(grade).opacity(0.42)
    }

    private static func blendColors(_ start: Color, _ end: Color, progress: Double) -> Color {
        let startComponents = UIColor(start).rgbaComponents
        let endComponents = UIColor(end).rgbaComponents
        let t = min(max(progress, 0), 1)
        return Color(
            red: startComponents.red + (endComponents.red - startComponents.red) * t,
            green: startComponents.green + (endComponents.green - startComponents.green) * t,
            blue: startComponents.blue + (endComponents.blue - startComponents.blue) * t,
            opacity: startComponents.alpha + (endComponents.alpha - startComponents.alpha) * t
        )
    }

    static func selectionButtonBackground(
        value: Int,
        scale: GradingScale,
        cornerRadius: CGFloat = 12,
        glowWhenAchieved: Bool = false
    ) -> some View {
        if scale.higherIsBetter {
            return AnyView(pointSelectionButtonBackground(points: value, cornerRadius: cornerRadius))
        }
        return AnyView(regularBadgeBackground(grade: value, cornerRadius: cornerRadius, glowWhenAchieved: glowWhenAchieved))
    }

    static func selectionShadowColor(value: Int, scale: GradingScale, glowWhenAchieved: Bool = false) -> Color {
        if scale.higherIsBetter {
            return pointSelectionShadowColor(for: value)
        }
        return regularBadgeShadowColor(grade: value, glowWhenAchieved: glowWhenAchieved)
    }

    static let glowAccent = Color(hex: "#4F8EF7") ?? accent

    /// Dunkles Gold für besondere Abschluss-Termine (Abitur, Realschul-Abschlussprüfung).
    static let graduationEventAccentHex = CalendarEventKindPalette.graduation

    static var abiturEventAccentHex: String { graduationEventAccentHex }

    static var graduationEventAccent: Color {
        Color(hex: graduationEventAccentHex) ?? Color(hex: "#9A7B0A") ?? boardYellow
    }

    static var abiturEventAccent: Color { graduationEventAccent }

    static var graduationEventGlowColor: Color {
        goldenPerfectBadgeShadowColor(intensity: 0.85)
    }

    static var abiturEventGlowColor: Color { graduationEventGlowColor }

    static func pointSelectionButtonBackground(points: Int, cornerRadius: CGFloat = 12) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(pointColor(for: Double(points)))
    }

    static func pointSelectionShadowColor(for points: Int) -> Color {
        pointColor(for: Double(points)).opacity(0.42)
    }

    static func pointBadgeBackground(points: Int, cornerRadius: CGFloat = 12) -> some View {
        Group {
            if points == 15 {
                goldenPerfectBadgeBackground(cornerRadius: cornerRadius)
            } else {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(pointColor(for: Double(points)))
            }
        }
    }

    static func pointBadgeShadowColor(for points: Int) -> Color {
        if points == 15 {
            return goldenPerfectBadgeShadowColor()
        }
        return pointColor(for: Double(points)).opacity(0.42)
    }

    /// Abi-Prüfungen: eigene Notenfarblogik, unabhängig von der Zielscheibe.
    static func abiPointColor(for points: Int) -> Color {
        let p = min(max(points, 0), 15)
        if p == 0 { return danger }
        if p <= 3 { return abiScoreRedOrange }
        if p <= 6 { return boardOrange }
        if p <= 9 { return boardYellow }
        if p <= 12 { return boardLightGreen }
        return boardDarkGreen
    }

    static func abiPointSelectionButtonBackground(points: Int, cornerRadius: CGFloat = 12) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(abiPointColor(for: points))
    }

    static func abiPointSelectionShadowColor(for points: Int) -> Color {
        abiPointColor(for: points).opacity(0.42)
    }

    static func abiPointBadgeBackground(points: Int, cornerRadius: CGFloat = 8) -> some View {
        Group {
            if points == 15 {
                goldenPerfectBadgeBackground(cornerRadius: cornerRadius)
            } else {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(abiPointColor(for: points))
            }
        }
    }

    static func abiPointBadgeShadowColor(for points: Int) -> Color {
        if points == 15 {
            return goldenPerfectBadgeShadowColor()
        }
        return abiPointColor(for: points).opacity(0.42)
    }

    /// Grün des erreichten Ziels auf der Home-Zielscheibe.
    static var goalReachedDotColor: Color {
        Color(hex: "#57FF45") ?? success
    }
}

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")

        var rgb: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }

        let r = Double((rgb & 0xFF0000) >> 16) / 255
        let g = Double((rgb & 0x00FF00) >> 8) / 255
        let b = Double(rgb & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

#if canImport(UIKit)
extension UIColor {
    var rgbaComponents: (red: Double, green: Double, blue: Double, alpha: Double) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return (Double(red), Double(green), Double(blue), Double(alpha))
    }
}
#endif

struct DarkCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(AppTheme.cardBorder, lineWidth: 1)
            )
    }
}

extension View {
    func darkCard() -> some View {
        modifier(DarkCardModifier())
    }
}
