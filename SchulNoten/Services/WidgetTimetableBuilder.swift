import Foundation

enum WidgetTimetableBuilder {
    @MainActor
    static func build(from appState: AppState) -> WidgetTimetableSnapshot {
        let now = Date()
        let calendar = Calendar.current

        guard let weekday = weekday(for: now, calendar: calendar) else {
            return WidgetTimetableSnapshot(
                headerTitle: appState.loc("widget.timetable.nextLesson"),
                featuredLesson: nil,
                todayLessons: [],
                emptyMessage: appState.loc("widget.timetable.noSchoolToday")
            )
        }

        let timetable = appState.data.timetable
        let slots = timetable.slots
            .filter { !$0.isBreak }
            .sorted { $0.startMinutes < $1.startMinutes }
        let currentMinutes = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)

        var remaining: [WidgetTimetableLessonSnapshot] = []
        var featuredLesson: WidgetTimetableLessonSnapshot?
        var headerTitle = appState.loc("widget.timetable.nextLesson")

        for (index, slot) in slots.enumerated() {
            guard let assignment = timetable.assignment(slotId: slot.id, weekday: weekday),
                  let subjectId = assignment.subjectId,
                  let subject = appState.data.subjects.first(where: { $0.id == subjectId }) else {
                continue
            }

            let isPast = currentMinutes >= slot.endMinutes
            if isPast { continue }

            let isCurrent = currentMinutes >= slot.startMinutes && currentMinutes < slot.endMinutes
            let snapshot = WidgetTimetableLessonSnapshot(
                timeLabel: TimeSlot.format(slot.startMinutes),
                subjectName: subject.name,
                roomNumber: assignment.roomNumber,
                periodLabel: appState.loc("timetable.periodSingle", index + 1),
                colorHex: subject.resolvedTimetableColorHex,
                isCurrent: isCurrent
            )
            remaining.append(snapshot)

            if featuredLesson == nil {
                featuredLesson = snapshot
                headerTitle = isCurrent
                    ? appState.loc("widget.timetable.now")
                    : appState.loc("widget.timetable.nextLesson")
            } else if isCurrent {
                featuredLesson = snapshot
                headerTitle = appState.loc("widget.timetable.now")
            }
        }

        let emptyMessage = remaining.isEmpty ? appState.loc("widget.timetable.noMoreLessonsToday") : nil
        return WidgetTimetableSnapshot(
            headerTitle: headerTitle,
            featuredLesson: featuredLesson,
            todayLessons: remaining,
            emptyMessage: emptyMessage
        )
    }

    static func weekday(for date: Date, calendar: Calendar = .current) -> Weekday? {
        switch calendar.component(.weekday, from: date) {
        case 2: return .montag
        case 3: return .dienstag
        case 4: return .mittwoch
        case 5: return .donnerstag
        case 6: return .freitag
        default: return nil
        }
    }
}
