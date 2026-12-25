import Foundation

enum TimetableLogic {

    static func normalize(_ slots: [TimeSlot]) -> [TimeSlot] {
        var result = slots.map { slot -> TimeSlot in
            var s = slot
            let start = clamp(s.startMinutes)
            var end = clamp(s.endMinutes)
            if end <= start { end = min(start + 45, 22 * 60) }
            s.startMinutes = start
            s.endMinutes = end
            return s
        }
        result.sort { $0.startMinutes < $1.startMinutes }
        return result
    }

    static func updateSlot(_ slots: [TimeSlot], id: UUID, start: Int? = nil, end: Int? = nil) -> [TimeSlot] {
        guard let index = slots.firstIndex(where: { $0.id == id }) else { return slots }
        var copy = slots
        var slot = copy[index]
        if let start { slot.startMinutes = clamp(start) }
        if let end { slot.endMinutes = clamp(end) }
        if slot.endMinutes <= slot.startMinutes {
            slot.endMinutes = min(slot.startMinutes + 45, 22 * 60)
        }
        copy[index] = slot
        return normalize(copy)
    }

    static func addSlot(_ slots: [TimeSlot], duration: Int = 45, gap: Int = 15) -> [TimeSlot] {
        let lessons = slots.filter { !$0.isBreak }
        let lastEnd = lessons.map(\.endMinutes).max() ?? 8 * 60
        var start = lastEnd + gap
        if start >= 22 * 60 {
            return slots
        }
        var end = min(start + duration, 22 * 60)
        if end <= start {
            start = max(6 * 60, lastEnd)
            end = min(start + duration, 22 * 60)
        }
        guard start < end else { return slots }
        var copy = slots
        copy.append(TimeSlot(startMinutes: start, endMinutes: end))
        return normalize(copy)
    }

    static func removeSlot(_ slots: [TimeSlot], id: UUID) -> [TimeSlot] {
        normalize(slots.filter { $0.id != id })
    }

    static func remapAssignments(
        _ assignments: [TimetableAssignment],
        removedSlotId: UUID
    ) -> [TimetableAssignment] {
        assignments.filter { $0.slotId != removedSlotId }
    }

    static func mergeConsecutiveSlots(
        _ slots: [TimeSlot],
        selectedIds: Set<UUID>,
        assignments: [TimetableAssignment]
    ) -> (slots: [TimeSlot], assignments: [TimetableAssignment]) {
        let lessons = slots.filter { !$0.isBreak }.sorted { $0.startMinutes < $1.startMinutes }
        let indices = lessons.enumerated()
            .filter { selectedIds.contains($0.element.id) }
            .map(\.offset)
            .sorted()
        guard indices.count >= 2,
              indices.last! - indices.first! == indices.count - 1 else {
            return (slots, assignments)
        }

        let merged = indices.map { lessons[$0] }
        let keeperId = merged[0].id
        let removedIds = Set(merged.dropFirst().map(\.id))

        var updatedSlots = slots.filter { !removedIds.contains($0.id) }
        if let index = updatedSlots.firstIndex(where: { $0.id == keeperId }) {
            updatedSlots[index].startMinutes = merged.first!.startMinutes
            updatedSlots[index].endMinutes = merged.last!.endMinutes
        }
        updatedSlots = normalize(updatedSlots)

        var updatedAssignments = assignments
        for removedId in removedIds {
            let moved = updatedAssignments.filter { $0.slotId == removedId }
            updatedAssignments.removeAll { $0.slotId == removedId }
            for var assignment in moved {
                assignment.slotId = keeperId
                let exists = updatedAssignments.contains {
                    $0.slotId == keeperId && $0.weekday == assignment.weekday
                }
                if !exists {
                    updatedAssignments.append(assignment)
                }
            }
        }

        return (updatedSlots, updatedAssignments)
    }

    private static func clamp(_ minutes: Int) -> Int {
        min(max(minutes, 6 * 60), 22 * 60)
    }
}

struct TimetableLessonGroup: Identifiable, Equatable {
    let weekday: Weekday
    let slotIds: [UUID]
    let startPeriod: Int
    let endPeriod: Int
    let subjectId: UUID?
    let roomNumber: String?

    var id: String { "\(weekday.rawValue)-\(slotIds.map(\.uuidString).joined(separator: "-"))" }
    var slotCount: Int { slotIds.count }
}

extension TimetableLogic {
    static func lessonGroups(
        slots: [TimeSlot],
        assignments: [TimetableAssignment],
        weekdays: [Weekday] = Weekday.allCases
    ) -> [Weekday: [TimetableLessonGroup]] {
        let lessons = slots.filter { !$0.isBreak }.sorted { $0.startMinutes < $1.startMinutes }
        var result: [Weekday: [TimetableLessonGroup]] = [:]

        for weekday in weekdays {
            var groups: [TimetableLessonGroup] = []
            var index = 0

            while index < lessons.count {
                let slot = lessons[index]
                let assignment = assignments.first { $0.slotId == slot.id && $0.weekday == weekday }
                let subjectId = assignment?.subjectId

                if let subjectId {
                    var endIndex = index
                    while endIndex + 1 < lessons.count {
                        let nextSlot = lessons[endIndex + 1]
                        let nextAssignment = assignments.first {
                            $0.slotId == nextSlot.id && $0.weekday == weekday
                        }
                        if nextAssignment?.subjectId == subjectId {
                            endIndex += 1
                        } else {
                            break
                        }
                    }

                    let slotIds = (index...endIndex).map { lessons[$0].id }
                    groups.append(
                        TimetableLessonGroup(
                            weekday: weekday,
                            slotIds: slotIds,
                            startPeriod: index + 1,
                            endPeriod: endIndex + 1,
                            subjectId: subjectId,
                            roomNumber: assignment?.roomNumber
                        )
                    )
                    index = endIndex + 1
                } else {
                    groups.append(
                        TimetableLessonGroup(
                            weekday: weekday,
                            slotIds: [slot.id],
                            startPeriod: index + 1,
                            endPeriod: index + 1,
                            subjectId: nil,
                            roomNumber: nil
                        )
                    )
                    index += 1
                }
            }

            result[weekday] = groups
        }

        return result
    }

    enum TimetableMergePosition: Equatable {
        case single
        case top
        case middle
        case bottom
    }

    struct TimetableCellInfo: Equatable {
        let subjectId: UUID?
        let roomNumber: String?
        let mergePosition: TimetableMergePosition
        let showContent: Bool
        let startPeriod: Int?
        let endPeriod: Int?
        let slotCount: Int
    }

    static func cellInfo(
        slotIndex: Int,
        weekday: Weekday,
        lessons: [TimeSlot],
        assignments: [TimetableAssignment]
    ) -> TimetableCellInfo {
        let slot = lessons[slotIndex]
        let assignment = assignments.first { $0.slotId == slot.id && $0.weekday == weekday }

        guard let subjectId = assignment?.subjectId else {
            return TimetableCellInfo(
                subjectId: nil,
                roomNumber: nil,
                mergePosition: .single,
                showContent: true,
                startPeriod: nil,
                endPeriod: nil,
                slotCount: 1
            )
        }

        var start = slotIndex
        var end = slotIndex
        while start > 0 {
            let previous = lessons[start - 1]
            let previousAssignment = assignments.first { $0.slotId == previous.id && $0.weekday == weekday }
            if previousAssignment?.subjectId == subjectId {
                start -= 1
            } else {
                break
            }
        }
        while end + 1 < lessons.count {
            let next = lessons[end + 1]
            let nextAssignment = assignments.first { $0.slotId == next.id && $0.weekday == weekday }
            if nextAssignment?.subjectId == subjectId {
                end += 1
            } else {
                break
            }
        }

        let slotCount = end - start + 1
        let mergePosition: TimetableMergePosition
        if slotCount == 1 {
            mergePosition = .single
        } else if slotIndex == start {
            mergePosition = .top
        } else if slotIndex == end {
            mergePosition = .bottom
        } else {
            mergePosition = .middle
        }

        let showContent = mergePosition == .single || mergePosition == .top
        let startPeriod = showContent ? start + 1 : nil
        let endPeriod = showContent ? end + 1 : nil

        return TimetableCellInfo(
            subjectId: subjectId,
            roomNumber: assignment?.roomNumber,
            mergePosition: mergePosition,
            showContent: showContent,
            startPeriod: startPeriod,
            endPeriod: endPeriod,
            slotCount: slotCount
        )
    }
}
