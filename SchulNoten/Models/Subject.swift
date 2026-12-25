import Foundation
import SwiftUI

enum CourseType: String, Codable, CaseIterable, Identifiable {
    case lk = "LK"
    case gk = "GK"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lk: return "LK"
        case .gk: return "GK"
        }
    }

    func localizedDisplayName(language: AppLanguage) -> String {
        switch self {
        case .lk: return LocalizationCatalog.localized("courseType.lk", language: language)
        case .gk: return LocalizationCatalog.localized("courseType.gk", language: language)
        }
    }
}

enum RegularSubjectType: String, Codable, CaseIterable, Identifiable {
    case main = "main"
    case secondary = "secondary"

    var id: String { rawValue }

    func localizedDisplayName(language: AppLanguage) -> String {
        switch self {
        case .main:
            return LocalizationCatalog.localized("regularSubjectType.main", language: language)
        case .secondary:
            return LocalizationCatalog.localized("regularSubjectType.secondary", language: language)
        }
    }
}

struct Subject: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var colorHex: String
    var timetableColorHex: String?
    var targetPoints: Double?
    var targetPointsByHalbjahr: [String: Double]
    var plannedPerformances: [PlannedPerformance]
    var notificationsEnabled: Bool
    var includedInOverallByHalbjahr: [String: Bool]
    var courseType: CourseType
    var courseTypeByHalbjahr: [String: CourseType]
    var overallPointsOverrideByHalbjahr: [String: Double]
    var smallPerformancesLabelByHalbjahr: [String: String]
    var performanceWeights: SubjectPerformanceWeights
    var regularSubjectType: RegularSubjectType
    var syncUpdatedAt: Date?

    init(
        id: UUID = UUID(),
        name: String,
        colorHex: String = Subject.randomColorHex(),
        targetPoints: Double? = nil,
        targetPointsByHalbjahr: [String: Double] = [:],
        plannedPerformances: [PlannedPerformance] = [],
        notificationsEnabled: Bool = true,
        includedInOverallByHalbjahr: [String: Bool] = [:],
        courseType: CourseType = .gk,
        courseTypeByHalbjahr: [String: CourseType] = [:],
        overallPointsOverrideByHalbjahr: [String: Double] = [:],
        smallPerformancesLabelByHalbjahr: [String: String] = [:],
        performanceWeights: SubjectPerformanceWeights = .default,
        regularSubjectType: RegularSubjectType? = nil
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.targetPoints = targetPoints
        self.targetPointsByHalbjahr = targetPointsByHalbjahr
        self.plannedPerformances = plannedPerformances
        self.notificationsEnabled = notificationsEnabled
        self.includedInOverallByHalbjahr = includedInOverallByHalbjahr
        self.courseType = courseType
        self.courseTypeByHalbjahr = courseTypeByHalbjahr
        self.overallPointsOverrideByHalbjahr = overallPointsOverrideByHalbjahr
        self.smallPerformancesLabelByHalbjahr = smallPerformancesLabelByHalbjahr
        self.performanceWeights = performanceWeights
        self.regularSubjectType = regularSubjectType ?? Subject.defaultRegularSubjectType(for: name)
    }

    static func defaultRegularSubjectType(for name: String) -> RegularSubjectType {
        let mainSubjectNames: Set<String> = [
            normalizedName("Mathematik"),
            normalizedName("Deutsch"),
            normalizedName("Englisch")
        ]
        return mainSubjectNames.contains(normalizedName(name)) ? .main : .secondary
    }

    func courseType(for halbjahr: Int) -> CourseType {
        courseType
    }

    mutating func setCourseType(_ type: CourseType, for halbjahr: Int) {
        courseType = type
        for term in 1...4 {
            courseTypeByHalbjahr["\(term)"] = type
        }
    }

    func isIncludedInOverall(for halbjahr: Int) -> Bool {
        includedInOverallByHalbjahr["\(halbjahr)"] ?? true
    }

    func isEffectivelyIncludedInOverall(for halbjahr: Int) -> Bool {
        if courseType == .lk { return true }
        return isIncludedInOverall(for: halbjahr)
    }

    mutating func setIncludedInOverall(_ included: Bool, for halbjahr: Int) {
        includedInOverallByHalbjahr["\(halbjahr)"] = included
    }

    var color: Color {
        Color(hex: colorHex) ?? AppTheme.accent
    }

    var timetableColor: Color {
        Color(hex: resolvedTimetableColorHex) ?? AppTheme.accent
    }

    var resolvedTimetableColorHex: String {
        timetableColorHex ?? SubjectColorPalette.defaultAssignmentOrder[0]
    }

    var totalPlannedCount: Int {
        plannedPerformances.reduce(0) { $0 + $1.count }
    }

    static let presetNames = [
        "Mathematik", "Deutsch", "Englisch", "Physik", "Chemie",
        "Biologie", "Geschichte", "Geografie", "Informatik",
        "Sport", "Kunst", "Musik"
    ]

    static let suggestedNames = [
        "Deutsch", "Mathematik", "Englisch", "Französisch", "Latein", "Spanisch",
        "Geschichte", "Geographie", "Erdkunde", "Politik", "Politik und Gesellschaft",
        "Wirtschaft und Recht", "W-Seminar",
        "Biologie", "Chemie", "Physik", "Informatik", "Religion", "Ethik", "Philosophie",
        "Kunst", "Musik", "Sport"
    ]

    static func normalizedName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static let presetColors: [String] = SubjectColorPalette.allHexValues

    static let legacyAccentColors: [String] = [
        "#5B8DEF", "#48BB78", "#ED8936", "#9F7AEA", "#38B2AC", "#667EEA", "#F56565", "#ECC94B",
    ]

    static func normalizedColorHex(_ hex: String) -> String {
        hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    static func preferredTimetableColorHex(among subjects: [Subject], excluding subjectId: UUID? = nil) -> String {
        let used = Set(
            subjects
                .filter { $0.id != subjectId }
                .compactMap(\.timetableColorHex)
                .map { normalizedColorHex($0) }
        )
        if let unused = SubjectColorPalette.defaultAssignmentOrder.first(where: { !used.contains(normalizedColorHex($0)) }) {
            return unused
        }
        if let unused = presetColors.first(where: { !used.contains(normalizedColorHex($0)) }) {
            return unused
        }
        let index = subjects.filter { $0.id != subjectId }.count
        return presetColors[index % presetColors.count]
    }

    var usesDarkTimetableText: Bool {
        SubjectColorPalette.usesDarkText(on: resolvedTimetableColorHex)
    }

    static func randomColorHex() -> String {
        legacyAccentColors.randomElement() ?? legacyAccentColors[0]
    }

    static func legacyColorHex(for subjectId: UUID) -> String {
        let index = abs(subjectId.hashValue) % legacyAccentColors.count
        return legacyAccentColors[index]
    }

    static func defaultPlannedPerformances() -> [PlannedPerformance] {
        defaultPlannedPerformances(for: "")
    }

    static func defaultPlannedPerformances(for name: String) -> [PlannedPerformance] {
        SubjectGradingRule.rule(for: name) == .smallOnly
            ? [
                PlannedPerformance(type: .test, count: 2),
                PlannedPerformance(type: .muendlich, count: 4)
            ]
            : [
                PlannedPerformance(type: .klausur, count: 1),
                PlannedPerformance(type: .test, count: 2),
                PlannedPerformance(type: .muendlich, count: 4)
            ]
    }

    var gradingRule: SubjectGradingRule {
        if SubjectGradingRule.isSport(name), courseType == .lk {
            return .standard
        }
        return SubjectGradingRule.rule(for: name)
    }

    func target(for halbjahr: Int, fallback profileTarget: Double) -> Double {
        if let stored = targetPointsByHalbjahr["\(halbjahr)"] {
            return stored
        }
        if halbjahr == 1, let legacy = targetPoints {
            return legacy
        }
        return profileTarget
    }

    mutating func setTarget(_ value: Double?, for halbjahr: Int) {
        let key = "\(halbjahr)"
        if let value {
            targetPointsByHalbjahr[key] = value
        } else {
            targetPointsByHalbjahr.removeValue(forKey: key)
        }
    }

    func overallPointsOverride(for halbjahr: Int) -> Double? {
        overallPointsOverrideByHalbjahr["\(halbjahr)"]
    }

    mutating func setOverallPointsOverride(_ value: Double?, for halbjahr: Int) {
        let key = "\(halbjahr)"
        if let value {
            overallPointsOverrideByHalbjahr[key] = min(15, max(0, value))
        } else {
            overallPointsOverrideByHalbjahr.removeValue(forKey: key)
        }
    }

    func smallPerformancesLabel(for halbjahr: Int, default defaultLabel: String) -> String {
        guard let stored = smallPerformancesLabelByHalbjahr["\(halbjahr)"]?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !stored.isEmpty else {
            return defaultLabel
        }
        return stored
    }

    mutating func setSmallPerformancesLabel(_ label: String?, for halbjahr: Int) {
        let key = "\(halbjahr)"
        let trimmed = label?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmed.isEmpty {
            smallPerformancesLabelByHalbjahr.removeValue(forKey: key)
        } else {
            smallPerformancesLabelByHalbjahr[key] = trimmed
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, name, colorHex, timetableColorHex, targetPoints, targetPointsByHalbjahr, plannedPerformances, notificationsEnabled
        case includedInOverallByHalbjahr
        case courseType
        case courseTypeByHalbjahr
        case wantsImprovement, notificationsMuted
        case overallPointsOverrideByHalbjahr
        case smallPerformancesLabelByHalbjahr
        case performanceWeights
        case regularSubjectType
        case syncUpdatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        colorHex = try c.decode(String.self, forKey: .colorHex)
        timetableColorHex = try c.decodeIfPresent(String.self, forKey: .timetableColorHex)
        targetPoints = try c.decodeIfPresent(Double.self, forKey: .targetPoints)
        targetPointsByHalbjahr = try c.decodeIfPresent([String: Double].self, forKey: .targetPointsByHalbjahr) ?? [:]
        overallPointsOverrideByHalbjahr = try c.decodeIfPresent([String: Double].self, forKey: .overallPointsOverrideByHalbjahr) ?? [:]
        smallPerformancesLabelByHalbjahr = try c.decodeIfPresent([String: String].self, forKey: .smallPerformancesLabelByHalbjahr) ?? [:]
        performanceWeights = try c.decodeIfPresent(SubjectPerformanceWeights.self, forKey: .performanceWeights) ?? .default
        regularSubjectType = try c.decodeIfPresent(RegularSubjectType.self, forKey: .regularSubjectType)
            ?? Subject.defaultRegularSubjectType(for: name)
        syncUpdatedAt = try c.decodeIfPresent(Date.self, forKey: .syncUpdatedAt)
        plannedPerformances = try c.decodeIfPresent([PlannedPerformance].self, forKey: .plannedPerformances) ?? []
        includedInOverallByHalbjahr = try c.decodeIfPresent([String: Bool].self, forKey: .includedInOverallByHalbjahr) ?? [:]
        let legacyCourseTypes = try c.decodeIfPresent([String: CourseType].self, forKey: .courseTypeByHalbjahr) ?? [:]
        courseTypeByHalbjahr = legacyCourseTypes
        if let storedCourseType = try c.decodeIfPresent(CourseType.self, forKey: .courseType) {
            courseType = storedCourseType
        } else if legacyCourseTypes.values.contains(.lk) {
            courseType = .lk
        } else {
            courseType = legacyCourseTypes.values.first ?? .gk
        }
        for term in 1...4 {
            courseTypeByHalbjahr["\(term)"] = courseType
        }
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
        try c.encodeIfPresent(timetableColorHex, forKey: .timetableColorHex)
        try c.encodeIfPresent(targetPoints, forKey: .targetPoints)
        if !targetPointsByHalbjahr.isEmpty {
            try c.encode(targetPointsByHalbjahr, forKey: .targetPointsByHalbjahr)
        }
        try c.encode(plannedPerformances, forKey: .plannedPerformances)
        try c.encode(notificationsEnabled, forKey: .notificationsEnabled)
        if !includedInOverallByHalbjahr.isEmpty {
            try c.encode(includedInOverallByHalbjahr, forKey: .includedInOverallByHalbjahr)
        }
        try c.encode(courseType, forKey: .courseType)
        if !courseTypeByHalbjahr.isEmpty {
            try c.encode(courseTypeByHalbjahr, forKey: .courseTypeByHalbjahr)
        }
        if !overallPointsOverrideByHalbjahr.isEmpty {
            try c.encode(overallPointsOverrideByHalbjahr, forKey: .overallPointsOverrideByHalbjahr)
        }
        if !smallPerformancesLabelByHalbjahr.isEmpty {
            try c.encode(smallPerformancesLabelByHalbjahr, forKey: .smallPerformancesLabelByHalbjahr)
        }
        if performanceWeights != .default {
            try c.encode(performanceWeights, forKey: .performanceWeights)
        }
        if regularSubjectType != .main {
            try c.encode(regularSubjectType, forKey: .regularSubjectType)
        }
    }
}

enum SubjectColorPalette {
    /// Kräftige Stundenplan-Palette, nach Farbfamilien geordnet.
    static let rows: [[String]] = [
        ["#FF5252", "#F44336", "#E53935", "#D32F2F", "#C62828", "#B71C1C", "#8E0000"],
        ["#FF9800", "#FB8C00", "#F57C00", "#EF6C00", "#E65100", "#FF6D00", "#BF360C"],
        ["#FFEB3B", "#FDD835", "#FBC02D", "#F9A825", "#FFD600", "#FFC400", "#FFAB00"],
        ["#66BB6A", "#4CAF50", "#43A047", "#388E3C", "#2E7D32", "#1B5E20", "#00C853"],
        ["#C6FF00", "#AEEA00", "#9E9D24", "#827717", "#AFB42B", "#CDDC39", "#827717"],
        ["#18FFFF", "#00E5FF", "#00BCD4", "#0097A7", "#00838F", "#006064", "#00ACC1"],
        ["#40C4FF", "#29B6F6", "#1E88E5", "#1976D2", "#1565C0", "#0D47A1", "#2962FF"],
        ["#7E57C2", "#673AB7", "#5E35B1", "#512DA8", "#4527A0", "#311B92", "#6200EA"],
        ["#AB47BC", "#9C27B0", "#8E24AA", "#7B1FA2", "#6A1B9A", "#4A148C", "#D500F9"],
        ["#EC407A", "#E91E63", "#D81B60", "#C2185B", "#AD1457", "#880E4F", "#F50057"],
    ]

    static var allHexValues: [String] {
        rows.flatMap { $0 }
    }

    static let defaultAssignmentOrder: [String] = [
        "#E53935", "#FB8C00", "#FBC02D", "#43A047", "#00BCD4", "#1E88E5", "#673AB7", "#E91E63",
        "#FF5252", "#FF9800", "#FFD600", "#66BB6A", "#18FFFF", "#29B6F6", "#512DA8", "#D500F9",
        "#C62828", "#EF6C00", "#F9A825", "#2E7D32", "#0097A7", "#1565C0", "#7B1FA2", "#C2185B",
        "#F44336", "#F57C00", "#FFEB3B", "#4CAF50", "#00E5FF", "#1976D2", "#9C27B0", "#EC407A",
    ]

    static func isPaletteColor(_ hex: String) -> Bool {
        let normalized = Subject.normalizedColorHex(hex)
        return allHexValues.contains { Subject.normalizedColorHex($0) == normalized }
    }

    static func relativeLuminance(for hex: String) -> Double {
        guard let color = Color(hex: hex) else { return 0 }
        let components = UIColor(color).rgbaComponents
        func channel(_ value: Double) -> Double {
            value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        let red = channel(components.red)
        let green = channel(components.green)
        let blue = channel(components.blue)
        return 0.2126 * red + 0.7152 * green + 0.0722 * blue
    }

    static func usesDarkText(on hex: String) -> Bool {
        relativeLuminance(for: hex) > 0.62
    }
}
