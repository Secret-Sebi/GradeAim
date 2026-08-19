import SwiftUI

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

    /// Farbverlauf: 0 = rot, 15 = grün
    static func pointColor(for points: Double) -> Color {
        let clamped = min(max(points, 0), 15) / 15.0
        let red = Color(hex: "#FF453A")!
        let yellow = Color(hex: "#FFD60A")!
        let green = Color(hex: "#30D158")!

        if clamped < 0.5 {
            return interpolate(from: red, to: yellow, fraction: clamped * 2)
        } else {
            return interpolate(from: yellow, to: green, fraction: (clamped - 0.5) * 2)
        }
    }

    static func gradeColor(for grade: Double) -> Color {
        pointColor(for: grade)
    }

    private static func interpolate(from: Color, to: Color, fraction: Double) -> Color {
        let f = min(max(fraction, 0), 1)
        // Approximation via UIColor components
        #if canImport(UIKit)
        let fromUI = UIColor(from)
        let toUI = UIColor(to)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        fromUI.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        toUI.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return Color(
            red: Double(r1 + (r2 - r1) * f),
            green: Double(g1 + (g2 - g1) * f),
            blue: Double(b1 + (b2 - b1) * f)
        )
        #else
        return from
        #endif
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
