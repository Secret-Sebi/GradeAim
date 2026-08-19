import Foundation
import SwiftUI

struct Subject: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var colorHex: String
    var targetPoints: Double?
    var plannedPerformances: [PlannedPerformance]
    var notificationsEnabled: Bool

    init(
        id: UUID = UUID(),
        name: String,
        colorHex: String = Subject.randomColorHex(),
        targetPoints: Double? = nil,
        plannedPerformances: [PlannedPerformance] = [],
        notificationsEnabled: Bool = true
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.targetPoints = targetPoints
        self.plannedPerformances = plannedPerformances
        self.notificationsEnabled = notificationsEnabled
    }

    var color: Color {
        Color(hex: colorHex) ?? AppTheme.accent
    }

    var totalPlannedCount: Int {
        plannedPerformances.reduce(0) { $0 + $1.count }
    }

    static let presetNames = [
        "Mathematik", "Deutsch", "Englisch", "Physik", "Chemie",
        "Biologie", "Geschichte", "Geografie", "Informatik",
        "Sport", "Kunst", "Musik"
    ]

    static let presetColors: [String] = [
        "#4F8EF7", "#F75C4F", "#4FD1A5", "#9B59B6", "#F39C12",
        "#1ABC9C", "#E74C3C", "#3498DB", "#2ECC71", "#E67E22",
        "#8E44AD", "#16A085"
    ]

    static func randomColorHex() -> String {
        presetColors.randomElement() ?? "#4F8EF7"
    }

    static func defaultPlannedPerformances() -> [PlannedPerformance] {
        [
            PlannedPerformance(type: .klausur, count: 2),
            PlannedPerformance(type: .test, count: 2),
            PlannedPerformance(type: .muendlich, count: 4)
        ]
    }

    enum CodingKeys: String, CodingKey {
        case id, name, colorHex, targetPoints, plannedPerformances, notificationsEnabled
        case wantsImprovement, notificationsMuted
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        colorHex = try c.decode(String.self, forKey: .colorHex)
        targetPoints = try c.decodeIfPresent(Double.self, forKey: .targetPoints)
        plannedPerformances = try c.decodeIfPresent([PlannedPerformance].self, forKey: .plannedPerformances) ?? []
        if let enabled = try c.decodeIfPresent(Bool.self, forKey: .notificationsEnabled) {
            notificationsEnabled = enabled
        } else {
            let muted = try c.decodeIfPresent(Bool.self, forKey: .notificationsMuted) ?? false
            notificationsEnabled = !muted
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(colorHex, forKey: .colorHex)
        try c.encodeIfPresent(targetPoints, forKey: .targetPoints)
        try c.encode(plannedPerformances, forKey: .plannedPerformances)
        try c.encode(notificationsEnabled, forKey: .notificationsEnabled)
    }
}
