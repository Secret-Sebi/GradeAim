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
}

enum HolidayService {

    static func holidays(for bundesland: Bundesland, schoolYear: String) -> [SchoolHoliday] {
        // Schulferien 2025/26 – typische Zeiträume je Bundesland
        // Hinweis: Exakte Daten können leicht abweichen; Nutzer sieht Hinweis in der App.
        let year = schoolYearStartYear(from: schoolYear)
        return holidaysForYear(year: year, bundesland: bundesland)
    }

    static func nextHoliday(from date: Date = Date(), bundesland: Bundesland, schoolYear: String) -> SchoolHoliday? {
        holidays(for: bundesland, schoolYear: schoolYear)
            .filter { $0.endDate >= Calendar.current.startOfDay(for: date) }
            .sorted { $0.startDate < $1.startDate }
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
        return Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: date), to: Calendar.current.startOfDay(for: next.startDate)).day
    }

    private static func schoolYearStartYear(from label: String) -> Int {
        let parts = label.split(separator: "/")
        guard let first = parts.first, let year = Int(first) else { return Calendar.current.component(.year, from: Date()) }
        return year
    }

    private static func holidaysForYear(year: Int, bundesland: Bundesland) -> [SchoolHoliday] {
        let cal = Calendar.current
        func date(_ day: Int, _ month: Int, _ y: Int) -> Date {
            cal.date(from: DateComponents(year: y, month: month, day: day)) ?? Date()
        }

        // Basis-Ferienzeiten – leicht nach Bundesland angepasst
        var holidays: [SchoolHoliday] = [
            SchoolHoliday(name: "Herbstferien", startDate: date(27, 10, year), endDate: date(31, 10, year)),
            SchoolHoliday(name: "Weihnachtsferien", startDate: date(22, 12, year), endDate: date(6, 1, year + 1)),
            SchoolHoliday(name: "Winterferien", startDate: date(2, 2, year + 1), endDate: date(6, 2, year + 1)),
            SchoolHoliday(name: "Osterferien", startDate: date(30, 3, year + 1), endDate: date(10, 4, year + 1)),
            SchoolHoliday(name: "Pfingstferien", startDate: date(19, 5, year + 1), endDate: date(23, 5, year + 1)),
            SchoolHoliday(name: "Sommerferien", startDate: date(28, 7, year + 1), endDate: date(9, 9, year + 1))
        ]

        switch bundesland {
        case .bayern, .badenWuerttemberg:
            holidays[0] = SchoolHoliday(name: "Herbstferien", startDate: date(3, 11, year), endDate: date(7, 11, year))
            holidays[5] = SchoolHoliday(name: "Sommerferien", startDate: date(1, 8, year + 1), endDate: date(13, 9, year + 1))
        case .berlin, .brandenburg:
            holidays[0] = SchoolHoliday(name: "Herbstferien", startDate: date(20, 10, year), endDate: date(31, 10, year))
        case .nordrheinWestfalen:
            holidays[0] = SchoolHoliday(name: "Herbstferien", startDate: date(13, 10, year), endDate: date(24, 10, year))
            holidays[5] = SchoolHoliday(name: "Sommerferien", startDate: date(24, 6, year + 1), endDate: date(5, 8, year + 1))
        case .hessen:
            holidays[5] = SchoolHoliday(name: "Sommerferien", startDate: date(4, 7, year + 1), endDate: date(15, 8, year + 1))
        default:
            break
        }

        return holidays.sorted { $0.startDate < $1.startDate }
    }
}

enum SchoolYearService {

    static func schoolYearInfo(
        bundesland: Bundesland,
        schoolYearLabel: String,
        referenceDate: Date = Date()
    ) -> SchoolYearInfo {
        let year = schoolYearStartYear(from: schoolYearLabel)
        let cal = Calendar.current

        // Schuljahr typischerweise 01.08. – 31.07.
        let start = cal.date(from: DateComponents(year: year, month: 8, day: 1)) ?? referenceDate
        let end = cal.date(from: DateComponents(year: year + 1, month: 7, day: 31)) ?? referenceDate

        let totalDays = max(cal.dateComponents([.day], from: start, to: end).day ?? 1, 1)
        let elapsed = cal.dateComponents([.day], from: start, to: referenceDate).day ?? 0
        let clampedElapsed = min(max(elapsed, 0), totalDays)
        let remaining = max(totalDays - clampedElapsed, 0)
        let progress = Double(clampedElapsed) / Double(totalDays)

        return SchoolYearInfo(
            startDate: start,
            endDate: end,
            progress: progress,
            daysRemaining: remaining,
            percentComplete: Int((progress * 100).rounded())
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
