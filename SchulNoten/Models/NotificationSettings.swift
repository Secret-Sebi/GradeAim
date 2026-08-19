import Foundation

struct NotificationSettings: Codable, Equatable {
    var globalEnabled: Bool
    var aiEnabled: Bool
    var daysBeforeLesson: Int
    var remindEveningBefore: Bool
    var remindMorningOf: Bool
    var notifyForTests: Bool
    var notifyForKlausuren: Bool
    var notifyForOtherExams: Bool
    var motivationStyle: MotivationStyle

    static let `default` = NotificationSettings(
        globalEnabled: false,
        aiEnabled: false,
        daysBeforeLesson: 1,
        remindEveningBefore: true,
        remindMorningOf: false,
        notifyForTests: true,
        notifyForKlausuren: true,
        notifyForOtherExams: true,
        motivationStyle: .friendly
    )

    init(
        globalEnabled: Bool,
        aiEnabled: Bool,
        daysBeforeLesson: Int,
        remindEveningBefore: Bool,
        remindMorningOf: Bool,
        notifyForTests: Bool,
        notifyForKlausuren: Bool,
        notifyForOtherExams: Bool,
        motivationStyle: MotivationStyle
    ) {
        self.globalEnabled = globalEnabled
        self.aiEnabled = aiEnabled
        self.daysBeforeLesson = daysBeforeLesson
        self.remindEveningBefore = remindEveningBefore
        self.remindMorningOf = remindMorningOf
        self.notifyForTests = notifyForTests
        self.notifyForKlausuren = notifyForKlausuren
        self.notifyForOtherExams = notifyForOtherExams
        self.motivationStyle = motivationStyle
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        globalEnabled = try c.decodeIfPresent(Bool.self, forKey: .globalEnabled) ?? false
        aiEnabled = try c.decodeIfPresent(Bool.self, forKey: .aiEnabled) ?? false
        daysBeforeLesson = try c.decodeIfPresent(Int.self, forKey: .daysBeforeLesson) ?? 1
        remindEveningBefore = try c.decodeIfPresent(Bool.self, forKey: .remindEveningBefore) ?? true
        remindMorningOf = try c.decodeIfPresent(Bool.self, forKey: .remindMorningOf) ?? false
        notifyForTests = try c.decodeIfPresent(Bool.self, forKey: .notifyForTests) ?? true
        notifyForKlausuren = try c.decodeIfPresent(Bool.self, forKey: .notifyForKlausuren) ?? true
        notifyForOtherExams = try c.decodeIfPresent(Bool.self, forKey: .notifyForOtherExams) ?? true
        motivationStyle = try c.decodeIfPresent(MotivationStyle.self, forKey: .motivationStyle) ?? .friendly
    }

    private enum CodingKeys: String, CodingKey {
        case globalEnabled, aiEnabled, daysBeforeLesson, remindEveningBefore, remindMorningOf
        case notifyForTests, notifyForKlausuren, notifyForOtherExams, motivationStyle
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(globalEnabled, forKey: .globalEnabled)
        try c.encode(aiEnabled, forKey: .aiEnabled)
        try c.encode(daysBeforeLesson, forKey: .daysBeforeLesson)
        try c.encode(remindEveningBefore, forKey: .remindEveningBefore)
        try c.encode(remindMorningOf, forKey: .remindMorningOf)
        try c.encode(notifyForTests, forKey: .notifyForTests)
        try c.encode(notifyForKlausuren, forKey: .notifyForKlausuren)
        try c.encode(notifyForOtherExams, forKey: .notifyForOtherExams)
        try c.encode(motivationStyle, forKey: .motivationStyle)
    }
}

enum MotivationStyle: String, Codable, CaseIterable, Identifiable {
    case friendly = "Freundlich"
    case direct = "Direkt"
    case goalFocused = "Zielorientiert"

    var id: String { rawValue }
}
