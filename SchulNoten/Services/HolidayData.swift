import Foundation

enum HolidayData {

    struct Entry {
        let name: String
        let startDay: Int
        let startMonth: Int
        let startYearOffset: Int
        let endDay: Int
        let endMonth: Int
        let endYearOffset: Int
    }

    /// Offizielle Ferientermine (KMK / Landesministerien), Schuljahr startYear/startYear+1.
    static func holidays(for bundesland: Bundesland, schoolYearStart: Int) -> [SchoolHoliday] {
        let entries = entries(for: bundesland, schoolYearStart: schoolYearStart)
        let cal = Calendar.current
        return entries.map { entry in
            let start = cal.date(from: DateComponents(
                year: schoolYearStart + entry.startYearOffset,
                month: entry.startMonth,
                day: entry.startDay
            )) ?? Date()
            let end = cal.date(from: DateComponents(
                year: schoolYearStart + entry.endYearOffset,
                month: entry.endMonth,
                day: entry.endDay
            )) ?? start
            return SchoolHoliday(name: entry.name, startDate: start, endDate: end)
        }.sorted { $0.startDate < $1.startDate }
    }

    private static func entries(for bundesland: Bundesland, schoolYearStart: Int) -> [Entry] {
        if schoolYearStart <= 2024 {
            return entries2024[bundesland] ?? entries2025[bundesland] ?? []
        }
        if schoolYearStart == 2025 {
            return entries2025[bundesland] ?? []
        }
        if schoolYearStart == 2026 {
            return entries2026[bundesland] ?? entries2025[bundesland] ?? []
        }
        if schoolYearStart == 2027 {
            return entries2027[bundesland] ?? entries2026[bundesland] ?? []
        }
        return entries2027[bundesland] ?? entries2026[bundesland] ?? entries2025[bundesland] ?? []
    }

    // Schuljahr 2025/26 – KMK-Ferienkalender (Stand 09.10.2025)
    private static let entries2025: [Bundesland: [Entry]] = [
        .badenWuerttemberg: [
            .init(name: "Herbstferien", startDay: 27, startMonth: 10, startYearOffset: 0, endDay: 30, endMonth: 10, endYearOffset: 0),
            .init(name: "Herbstferien", startDay: 31, startMonth: 10, startYearOffset: 0, endDay: 31, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 5, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 11, endMonth: 4, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 26, startMonth: 5, startYearOffset: 1, endDay: 5, endMonth: 6, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 30, startMonth: 7, startYearOffset: 1, endDay: 12, endMonth: 9, endYearOffset: 1)
        ],
        .bayern: [
            .init(name: "Herbstferien", startDay: 3, startMonth: 11, startYearOffset: 0, endDay: 7, endMonth: 11, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 5, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 16, startMonth: 2, startYearOffset: 1, endDay: 20, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 10, endMonth: 4, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 26, startMonth: 5, startYearOffset: 1, endDay: 5, endMonth: 6, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 3, startMonth: 8, startYearOffset: 1, endDay: 14, endMonth: 9, endYearOffset: 1)
        ],
        .berlin: [
            .init(name: "Herbstferien", startDay: 20, startMonth: 10, startYearOffset: 0, endDay: 1, endMonth: 11, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 2, startMonth: 2, startYearOffset: 1, endDay: 7, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 10, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 9, startMonth: 7, startYearOffset: 1, endDay: 22, endMonth: 8, endYearOffset: 1)
        ],
        .brandenburg: [
            .init(name: "Herbstferien", startDay: 20, startMonth: 10, startYearOffset: 0, endDay: 1, endMonth: 11, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 2, startMonth: 2, startYearOffset: 1, endDay: 7, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 10, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 9, startMonth: 7, startYearOffset: 1, endDay: 22, endMonth: 8, endYearOffset: 1)
        ],
        .bremen: [
            .init(name: "Herbstferien", startDay: 13, startMonth: 10, startYearOffset: 0, endDay: 25, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 5, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 2, startMonth: 2, startYearOffset: 1, endDay: 3, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 23, startMonth: 3, startYearOffset: 1, endDay: 7, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 2, startMonth: 7, startYearOffset: 1, endDay: 12, endMonth: 8, endYearOffset: 1)
        ],
        .hamburg: [
            .init(name: "Herbstferien", startDay: 20, startMonth: 10, startYearOffset: 0, endDay: 31, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 17, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 2, startMonth: 3, startYearOffset: 1, endDay: 13, endMonth: 3, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 11, startMonth: 5, startYearOffset: 1, endDay: 15, endMonth: 5, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 9, startMonth: 7, startYearOffset: 1, endDay: 19, endMonth: 8, endYearOffset: 1)
        ],
        .hessen: [
            .init(name: "Herbstferien", startDay: 6, startMonth: 10, startYearOffset: 0, endDay: 18, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 10, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 10, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 29, startMonth: 6, startYearOffset: 1, endDay: 7, endMonth: 8, endYearOffset: 1)
        ],
        .mecklenburgVorpommern: [
            .init(name: "Herbstferien", startDay: 20, startMonth: 10, startYearOffset: 0, endDay: 24, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 20, startMonth: 12, startYearOffset: 0, endDay: 3, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 9, startMonth: 2, startYearOffset: 1, endDay: 20, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 8, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 13, startMonth: 7, startYearOffset: 1, endDay: 22, endMonth: 8, endYearOffset: 1)
        ],
        .niedersachsen: [
            .init(name: "Herbstferien", startDay: 13, startMonth: 10, startYearOffset: 0, endDay: 25, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 5, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 2, startMonth: 2, startYearOffset: 1, endDay: 3, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 23, startMonth: 3, startYearOffset: 1, endDay: 7, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 2, startMonth: 7, startYearOffset: 1, endDay: 12, endMonth: 8, endYearOffset: 1)
        ],
        .nordrheinWestfalen: [
            .init(name: "Herbstferien", startDay: 13, startMonth: 10, startYearOffset: 0, endDay: 25, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 6, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 11, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 20, startMonth: 7, startYearOffset: 1, endDay: 1, endMonth: 9, endYearOffset: 1)
        ],
        .rheinlandPfalz: [
            .init(name: "Herbstferien", startDay: 13, startMonth: 10, startYearOffset: 0, endDay: 24, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 7, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 10, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 29, startMonth: 6, startYearOffset: 1, endDay: 7, endMonth: 8, endYearOffset: 1)
        ],
        .saarland: [
            .init(name: "Herbstferien", startDay: 13, startMonth: 10, startYearOffset: 0, endDay: 24, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 16, startMonth: 2, startYearOffset: 1, endDay: 20, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 7, startMonth: 4, startYearOffset: 1, endDay: 17, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 29, startMonth: 6, startYearOffset: 1, endDay: 7, endMonth: 8, endYearOffset: 1)
        ],
        .sachsen: [
            .init(name: "Herbstferien", startDay: 6, startMonth: 10, startYearOffset: 0, endDay: 18, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 9, startMonth: 2, startYearOffset: 1, endDay: 21, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 3, startMonth: 4, startYearOffset: 1, endDay: 10, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 4, startMonth: 7, startYearOffset: 1, endDay: 14, endMonth: 8, endYearOffset: 1)
        ],
        .sachsenAnhalt: [
            .init(name: "Herbstferien", startDay: 13, startMonth: 10, startYearOffset: 0, endDay: 25, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 5, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 31, startMonth: 1, startYearOffset: 1, endDay: 6, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 4, endMonth: 4, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 26, startMonth: 5, startYearOffset: 1, endDay: 29, endMonth: 5, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 4, startMonth: 7, startYearOffset: 1, endDay: 14, endMonth: 8, endYearOffset: 1)
        ],
        .schleswigHolstein: [
            .init(name: "Herbstferien", startDay: 20, startMonth: 10, startYearOffset: 0, endDay: 30, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 19, startMonth: 12, startYearOffset: 0, endDay: 6, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 26, startMonth: 3, startYearOffset: 1, endDay: 10, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 4, startMonth: 7, startYearOffset: 1, endDay: 15, endMonth: 8, endYearOffset: 1)
        ],
        .thueringen: [
            .init(name: "Herbstferien", startDay: 6, startMonth: 10, startYearOffset: 0, endDay: 18, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 3, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 16, startMonth: 2, startYearOffset: 1, endDay: 21, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 7, startMonth: 4, startYearOffset: 1, endDay: 17, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 4, startMonth: 7, startYearOffset: 1, endDay: 14, endMonth: 8, endYearOffset: 1)
        ],
    ]

    // Schuljahr 2026/27 – KMK-Ferienkalender (Stand 09.10.2025)
    private static let entries2026: [Bundesland: [Entry]] = [
        .badenWuerttemberg: [
            .init(name: "Herbstferien", startDay: 26, startMonth: 10, startYearOffset: 0, endDay: 30, endMonth: 10, endYearOffset: 0),
            .init(name: "Herbstferien", startDay: 31, startMonth: 10, startYearOffset: 0, endDay: 31, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 9, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 3, endMonth: 4, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 18, startMonth: 5, startYearOffset: 1, endDay: 29, endMonth: 5, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 29, startMonth: 7, startYearOffset: 1, endDay: 11, endMonth: 9, endYearOffset: 1)
        ],
        .bayern: [
            .init(name: "Herbstferien", startDay: 2, startMonth: 11, startYearOffset: 0, endDay: 6, endMonth: 11, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 24, startMonth: 12, startYearOffset: 0, endDay: 8, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 8, startMonth: 2, startYearOffset: 1, endDay: 12, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 22, startMonth: 3, startYearOffset: 1, endDay: 2, endMonth: 4, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 18, startMonth: 5, startYearOffset: 1, endDay: 28, endMonth: 5, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 2, startMonth: 8, startYearOffset: 1, endDay: 13, endMonth: 9, endYearOffset: 1)
        ],
        .berlin: [
            .init(name: "Herbstferien", startDay: 19, startMonth: 10, startYearOffset: 0, endDay: 31, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 1, startMonth: 2, startYearOffset: 1, endDay: 6, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 22, startMonth: 3, startYearOffset: 1, endDay: 2, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 1, startMonth: 7, startYearOffset: 1, endDay: 14, endMonth: 8, endYearOffset: 1)
        ],
        .brandenburg: [
            .init(name: "Herbstferien", startDay: 19, startMonth: 10, startYearOffset: 0, endDay: 30, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 1, startMonth: 2, startYearOffset: 1, endDay: 6, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 22, startMonth: 3, startYearOffset: 1, endDay: 3, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 1, startMonth: 7, startYearOffset: 1, endDay: 14, endMonth: 8, endYearOffset: 1)
        ],
        .bremen: [
            .init(name: "Herbstferien", startDay: 12, startMonth: 10, startYearOffset: 0, endDay: 24, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 9, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 1, startMonth: 2, startYearOffset: 1, endDay: 2, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 22, startMonth: 3, startYearOffset: 1, endDay: 3, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 8, startMonth: 7, startYearOffset: 1, endDay: 18, endMonth: 8, endYearOffset: 1)
        ],
        .hamburg: [
            .init(name: "Herbstferien", startDay: 19, startMonth: 10, startYearOffset: 0, endDay: 30, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 21, startMonth: 12, startYearOffset: 0, endDay: 1, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 1, startMonth: 3, startYearOffset: 1, endDay: 12, endMonth: 3, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 7, startMonth: 5, startYearOffset: 1, endDay: 14, endMonth: 5, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 1, startMonth: 7, startYearOffset: 1, endDay: 11, endMonth: 8, endYearOffset: 1)
        ],
        .hessen: [
            .init(name: "Herbstferien", startDay: 5, startMonth: 10, startYearOffset: 0, endDay: 17, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 12, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 22, startMonth: 3, startYearOffset: 1, endDay: 2, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 28, startMonth: 6, startYearOffset: 1, endDay: 6, endMonth: 8, endYearOffset: 1)
        ],
        .mecklenburgVorpommern: [
            .init(name: "Herbstferien", startDay: 15, startMonth: 10, startYearOffset: 0, endDay: 24, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 21, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 8, startMonth: 2, startYearOffset: 1, endDay: 19, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 24, startMonth: 3, startYearOffset: 1, endDay: 2, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 5, startMonth: 7, startYearOffset: 1, endDay: 14, endMonth: 8, endYearOffset: 1)
        ],
        .niedersachsen: [
            .init(name: "Herbstferien", startDay: 12, startMonth: 10, startYearOffset: 0, endDay: 24, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 9, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 1, startMonth: 2, startYearOffset: 1, endDay: 2, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 22, startMonth: 3, startYearOffset: 1, endDay: 3, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 8, startMonth: 7, startYearOffset: 1, endDay: 18, endMonth: 8, endYearOffset: 1)
        ],
        .nordrheinWestfalen: [
            .init(name: "Herbstferien", startDay: 17, startMonth: 10, startYearOffset: 0, endDay: 31, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 6, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 22, startMonth: 3, startYearOffset: 1, endDay: 3, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 19, startMonth: 7, startYearOffset: 1, endDay: 31, endMonth: 8, endYearOffset: 1)
        ],
        .rheinlandPfalz: [
            .init(name: "Herbstferien", startDay: 5, startMonth: 10, startYearOffset: 0, endDay: 16, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 8, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 22, startMonth: 3, startYearOffset: 1, endDay: 2, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 28, startMonth: 6, startYearOffset: 1, endDay: 6, endMonth: 8, endYearOffset: 1)
        ],
        .saarland: [
            .init(name: "Herbstferien", startDay: 5, startMonth: 10, startYearOffset: 0, endDay: 16, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 21, startMonth: 12, startYearOffset: 0, endDay: 31, endMonth: 12, endYearOffset: 0),
            .init(name: "Winterferien", startDay: 8, startMonth: 2, startYearOffset: 1, endDay: 12, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 9, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 28, startMonth: 6, startYearOffset: 1, endDay: 6, endMonth: 8, endYearOffset: 1)
        ],
        .sachsen: [
            .init(name: "Herbstferien", startDay: 12, startMonth: 10, startYearOffset: 0, endDay: 24, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 8, startMonth: 2, startYearOffset: 1, endDay: 19, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 26, startMonth: 3, startYearOffset: 1, endDay: 2, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 10, startMonth: 7, startYearOffset: 1, endDay: 20, endMonth: 8, endYearOffset: 1)
        ],
        .sachsenAnhalt: [
            .init(name: "Herbstferien", startDay: 19, startMonth: 10, startYearOffset: 0, endDay: 30, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 21, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 1, startMonth: 2, startYearOffset: 1, endDay: 6, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 22, startMonth: 3, startYearOffset: 1, endDay: 27, endMonth: 3, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 15, startMonth: 5, startYearOffset: 1, endDay: 22, endMonth: 5, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 10, startMonth: 7, startYearOffset: 1, endDay: 20, endMonth: 8, endYearOffset: 1)
        ],
        .schleswigHolstein: [
            .init(name: "Herbstferien", startDay: 12, startMonth: 10, startYearOffset: 0, endDay: 24, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 21, startMonth: 12, startYearOffset: 0, endDay: 6, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 30, startMonth: 3, startYearOffset: 1, endDay: 10, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 3, startMonth: 7, startYearOffset: 1, endDay: 14, endMonth: 8, endYearOffset: 1)
        ],
        .thueringen: [
            .init(name: "Herbstferien", startDay: 12, startMonth: 10, startYearOffset: 0, endDay: 24, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 2, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 1, startMonth: 2, startYearOffset: 1, endDay: 6, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 22, startMonth: 3, startYearOffset: 1, endDay: 3, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 10, startMonth: 7, startYearOffset: 1, endDay: 20, endMonth: 8, endYearOffset: 1)
        ],
    ]

    // Schuljahr 2027/28 – KMK-Ferienkalender (Stand 09.10.2025)
    private static let entries2027: [Bundesland: [Entry]] = [
        .badenWuerttemberg: [
            .init(name: "Herbstferien", startDay: 2, startMonth: 11, startYearOffset: 0, endDay: 6, endMonth: 11, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 8, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 28, startMonth: 2, startYearOffset: 1, endDay: 3, endMonth: 3, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 18, startMonth: 4, startYearOffset: 1, endDay: 22, endMonth: 4, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 6, startMonth: 6, startYearOffset: 1, endDay: 17, endMonth: 6, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 27, startMonth: 7, startYearOffset: 1, endDay: 9, endMonth: 9, endYearOffset: 1)
        ],
        .bayern: [
            .init(name: "Herbstferien", startDay: 2, startMonth: 11, startYearOffset: 0, endDay: 5, endMonth: 11, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 24, startMonth: 12, startYearOffset: 0, endDay: 7, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 10, startMonth: 4, startYearOffset: 1, endDay: 21, endMonth: 4, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 6, startMonth: 6, startYearOffset: 1, endDay: 16, endMonth: 6, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 31, startMonth: 7, startYearOffset: 1, endDay: 11, endMonth: 9, endYearOffset: 1)
        ],
        .berlin: [
            .init(name: "Herbstferien", startDay: 11, startMonth: 10, startYearOffset: 0, endDay: 23, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 31, endMonth: 12, endYearOffset: 0),
            .init(name: "Winterferien", startDay: 31, startMonth: 1, startYearOffset: 1, endDay: 5, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 10, startMonth: 4, startYearOffset: 1, endDay: 22, endMonth: 4, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 1, startMonth: 6, startYearOffset: 1, endDay: 2, endMonth: 6, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 1, startMonth: 7, startYearOffset: 1, endDay: 12, endMonth: 8, endYearOffset: 1)
        ],
        .brandenburg: [
            .init(name: "Herbstferien", startDay: 11, startMonth: 10, startYearOffset: 0, endDay: 23, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 31, endMonth: 12, endYearOffset: 0),
            .init(name: "Winterferien", startDay: 31, startMonth: 1, startYearOffset: 1, endDay: 5, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 10, startMonth: 4, startYearOffset: 1, endDay: 22, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 29, startMonth: 6, startYearOffset: 1, endDay: 12, endMonth: 8, endYearOffset: 1)
        ],
        .bremen: [
            .init(name: "Herbstferien", startDay: 18, startMonth: 10, startYearOffset: 0, endDay: 30, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 8, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 31, startMonth: 1, startYearOffset: 1, endDay: 1, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 10, startMonth: 4, startYearOffset: 1, endDay: 22, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 20, startMonth: 7, startYearOffset: 1, endDay: 30, endMonth: 8, endYearOffset: 1)
        ],
        .hamburg: [
            .init(name: "Herbstferien", startDay: 11, startMonth: 10, startYearOffset: 0, endDay: 22, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 20, startMonth: 12, startYearOffset: 0, endDay: 31, endMonth: 12, endYearOffset: 0),
            .init(name: "Winterferien", startDay: 6, startMonth: 3, startYearOffset: 1, endDay: 17, endMonth: 3, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 22, startMonth: 5, startYearOffset: 1, endDay: 26, endMonth: 5, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 3, startMonth: 7, startYearOffset: 1, endDay: 11, endMonth: 8, endYearOffset: 1)
        ],
        .hessen: [
            .init(name: "Herbstferien", startDay: 4, startMonth: 10, startYearOffset: 0, endDay: 16, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 11, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 5, startMonth: 2, startYearOffset: 1, endDay: 17, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 3, startMonth: 4, startYearOffset: 1, endDay: 14, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 3, startMonth: 7, startYearOffset: 1, endDay: 11, endMonth: 8, endYearOffset: 1)
        ],
        .mecklenburgVorpommern: [
            .init(name: "Herbstferien", startDay: 14, startMonth: 10, startYearOffset: 0, endDay: 23, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 22, startMonth: 12, startYearOffset: 0, endDay: 4, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 18, startMonth: 2, startYearOffset: 1, endDay: 18, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 12, startMonth: 4, startYearOffset: 1, endDay: 21, endMonth: 4, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 2, startMonth: 6, startYearOffset: 1, endDay: 6, endMonth: 6, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 26, startMonth: 6, startYearOffset: 1, endDay: 5, endMonth: 8, endYearOffset: 1)
        ],
        .niedersachsen: [
            .init(name: "Herbstferien", startDay: 16, startMonth: 10, startYearOffset: 0, endDay: 30, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 8, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 31, startMonth: 1, startYearOffset: 1, endDay: 1, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 10, startMonth: 4, startYearOffset: 1, endDay: 22, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 20, startMonth: 7, startYearOffset: 1, endDay: 30, endMonth: 8, endYearOffset: 1)
        ],
        .nordrheinWestfalen: [
            .init(name: "Herbstferien", startDay: 23, startMonth: 10, startYearOffset: 0, endDay: 6, endMonth: 11, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 24, startMonth: 12, startYearOffset: 0, endDay: 8, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 10, startMonth: 4, startYearOffset: 1, endDay: 22, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 10, startMonth: 7, startYearOffset: 1, endDay: 22, endMonth: 8, endYearOffset: 1)
        ],
        .rheinlandPfalz: [
            .init(name: "Herbstferien", startDay: 4, startMonth: 10, startYearOffset: 0, endDay: 15, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 7, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 10, startMonth: 4, startYearOffset: 1, endDay: 21, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 3, startMonth: 7, startYearOffset: 1, endDay: 11, endMonth: 8, endYearOffset: 1)
        ],
        .saarland: [
            .init(name: "Herbstferien", startDay: 4, startMonth: 10, startYearOffset: 0, endDay: 15, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 20, startMonth: 12, startYearOffset: 0, endDay: 31, endMonth: 12, endYearOffset: 0),
            .init(name: "Winterferien", startDay: 21, startMonth: 2, startYearOffset: 1, endDay: 29, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 12, startMonth: 4, startYearOffset: 1, endDay: 21, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 3, startMonth: 7, startYearOffset: 1, endDay: 11, endMonth: 8, endYearOffset: 1)
        ],
        .sachsen: [
            .init(name: "Herbstferien", startDay: 11, startMonth: 10, startYearOffset: 0, endDay: 23, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 1, endMonth: 1, endYearOffset: 1),
            .init(name: "Winterferien", startDay: 14, startMonth: 2, startYearOffset: 1, endDay: 26, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 14, startMonth: 4, startYearOffset: 1, endDay: 22, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 22, startMonth: 7, startYearOffset: 1, endDay: 1, endMonth: 9, endYearOffset: 1)
        ],
        .sachsenAnhalt: [
            .init(name: "Herbstferien", startDay: 18, startMonth: 10, startYearOffset: 0, endDay: 23, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 20, startMonth: 12, startYearOffset: 0, endDay: 31, endMonth: 12, endYearOffset: 0),
            .init(name: "Winterferien", startDay: 7, startMonth: 2, startYearOffset: 1, endDay: 12, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 10, startMonth: 4, startYearOffset: 1, endDay: 22, endMonth: 4, endYearOffset: 1),
            .init(name: "Pfingstferien", startDay: 3, startMonth: 6, startYearOffset: 1, endDay: 10, endMonth: 6, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 22, startMonth: 7, startYearOffset: 1, endDay: 1, endMonth: 9, endYearOffset: 1)
        ],
        .schleswigHolstein: [
            .init(name: "Herbstferien", startDay: 11, startMonth: 10, startYearOffset: 0, endDay: 23, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 8, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 3, startMonth: 4, startYearOffset: 1, endDay: 15, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 24, startMonth: 6, startYearOffset: 1, endDay: 4, endMonth: 8, endYearOffset: 1)
        ],
        .thueringen: [
            .init(name: "Herbstferien", startDay: 9, startMonth: 10, startYearOffset: 0, endDay: 23, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 31, endMonth: 12, endYearOffset: 0),
            .init(name: "Winterferien", startDay: 7, startMonth: 2, startYearOffset: 1, endDay: 12, endMonth: 2, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 3, startMonth: 4, startYearOffset: 1, endDay: 15, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 22, startMonth: 7, startYearOffset: 1, endDay: 1, endMonth: 9, endYearOffset: 1)
        ],
    ]

    // Schuljahr 2024/25 – für Schuljahreswechsel
    private static let entries2024: [Bundesland: [Entry]] = [
        .nordrheinWestfalen: [
            .init(name: "Herbstferien", startDay: 14, startMonth: 10, startYearOffset: 0, endDay: 26, endMonth: 10, endYearOffset: 0),
            .init(name: "Weihnachtsferien", startDay: 23, startMonth: 12, startYearOffset: 0, endDay: 6, endMonth: 1, endYearOffset: 1),
            .init(name: "Osterferien", startDay: 14, startMonth: 4, startYearOffset: 1, endDay: 26, endMonth: 4, endYearOffset: 1),
            .init(name: "Sommerferien", startDay: 21, startMonth: 7, startYearOffset: 1, endDay: 2, endMonth: 9, endYearOffset: 1)
        ]
    ]
}

