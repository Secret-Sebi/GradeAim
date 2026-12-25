import SwiftUI

struct CustomWeekCalendarView: View {
    @Binding var selectedDate: Date
    let events: [CalendarEvent]
    let subjects: [Subject]

    @State private var weekStart: Date = Date()

    private let weekdays = Weekday.allCases

    var body: some View {
        VStack(spacing: DS.spacingM) {
            weekHeader
            ScrollView(.vertical, showsIndicators: true) {
                HStack(alignment: .top, spacing: 8) {
                    ForEach(weekdays) { day in
                        dayColumn(day)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .top)
            }
            .frame(minHeight: 220, maxHeight: 320)
        }
        .padding(DS.spacingM)
        .background(DS.card)
        .clipShape(RoundedRectangle(cornerRadius: DS.radiusL))
        .overlay(RoundedRectangle(cornerRadius: DS.radiusL).stroke(DS.border))
        .onAppear { alignWeekStart() }
        .onChange(of: selectedDate) { _, _ in alignWeekStart() }
    }

    private var weekHeader: some View {
        HStack {
            Button {
                weekStart = Calendar.current.date(byAdding: .weekOfYear, value: -1, to: weekStart) ?? weekStart
            } label: {
                Image(systemName: "chevron.left").foregroundStyle(DS.accent)
            }
            Spacer()
            Text(weekRangeLabel)
                .font(.headline)
                .foregroundStyle(DS.textPrimary)
            Spacer()
            Button {
                weekStart = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: weekStart) ?? weekStart
            } label: {
                Image(systemName: "chevron.right").foregroundStyle(DS.accent)
            }
        }
    }

    private var weekRangeLabel: String {
        let cal = Calendar.current
        let end = cal.date(byAdding: .day, value: 4, to: weekStart) ?? weekStart
        let f = Date.FormatStyle(date: .abbreviated, time: .omitted)
        return "\(weekStart.formatted(f)) – \(end.formatted(f))"
    }

    private func dayColumn(_ weekday: Weekday) -> some View {
        let cal = Calendar.current
        let date = dateForWeekday(weekday)
        let dayEvents = events.filter { cal.isDate($0.date, inSameDayAs: date) }
        let isSelected = cal.isDate(date, inSameDayAs: selectedDate)
        let isToday = cal.isDateInToday(date)
        let isSelectedOtherDay = isSelected && !isToday

        return VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation { selectedDate = date }
            } label: {
                VStack(spacing: 2) {
                    Text(weekday.shortName)
                        .font(.caption2.weight(.semibold))
                    Text(date.formatted(.dateTime.day().month(.twoDigits)))
                        .font(.caption.weight(isSelected || isToday ? .bold : .regular))
                }
                .foregroundStyle(isToday || isSelectedOtherDay ? .white : DS.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(dayHeaderBackground(isToday: isToday, isSelectedOtherDay: isSelectedOtherDay))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)
            .modifier(OptionalCalendarHintAnchor(
                enabled: cal.isDate(date, inSameDayAs: HintCalendar.hintDay(in: date))
            ))

            VStack(spacing: 6) {
                ForEach(dayEvents) { event in
                    weekEventBlock(event, date: date)
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }

    private func dayHeaderBackground(isToday: Bool, isSelectedOtherDay: Bool) -> Color {
        if isToday { return DS.accent }
        if isSelectedOtherDay { return DS.accent.opacity(0.38) }
        return .clear
    }

    private func weekEventBlock(_ event: CalendarEvent, date: Date) -> some View {
        let isPast = Calendar.current.startOfDay(for: event.date) < Calendar.current.startOfDay(for: Date())
        let color = eventColor(for: event)
        let fadedColor = color.opacity(isPast ? 0.42 : 0.9)

        return Button {
            withAnimation { selectedDate = date }
        } label: {
            Text(event.title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(isPast ? 0.78 : 1))
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(6)
                .background(fadedColor)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }

    private func eventColor(for event: CalendarEvent) -> Color {
        Color(hex: event.displayColorHex) ?? DS.accent
    }

    private func dateForWeekday(_ weekday: Weekday) -> Date {
        let cal = Calendar.current
        let startWeekday = (cal.component(.weekday, from: weekStart) + 5) % 7 + 1
        let offset = weekday.rawValue - startWeekday + 1
        return cal.date(byAdding: .day, value: offset, to: weekStart) ?? weekStart
    }

    private func alignWeekStart() {
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: selectedDate)
        let daysFromMonday = (weekday + 5) % 7
        weekStart = cal.date(byAdding: .day, value: -daysFromMonday, to: cal.startOfDay(for: selectedDate)) ?? selectedDate
    }
}
