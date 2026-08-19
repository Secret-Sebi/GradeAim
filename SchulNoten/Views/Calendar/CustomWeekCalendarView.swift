import SwiftUI

struct CustomWeekCalendarView: View {
    @Binding var selectedDate: Date
    let events: [CalendarEvent]
    let subjects: [Subject]

    @State private var weekStart: Date = Date()

    private let hours = Array(7...18)
    private let weekdays = Weekday.allCases

    var body: some View {
        VStack(spacing: DS.spacingM) {
            weekHeader
            ScrollView {
                HStack(alignment: .top, spacing: 0) {
                    timeColumn
                    ForEach(weekdays) { day in
                        dayColumn(day)
                    }
                }
            }
            .frame(height: 420)
        }
        .padding(DS.spacingM)
        .background(DS.card)
        .clipShape(RoundedRectangle(cornerRadius: DS.radiusL))
        .overlay(RoundedRectangle(cornerRadius: DS.radiusL).stroke(DS.border))
        .onAppear { alignWeekStart() }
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

    private var timeColumn: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: 28)
            ForEach(hours, id: \.self) { hour in
                Text(String(format: "%02d:00", hour))
                    .font(.caption2)
                    .foregroundStyle(DS.textSecondary)
                    .frame(width: 44, height: 52, alignment: .topTrailing)
                    .padding(.trailing, 4)
            }
        }
    }

    private func dayColumn(_ weekday: Weekday) -> some View {
        let cal = Calendar.current
        let date = dateForWeekday(weekday)
        let dayEvents = events.filter { cal.isDate($0.date, inSameDayAs: date) }
        let isSelected = cal.isDate(date, inSameDayAs: selectedDate)

        return VStack(spacing: 0) {
            Button {
                withAnimation { selectedDate = date }
            } label: {
                VStack(spacing: 2) {
                    Text(weekday.shortName)
                        .font(.caption2.weight(.semibold))
                    Text("\(cal.component(.day, from: date))")
                        .font(.caption.weight(isSelected ? .bold : .regular))
                }
                .foregroundStyle(isSelected ? .white : DS.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 28)
                .background(isSelected ? DS.accent : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)

            ZStack(alignment: .top) {
                VStack(spacing: 0) {
                    ForEach(hours, id: \.self) { _ in
                        Rectangle()
                            .fill(Color.white.opacity(0.04))
                            .frame(height: 52)
                            .overlay(Rectangle().frame(height: 1).foregroundStyle(DS.border), alignment: .bottom)
                    }
                }
                ForEach(dayEvents) { event in
                    weekEventBlock(event)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func weekEventBlock(_ event: CalendarEvent) -> some View {
        let cal = Calendar.current
        let hour = cal.component(.hour, from: event.date)
        let minute = cal.component(.minute, from: event.date)
        let top = CGFloat(hour - 7) * 52 + CGFloat(minute) / 60 * 52
        let subject = subjects.first { $0.id == event.subjectId }

        return VStack(alignment: .leading, spacing: 2) {
            Text(event.title)
                .font(.system(size: 9, weight: .semibold))
                .lineLimit(2)
            if event.hasSpecificTime {
                Text(event.date.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 8))
            }
        }
        .foregroundStyle(.white)
        .padding(4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 44)
        .background((Color(hex: event.colorHex) ?? DS.subjectColor(subject)).opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .padding(.horizontal, 2)
        .offset(y: max(0, top))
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
