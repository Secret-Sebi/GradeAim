import SwiftUI

/// Farbpunkt(e) unter Kalendertagen: 1 Farbe = voller Punkt, 2 = 50/50, 3 = 33/33/33 usw.
struct MultiColorDayMarker: View {
    let colors: [Color]
    let size: CGFloat
    var faded: Bool = false

    var body: some View {
        Group {
            if colors.isEmpty {
                Color.clear
            } else if colors.count == 1 {
                Circle()
                    .fill(colors[0])
            } else {
                ZStack {
                    ForEach(Array(displayColors.enumerated()), id: \.offset) { index, color in
                        let count = CGFloat(displayColors.count)
                        let start = CGFloat(index) / count
                        let end = CGFloat(index + 1) / count
                        Circle()
                            .trim(from: start, to: end)
                            .fill(color)
                            .rotationEffect(.degrees(-90))
                    }
                }
            }
        }
        .opacity(faded ? 0.38 : 1)
        .frame(width: size, height: size)
    }

    private var displayColors: [Color] {
        Array(colors.prefix(4))
    }
}

struct CustomMonthCalendarView: View {
    @Environment(AppState.self) private var appState
    @Binding var selectedDate: Date
    let subjects: [Subject]
    var holidays: [SchoolHoliday] = []
    var onSingleTap: (Date) -> Void
    var onDoubleTap: (Date) -> Void

    private var events: [CalendarEvent] { appState.data.events }

    @State private var displayedMonth: Date = Date()
    @State private var lastTapDate: Date?
    @State private var lastTapTime: Date?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private var weekdayHeaders: [String] {
        Weekday.allCases.map { $0.localizedShortName(language: appState.language) }
            + [
                LocalizationCatalog.localized("weekday.short.sat", language: appState.language),
                LocalizationCatalog.localized("weekday.short.sun", language: appState.language)
            ]
    }

    var body: some View {
        VStack(spacing: DS.spacingM) {
            monthHeader
            weekdayHeader
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(daysInMonth(), id: \.self) { day in
                    if let day {
                        dayCell(day)
                    } else {
                        Color.clear.frame(height: 48)
                    }
                }
            }
        }
        .padding(DS.spacingM)
        .background(DS.card)
        .clipShape(RoundedRectangle(cornerRadius: DS.radiusL))
        .overlay(RoundedRectangle(cornerRadius: DS.radiusL).stroke(DS.border))
    }

    private var monthHeader: some View {
        HStack {
            Button {
                withAnimation(.spring(response: 0.35)) {
                    displayedMonth = Calendar.current.date(byAdding: .month, value: -1, to: displayedMonth) ?? displayedMonth
                }
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.title2)
                    .foregroundStyle(DS.accent)
            }
            Spacer()
            Text(displayedMonth.formatted(.dateTime.month(.wide).year()))
                .font(.headline)
                .foregroundStyle(DS.textPrimary)
            Spacer()
            Button {
                withAnimation(.spring(response: 0.35)) {
                    displayedMonth = Calendar.current.date(byAdding: .month, value: 1, to: displayedMonth) ?? displayedMonth
                }
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title2)
                    .foregroundStyle(DS.accent)
            }
        }
    }

    private var weekdayHeader: some View {
        HStack {
            ForEach(weekdayHeaders, id: \.self) { day in
                Text(day)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DS.textSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func dayCell(_ date: Date) -> some View {
        let cal = Calendar.current
        let isSelected = cal.isDate(date, inSameDayAs: selectedDate)
        let isToday = cal.isDateInToday(date)
        let isHoliday = HolidayService.isHoliday(date, in: holidays)
        let isPast = date < cal.startOfDay(for: Date()) && !isToday
        let dayEvents = events.filter { cal.isDate($0.date, inSameDayAs: date) }
        let markerColors = eventMarkerColors(for: dayEvents)

        return Button {
            handleTap(date)
        } label: {
            VStack(spacing: 4) {
                Text("\(cal.component(.day, from: date))")
                    .font(.subheadline.weight(isSelected || isToday ? .bold : .medium))
                    .foregroundStyle(dayNumberColor(
                        isSelected: isSelected,
                        isToday: isToday,
                        isPast: isPast
                    ))
                MultiColorDayMarker(
                    colors: markerColors,
                    size: markerSize(for: dayEvents.count),
                    faded: isPast
                )
            }
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background {
                RoundedRectangle(cornerRadius: DS.radiusS)
                    .fill(backgroundColor(isSelected: isSelected, isToday: isToday, isHoliday: isHoliday, isPast: isPast))
            }
        }
        .buttonStyle(.plain)
        .modifier(OptionalCalendarHintAnchor(
            enabled: Calendar.current.isDate(date, inSameDayAs: HintCalendar.hintDay(in: displayedMonth))
        ))
    }

    private func eventMarkerColors(for events: [CalendarEvent]) -> [Color] {
        events.prefix(4).compactMap { event in
            Color(hex: event.displayColorHex)
        }
    }

    private func markerSize(for eventCount: Int) -> CGFloat {
        switch eventCount {
        case 0: return 10
        case 1: return 12
        case 2: return 12
        case 3: return 11
        default: return max(8, 12 - CGFloat(eventCount - 1))
        }
    }

    private func dayNumberColor(isSelected: Bool, isToday: Bool, isPast: Bool) -> Color {
        if isToday || isSelected { return .white }
        if isPast { return DS.textPrimary.opacity(0.38) }
        return DS.textPrimary
    }

    private func backgroundColor(isSelected: Bool, isToday: Bool, isHoliday: Bool, isPast: Bool) -> Color {
        if isToday { return DS.accent }
        if isSelected { return DS.accent.opacity(0.38) }
        if isHoliday { return Color(hex: "#5AC8FA")?.opacity(0.22) ?? DS.accent.opacity(0.15) }
        if isPast { return Color.black.opacity(0.18) }
        return .clear
    }

    private func handleTap(_ date: Date) {
        let cal = Calendar.current
        let normalized = cal.startOfDay(for: date)
        let now = Date()
        if let last = lastTapDate, let lastTime = lastTapTime,
           cal.isDate(last, inSameDayAs: normalized), now.timeIntervalSince(lastTime) < 0.35 {
            onDoubleTap(normalized)
            lastTapDate = nil
            lastTapTime = nil
        } else {
            withAnimation(.easeOut(duration: 0.2)) { selectedDate = normalized }
            onSingleTap(normalized)
            lastTapDate = normalized
            lastTapTime = now
        }
    }

    private func daysInMonth() -> [Date?] {
        let cal = Calendar.current
        guard let range = cal.range(of: .day, in: .month, for: displayedMonth),
              let firstOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: displayedMonth)) else { return [] }
        let weekday = (cal.component(.weekday, from: firstOfMonth) + 5) % 7
        var days: [Date?] = Array(repeating: nil, count: weekday)
        for day in range {
            if let date = cal.date(byAdding: .day, value: day - 1, to: firstOfMonth) {
                days.append(date)
            }
        }
        return days
    }
}
