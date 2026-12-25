import Foundation

struct Grade: Identifiable, Codable, Equatable {
    var id: UUID
    var subjectId: UUID
    var points: Int?
    var isUngraded: Bool
    var type: GradeType
    var date: Date
    var halbjahr: Int?
    var customWeight: Double?
    var customTitle: String?
    /// Optional short description. Used by the Bavarian Sport Leistungsfach.
    var note: String?
    /// Set only for Leistungsfach Sport. Other subjects leave this nil.
    var sportArea: SportLeistungArea?
    /// Rule profile used when this mark was entered. Keeps an old semester on its original rule.
    var sportRuleId: String?
    /// Cloud merge timestamp; falls back to `date` when unset.
    var syncUpdatedAt: Date?

    var isEmptyPlaceholder: Bool {
        points == nil && !isUngraded
    }

    var isConfigured: Bool {
        points != nil || isUngraded
    }

    init(
        id: UUID = UUID(),
        subjectId: UUID,
        points: Int? = nil,
        isUngraded: Bool = false,
        type: GradeType,
        date: Date = Date(),
        halbjahr: Int? = nil,
        customWeight: Double? = nil,
        customTitle: String? = nil,
        note: String? = nil,
        sportArea: SportLeistungArea? = nil,
        sportRuleId: String? = nil,
        syncUpdatedAt: Date? = nil
    ) {
        self.id = id
        self.subjectId = subjectId
        if let points {
            self.points = min(15, max(0, points))
        } else {
            self.points = nil
        }
        self.isUngraded = isUngraded
        self.type = type
        self.date = date
        self.halbjahr = halbjahr
        self.customWeight = customWeight
        if let customTitle {
            let trimmed = customTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            self.customTitle = trimmed.isEmpty ? nil : trimmed
        } else {
            self.customTitle = nil
        }
        if let note {
            let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
            self.note = trimmed.isEmpty ? nil : trimmed
        } else {
            self.note = nil
        }
        self.sportArea = sportArea
        self.sportRuleId = sportRuleId
        self.syncUpdatedAt = syncUpdatedAt
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(subjectId, forKey: .subjectId)
        try container.encodeIfPresent(points, forKey: .points)
        if isUngraded {
            try container.encode(isUngraded, forKey: .isUngraded)
        }
        try container.encode(type, forKey: .type)
        try container.encode(date, forKey: .date)
        try container.encodeIfPresent(halbjahr, forKey: .halbjahr)
        try container.encodeIfPresent(customWeight, forKey: .customWeight)
        try container.encodeIfPresent(customTitle, forKey: .customTitle)
        try container.encodeIfPresent(note, forKey: .note)
        try container.encodeIfPresent(sportArea, forKey: .sportArea)
        try container.encodeIfPresent(sportRuleId, forKey: .sportRuleId)
        try container.encodeIfPresent(syncUpdatedAt, forKey: .syncUpdatedAt)
    }

    func effectiveWeight(using weights: [GradeType: Double]) -> Double {
        customWeight ?? weights[type] ?? type.defaultWeight
    }

    enum CodingKeys: String, CodingKey {
        case id, subjectId, points, isUngraded, type, date, halbjahr, customWeight, customTitle, note, sportArea, sportRuleId, syncUpdatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        subjectId = try container.decode(UUID.self, forKey: .subjectId)
        points = try container.decodeIfPresent(Int.self, forKey: .points)
        isUngraded = try container.decodeIfPresent(Bool.self, forKey: .isUngraded) ?? false
        type = try container.decode(GradeType.self, forKey: .type)
        date = try container.decode(Date.self, forKey: .date)
        halbjahr = try container.decodeIfPresent(Int.self, forKey: .halbjahr)
        customWeight = try container.decodeIfPresent(Double.self, forKey: .customWeight)
        customTitle = try container.decodeIfPresent(String.self, forKey: .customTitle)
        note = try container.decodeIfPresent(String.self, forKey: .note)
        sportArea = try container.decodeIfPresent(SportLeistungArea.self, forKey: .sportArea)
        sportRuleId = try container.decodeIfPresent(String.self, forKey: .sportRuleId)
        syncUpdatedAt = try container.decodeIfPresent(Date.self, forKey: .syncUpdatedAt)
    }

    var mergeTimestamp: Date { syncUpdatedAt ?? date }
}
