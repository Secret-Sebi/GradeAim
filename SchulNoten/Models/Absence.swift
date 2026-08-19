import Foundation

struct AbsenceRecord: Identifiable, Codable, Equatable {
    var id: UUID
    var date: Date
    var missedHours: Int
    var isFullDay: Bool
    var reason: String
    var hasAttest: Bool
    var attestFileName: String?

    init(
        id: UUID = UUID(),
        date: Date,
        missedHours: Int = 0,
        isFullDay: Bool = false,
        reason: String = "",
        hasAttest: Bool = false,
        attestFileName: String? = nil
    ) {
        self.id = id
        self.date = date
        self.missedHours = max(0, missedHours)
        self.isFullDay = isFullDay
        self.reason = reason
        self.hasAttest = hasAttest
        self.attestFileName = attestFileName
    }
}

struct AbsenceSummary {
    let missedDays: Int
    let missedHours: Int
}

enum AbsenceCalculator {
    static func summary(for records: [AbsenceRecord]) -> AbsenceSummary {
        let days = records.filter(\.isFullDay).count
        let hours = records.reduce(0) { $0 + ($1.isFullDay ? 6 : $1.missedHours) }
        return AbsenceSummary(missedDays: days, missedHours: hours)
    }
}
