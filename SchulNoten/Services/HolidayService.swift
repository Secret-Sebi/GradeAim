import Foundation

struct SchoolHoliday: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let startDate: Date
    let endDate: Date

    var dayCount: Int {
        Calendar.current.dateComponents([.day], from: startDate, to: endDate).day.map { $0 + 1 } ?? 0
    }
}

struct SchoolYearInfo {
    let startDate: Date
    let endDate: Date
    let progress: Double
    let daysRemaining: Int
    let percentComplete: Int
    let totalDays: Int
    let daysElapsed: Int
}

enum HolidayService {

    static func holidays(for bundesland: Bundesland, schoolYear: String) -> [SchoolHoliday] {
        let year = schoolYearStartYear(from: schoolYear)
        return HolidayData.holidays(for: bundesland, schoolYearStart: year)
    }

    static func nextHoliday(from date: Date = Date(), bundesland: Bundesland, schoolYear: String) -> SchoolHoliday? {
        let year = schoolYearStartYear(from: schoolYear)
        let current = HolidayData.holidays(for: bundesland, schoolYearStart: year)
        let nextYear = HolidayData.holidays(for: bundesland, schoolYearStart: year + 1)
        let all = (current + nextYear).sorted { $0.startDate < $1.startDate }

        return all
            .filter { $0.endDate >= Calendar.current.startOfDay(for: date) }
            .first
    }

    static func isHoliday(_ date: Date, in holidays: [SchoolHoliday]) -> Bool {
        let day = Calendar.current.startOfDay(for: date)
        return holidays.contains { holiday in
            day >= Calendar.current.startOfDay(for: holiday.startDate)
                && day <= Calendar.current.startOfDay(for: holiday.endDate)
        }
    }

    static func daysUntilNextHoliday(from date: Date = Date(), bundesland: Bundesland, schoolYear: String) -> Int? {
        guard let next = nextHoliday(from: date, bundesland: bundesland, schoolYear: schoolYear) else {
            return nil
        }
        return Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: date),
            to: Calendar.current.startOfDay(for: next.startDate)
        ).day
    }

    private static func schoolYearStartYear(from label: String) -> Int {
        let parts = label.split(separator: "/")
        guard let first = parts.first, let year = Int(first) else {
            return Calendar.current.component(.year, from: Date())
        }
        return year
    }
}

enum SchoolYearService {

    static func schoolYearBounds(
        bundesland: Bundesland,
        schoolYearLabel: String
    ) -> (start: Date, end: Date) {
        let year = schoolYearStartYear(from: schoolYearLabel)
        let cal = Calendar.current
        let previousLabel = "\(year - 1)/\(String(format: "%02d", year % 100))"
        let previous = HolidayService.holidays(for: bundesland, schoolYear: previousLabel)
        let current = HolidayService.holidays(for: bundesland, schoolYear: schoolYearLabel)

        let fallbackStart = cal.date(from: DateComponents(year: year, month: 8, day: 1)) ?? Date()
        let fallbackEnd = cal.date(from: DateComponents(year: year + 1, month: 7, day: 31)) ?? Date()

        guard let previousSummer = previous.first(where: { $0.name == "Sommerferien" }),
              let currentSummer = current.first(where: { $0.name == "Sommerferien" }) else {
            return (fallbackStart, fallbackEnd)
        }

        let start = cal.date(byAdding: .day, value: 1, to: previousSummer.endDate) ?? fallbackStart
        let end = currentSummer.startDate
        return (start, end)
    }

    static func schoolYearInfo(
        bundesland: Bundesland,
        schoolYearLabel: String,
        referenceDate: Date = Date()
    ) -> SchoolYearInfo {
        let bounds = schoolYearBounds(bundesland: bundesland, schoolYearLabel: schoolYearLabel)
        let cal = Calendar.current

        let totalDays = max(cal.dateComponents([.day], from: bounds.start, to: bounds.end).day ?? 1, 1)
        let elapsed = cal.dateComponents([.day], from: bounds.start, to: referenceDate).day ?? 0
        let clampedElapsed = min(max(elapsed, 0), totalDays)
        let remaining = max(totalDays - clampedElapsed, 0)
        let progress = Double(clampedElapsed) / Double(totalDays)

        return SchoolYearInfo(
            startDate: bounds.start,
            endDate: bounds.end,
            progress: progress,
            daysRemaining: remaining,
            percentComplete: Int((progress * 100).rounded()),
            totalDays: totalDays,
            daysElapsed: clampedElapsed
        )
    }

    private static func schoolYearStartYear(from label: String) -> Int {
        let parts = label.split(separator: "/")
        guard let first = parts.first, let year = Int(first) else {
            return Calendar.current.component(.year, from: Date())
        }
        return year
    }
}
