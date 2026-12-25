import Foundation

struct NotificationSettings: Codable, Equatable {
    var globalEnabled: Bool
    var remindEveningBefore: Bool
    var daysBeforeEvent: Int
    var eveningBeforeHour: Int
    var eveningBeforeMinute: Int

    static let `default` = NotificationSettings(
        globalEnabled: false,
        remindEveningBefore: true,
        daysBeforeEvent: 1,
        eveningBeforeHour: 20,
        eveningBeforeMinute: 0
    )

    init(
        globalEnabled: Bool,
        remindEveningBefore: Bool,
        daysBeforeEvent: Int,
        eveningBeforeHour: Int,
        eveningBeforeMinute: Int
    ) {
        self.globalEnabled = globalEnabled
        self.remindEveningBefore = remindEveningBefore
        self.daysBeforeEvent = daysBeforeEvent
        self.eveningBeforeHour = eveningBeforeHour
        self.eveningBeforeMinute = eveningBeforeMinute
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        globalEnabled = try c.decodeIfPresent(Bool.self, forKey: .globalEnabled) ?? false
        remindEveningBefore = try c.decodeIfPresent(Bool.self, forKey: .remindEveningBefore) ?? true
        daysBeforeEvent = try c.decodeIfPresent(Int.self, forKey: .daysBeforeEvent)
            ?? c.decodeIfPresent(Int.self, forKey: .daysBeforeLesson) ?? 1
        eveningBeforeHour = try c.decodeIfPresent(Int.self, forKey: .eveningBeforeHour) ?? 20
        eveningBeforeMinute = try c.decodeIfPresent(Int.self, forKey: .eveningBeforeMinute) ?? 0
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(globalEnabled, forKey: .globalEnabled)
        try c.encode(remindEveningBefore, forKey: .remindEveningBefore)
        try c.encode(daysBeforeEvent, forKey: .daysBeforeEvent)
        try c.encode(eveningBeforeHour, forKey: .eveningBeforeHour)
        try c.encode(eveningBeforeMinute, forKey: .eveningBeforeMinute)
    }

    private enum CodingKeys: String, CodingKey {
        case globalEnabled, remindEveningBefore, daysBeforeEvent, daysBeforeLesson
        case eveningBeforeHour, eveningBeforeMinute
    }
}
