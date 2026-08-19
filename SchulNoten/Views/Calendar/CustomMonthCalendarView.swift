import SwiftUI

struct MultiColorDayMarker: View {
    let colors: [Color]
    let size: CGFloat

    var body: some View {
        ZStack {
            if colors.isEmpty {
                Circle().fill(Color.clear)
            } else if colors.count == 1 {
                Circle().fill(colors[0])
            } else {
                ForEach(Array(colors.enumerated()), id: \.offset) { index, color in
                    Circle()
                        .trim(from: CGFloat(index) / CGFloat(colors.count),
                              to: CGFloat(index + 1) / CGFloat(colors.count))
                        .stroke(color, style: StrokeStyle(lineWidth: size * 0.35, lineCap: .butt))
                        .rotationEffect(.degrees(-90))
                }
                Circle()
                    .fill(DS.card)
                    .frame(width: size * 0.55, height: size * 0.55)
            }
        }
        .frame(width: size, height: size)
    }
}

struct CustomMonthCalendarView: View {
    @Binding var selectedDate: Date
    let events: [CalendarEvent]
    var holidays: [SchoolHoliday] = []
    var onSingleTap: (Date) -> Void
    var onDoubleTap: (Date) -> Void

    @State private var displayedMonth: Date = Date()
  @State private var lastTapDate: Date?
  @State private var lastTapTime: Date?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private let weekdays = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]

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
            ForEach(weekdays, id: \.self) { day in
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
        let dayEvents = events.filter { cal.isDate($0.date, inSameDayAs: date) }
        let colors = Array(Set(dayEvents.map { Color(hex: $0.colorHex) ?? DS.accent })).prefix(4)

        return Button {
            handleTap(date)
        } label: {
            VStack(spacing: 4) {
                Text("\(cal.component(.day, from: date))")
                    .font(.subheadline.weight(isSelected ? .bold : .medium))
                    .foregroundStyle(isSelected ? .white : DS.textPrimary)
                MultiColorDayMarker(colors: Array(colors), size: 14)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background {
                RoundedRectangle(cornerRadius: DS.radiusS)
                    .fill(backgroundColor(isSelected: isSelected, isToday: isToday, isHoliday: isHoliday))
            }
        }
        .buttonStyle(.plain)
    }

    private func backgroundColor(isSelected: Bool, isToday: Bool, isHoliday: Bool) -> Color {
        if isSelected { return DS.accent }
        if isHoliday { return Color(hex: "#5AC8FA")?.opacity(0.22) ?? DS.accent.opacity(0.15) }
        if isToday { return DS.accent.opacity(0.15) }
        return .clear
    }

    private func handleTap(_ date: Date) {
        let now = Date()
        if let last = lastTapDate, let lastTime = lastTapTime,
           last == date, now.timeIntervalSince(lastTime) < 0.35 {
            onDoubleTap(date)
            lastTapDate = nil
            lastTapTime = nil
        } else {
            withAnimation(.easeOut(duration: 0.2)) { selectedDate = date }
            onSingleTap(date)
            lastTapDate = date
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
