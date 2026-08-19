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
        let start = lastEnd + gap
        let end = min(start + duration, 22 * 60)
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

    private static func clamp(_ minutes: Int) -> Int {
        min(max(minutes, 6 * 60), 22 * 60)
    }
}
