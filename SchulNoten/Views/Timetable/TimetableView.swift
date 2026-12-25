import SwiftUI

private struct TimetableCellSelection: Identifiable {
    let slotId: UUID
    let weekday: Weekday

    var id: String { "\(slotId.uuidString)-\(weekday.rawValue)" }
}

struct TimetableView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.layoutContentWidth) private var layoutContentWidth
    var embedded: Bool = false
    @State private var isEditing = false
    @State private var selectedCell: TimetableCellSelection?
    @State private var showTimeEditor = false
    @State private var editingSlots: [TimeSlot] = []
    @State private var editingAssignments: [TimetableAssignment] = []
    @State private var gridWidth: CGFloat = 0

    private let weekdays = Weekday.allCases

    var body: some View {
        Group {
            if embedded {
                timetableContent
            } else {
                NavigationStack {
                    timetableContent
                        .navigationTitle(appState.loc("timetable.title"))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
    }

    private var timetableContent: some View {
        VStack(spacing: 0) {
            editModeBar
            if embedded {
                timetableScrollBody(availableHeight: nil)
            } else {
                GeometryReader { geo in
                    timetableScrollBody(availableHeight: geo.size.height)
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            gridWidth = layoutContentWidth
        }
        .onChange(of: layoutContentWidth) { _, width in
            gridWidth = width
        }
        .background(DS.bg)
        .onAppear {
            appState.ensureAllTimetableColors()
        }
        .onChange(of: isEditing) { _, editing in
            if editing {
                beginEditingSession()
            } else {
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    editingSlots = []
                    editingAssignments = []
                }
            }
        }
        .sheet(item: $selectedCell) { cell in
            let assignment = assignment(for: cell)
            SubjectPickerSheet(
                selectedCell: (cell.slotId, cell.weekday),
                initialSubjectId: assignment?.subjectId,
                initialRoomNumber: assignment?.roomNumber ?? "",
                onSelect: assignSubject
            )
        }
        .fullScreenCover(isPresented: $showTimeEditor) {
            TimetableTimeEditorView(
                slots: $editingSlots,
                assignments: $editingAssignments
            )
        }
    }

    private func timetableLayout(for width: CGFloat) -> TimetableLayout {
        TimetableLayout(containerWidth: width, isEditing: isEditing)
    }

    @ViewBuilder
    private func timetableScrollBody(availableHeight: CGFloat?) -> some View {
        let contentWidth = max(gridWidth, layoutContentWidth)
        let layout = timetableLayout(for: contentWidth)
        let gridHeight = totalGridHeight(layout: layout)
        let stack = VStack(alignment: .leading, spacing: 0) {
            headerRow(layout: layout)
            timetableGrid(layout: layout)
            if isEditing {
                editModeFooter
            }
            Spacer(minLength: TimetableLayout.bottomVisualInset)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { gridWidth = proxy.size.width }
                    .onChange(of: proxy.size.width) { _, newWidth in
                        gridWidth = newWidth
                    }
            }
        }

        if embedded {
            stack
        } else if let availableHeight {
            let needsScroll = TimetableLayout.needsVerticalScroll(
                slotCount: lessonSlots.count,
                gridHeight: gridHeight,
                includesEditFooter: isEditing,
                availableHeight: availableHeight
            )
            if needsScroll {
                ScrollView(.vertical, showsIndicators: true) {
                    stack
                }
            } else {
                stack
            }
        } else {
            stack
        }
    }

    private var editModeFooter: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                let source = currentEditingSlots()
                let updated = TimetableLogic.addSlot(source)
                let before = source.filter { !$0.isBreak }.count
                let after = updated.filter { !$0.isBreak }.count
                guard after > before else { return }
                editingSlots = updated
            } label: {
                Label(appState.loc("timetable.addBlock"), systemImage: "plus.circle")
                    .font(.caption)
                    .foregroundStyle(DS.accent)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())

            changeTimesButton
        }
        .padding(.top, 8)
    }

    private func assignment(for cell: TimetableCellSelection) -> TimetableAssignment? {
        if isEditing {
            return editingAssignments.first { $0.slotId == cell.slotId && $0.weekday == cell.weekday }
        }
        return appState.data.timetable.assignment(slotId: cell.slotId, weekday: cell.weekday)
    }

    private func beginEditingSession() {
        editingSlots = appState.data.timetable.slots.isEmpty
            ? TimeSlot.defaultLessonSlots
            : appState.data.timetable.slots
        editingAssignments = appState.data.timetable.assignments
    }

    private func currentEditingSlots() -> [TimeSlot] {
        if !editingSlots.isEmpty {
            return editingSlots
        }
        return appState.data.timetable.slots.isEmpty
            ? TimeSlot.defaultLessonSlots
            : appState.data.timetable.slots
    }

    private func rowHeight(for slot: TimeSlot, layout: TimetableLayout) -> CGFloat {
        layout.rowHeight(for: slot)
    }

    private func rowOffset(for index: Int, layout: TimetableLayout) -> CGFloat {
        guard index > 0 else { return 0 }
        return lessonSlots.prefix(index).reduce(0) { partial, slot in
            partial + layout.rowHeight(for: slot)
        }
    }

    private func groupBlockHeight(_ group: TimetableLessonGroup, layout: TimetableLayout) -> CGFloat {
        let start = group.startPeriod - 1
        let end = group.endPeriod
        guard start >= 0, end <= lessonSlots.count else { return layout.baseRowHeight }
        return (start..<end).reduce(into: CGFloat.zero) { partial, index in
            partial += layout.rowHeight(for: lessonSlots[index])
        }
    }

    private func groupBlockOffset(_ group: TimetableLessonGroup, layout: TimetableLayout) -> CGFloat {
        rowOffset(for: group.startPeriod - 1, layout: layout)
    }

    private var changeTimesButton: some View {
        Button {
            showTimeEditor = true
        } label: {
            HStack {
                Image(systemName: "clock")
                Text(appState.loc("timetable.changeTimes"))
                    .font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(AppTheme.glowAccent.opacity(0.15))
            .foregroundStyle(AppTheme.glowAccent)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var editModeBar: some View {
        HStack {
            if isEditing {
                Text(appState.loc("timetable.editMode"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DS.accent)
            }
            Spacer()
            Button(isEditing ? appState.loc("timetable.done") : appState.loc("timetable.edit")) {
                withAnimation(.spring(response: 0.3)) {
                    if isEditing {
                        saveSlotEdits()
                        isEditing = false
                    } else {
                        beginEditingSession()
                        isEditing = true
                    }
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(DS.accent)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private var lessonSlots: [TimeSlot] {
        let slots = isEditing ? currentEditingSlots() : appState.data.timetable.slots
        return slots.filter { !$0.isBreak }
    }

    private func headerRow(layout: TimetableLayout) -> some View {
        HStack(spacing: 0) {
            Text(appState.loc("timetable.time"))
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(DS.textSecondary)
                .frame(width: layout.timeColumnWidth, alignment: .leading)
            ForEach(weekdays) { day in
                Text(day.localizedShortName(language: appState.language))
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(DS.textPrimary)
                    .frame(width: layout.dayColumnWidth)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            if isEditing {
                Color.clear
                    .frame(width: layout.actionColumnWidth)
            }
        }
        .padding(.bottom, 8)
    }

    private var activeAssignments: [TimetableAssignment] {
        isEditing ? editingAssignments : appState.data.timetable.assignments
    }

    private func totalGridHeight(layout: TimetableLayout) -> CGFloat {
        lessonSlots.reduce(0) { partial, slot in
            partial + layout.rowHeight(for: slot)
        }
    }

    private func timetableGrid(layout: TimetableLayout) -> some View {
        let gridHeight = totalGridHeight(layout: layout)
        return HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                ForEach(lessonSlots) { slot in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(TimeSlot.format(slot.startMinutes))
                        Text(TimeSlot.format(slot.endMinutes))
                    }
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(DS.textSecondary)
                    .frame(width: layout.timeColumnWidth, height: rowHeight(for: slot, layout: layout), alignment: .leading)
                }
            }
            .frame(height: gridHeight, alignment: .top)

            ForEach(weekdays) { day in
                dayColumn(for: day, layout: layout, gridHeight: gridHeight)
            }

            if isEditing {
                VStack(spacing: 0) {
                    ForEach(lessonSlots) { slot in
                        Button {
                            let removedId = slot.id
                            editingSlots = TimetableLogic.removeSlot(currentEditingSlots(), id: removedId)
                            editingAssignments = TimetableLogic.remapAssignments(editingAssignments, removedSlotId: removedId)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .foregroundStyle(.red.opacity(0.8))
                        }
                        .frame(width: layout.actionColumnWidth, height: rowHeight(for: slot, layout: layout))
                    }
                }
                .frame(height: gridHeight, alignment: .top)
            }
        }
    }

    private func dayColumn(for weekday: Weekday, layout: TimetableLayout, gridHeight: CGFloat) -> some View {
        let groups = TimetableLogic.lessonGroups(
            slots: lessonSlots,
            assignments: activeAssignments
        )[weekday] ?? []

        return ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(Array(lessonSlots.enumerated()), id: \.element.id) { index, slot in
                    timetableCellBackground(
                        slotIndex: index,
                        slot: slot,
                        weekday: weekday,
                        layout: layout
                    )
                    .frame(width: layout.dayColumnWidth, height: rowHeight(for: slot, layout: layout))
                }
            }

            ForEach(groups) { group in
                if group.subjectId != nil {
                    mergedBlockLabel(group: group, layout: layout)
                }
            }

            ForEach(groups) { group in
                if group.subjectId != nil, group.slotCount > 1 {
                    let subject = group.subjectId.flatMap { id in
                        appState.data.subjects.first { $0.id == id }
                    }
                    RoundedRectangle(cornerRadius: DS.radiusS)
                        .stroke(subject?.timetableColor.opacity(0.95) ?? DS.border, lineWidth: 1)
                        .frame(
                            width: layout.dayColumnWidth - 2,
                            height: groupBlockHeight(group, layout: layout)
                        )
                        .offset(x: 1, y: groupBlockOffset(group, layout: layout))
                        .allowsHitTesting(false)
                }
            }

            if isEditing {
                ForEach(groups) { group in
                    groupInteractionOverlay(group: group, layout: layout)
                }
            }
        }
        .frame(width: layout.dayColumnWidth, height: gridHeight, alignment: .top)
    }

    private func groupInteractionOverlay(group: TimetableLessonGroup, layout: TimetableLayout) -> some View {
        let width = layout.dayColumnWidth - 2
        let height = groupBlockHeight(group, layout: layout)
        let yOffset = groupBlockOffset(group, layout: layout)

        return Group {
            if group.slotCount > 1, group.subjectId != nil {
                Menu {
                    ForEach(group.startPeriod...group.endPeriod, id: \.self) { period in
                        Button(appState.loc("timetable.editPeriod", period)) {
                            selectedCell = TimetableCellSelection(
                                slotId: lessonSlots[period - 1].id,
                                weekday: group.weekday
                            )
                        }
                    }
                } label: {
                    Color.clear
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    selectedCell = TimetableCellSelection(
                        slotId: group.slotIds[0],
                        weekday: group.weekday
                    )
                } label: {
                    Color.clear
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(width: width, height: height)
        .offset(x: 1, y: yOffset)
        .editShake(isActive: isEditing)
    }

    private func timetableCellBackground(
        slotIndex: Int,
        slot: TimeSlot,
        weekday: Weekday,
        layout: TimetableLayout
    ) -> some View {
        let info = TimetableLogic.cellInfo(
            slotIndex: slotIndex,
            weekday: weekday,
            lessons: lessonSlots,
            assignments: activeAssignments
        )
        let subject = info.subjectId.flatMap { id in
            appState.data.subjects.first { $0.id == id }
        }

        return cellBackgroundShape(info: info, subject: subject)
            .padding(.horizontal, 1)
            .editShake(isActive: isEditing && info.slotCount == 1 && info.subjectId == nil)
    }

    private func cellBackgroundShape(info: TimetableLogic.TimetableCellInfo, subject: Subject?) -> some View {
        let cornerRadius = DS.radiusS
        let fillColor = subject != nil ? subject!.timetableColor.opacity(0.92) : Color.white.opacity(0.04)
        let strokeColor = subject?.timetableColor.opacity(0.95) ?? DS.border

        return ZStack {
            mergeFill(
                position: info.mergePosition,
                slotCount: info.slotCount,
                cornerRadius: cornerRadius,
                fill: fillColor
            )

            if info.mergePosition == .single {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(strokeColor, lineWidth: 1)
            }

            if subject == nil, isEditing {
                Image(systemName: "plus")
                    .font(.caption2)
                    .foregroundStyle(DS.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func mergedBlockLabel(group: TimetableLessonGroup, layout: TimetableLayout) -> some View {
        let subject = group.subjectId.flatMap { id in
            appState.data.subjects.first { $0.id == id }
        }
        let textColor = subject?.usesDarkTimetableText == true
            ? Color.black.opacity(0.88)
            : Color.white.opacity(0.96)
        let secondaryTextColor = subject?.usesDarkTimetableText == true
            ? Color.black.opacity(0.64)
            : Color.white.opacity(0.82)

        return Group {
            if let subject {
                ZStack {
                    VStack(spacing: 2) {
                        Text(subject.name)
                            .font(.system(size: ResponsiveLayout.isPad ? 11 : 9, weight: .semibold))
                            .foregroundStyle(textColor)
                            .lineLimit(labelLineLimit(for: subject.name, slotCount: group.slotCount))
                            .minimumScaleFactor(0.65)
                            .multilineTextAlignment(.center)
                        if let roomNumber = group.roomNumber, !roomNumber.isEmpty {
                            Text(appState.loc("timetable.room", roomNumber))
                                .font(.system(size: ResponsiveLayout.isPad ? 8 : 7, weight: .medium))
                                .foregroundStyle(secondaryTextColor)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .frame(
                    width: layout.dayColumnWidth - 2,
                    height: groupBlockHeight(group, layout: layout)
                )
                .offset(x: 1, y: groupBlockOffset(group, layout: layout))
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func mergeFill(
        position: TimetableLogic.TimetableMergePosition,
        slotCount: Int,
        cornerRadius: CGFloat,
        fill: Color
    ) -> some View {
        switch position {
        case .single:
            RoundedRectangle(cornerRadius: cornerRadius).fill(fill)
        case .top:
            UnevenRoundedRectangle(
                topLeadingRadius: cornerRadius,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: cornerRadius
            )
            .fill(fill)
        case .middle:
            Rectangle().fill(fill)
        case .bottom:
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: cornerRadius,
                bottomTrailingRadius: cornerRadius,
                topTrailingRadius: 0
            )
            .fill(fill)
        }
    }

    private func labelLineLimit(for subjectName: String, slotCount: Int) -> Int {
        if slotCount > 2 { return subjectName.count > 12 ? 4 : 3 }
        if slotCount > 1 { return subjectName.count > 12 ? 3 : 2 }
        return subjectName.count > 14 ? 3 : 2
    }

    private func saveSlotEdits() {
        let slots = TimetableLogic.normalize(currentEditingSlots())
        var assignments = editingAssignments
        let persistedIds = Set(appState.data.timetable.slots.map(\.id))
        let editingIds = Set(slots.map(\.id))
        for id in persistedIds.subtracting(editingIds) {
            assignments = TimetableLogic.remapAssignments(assignments, removedSlotId: id)
        }

        var timetable = appState.data.timetable
        timetable.slots = slots
        timetable.assignments = assignments
        appState.updateTimetable(timetable)
        editingSlots = timetable.slots
        editingAssignments = timetable.assignments
    }

    private func assignSubject(
        _ subjectId: UUID?,
        roomNumber: String,
        applyRoomToAll: Bool,
        cell: (slotId: UUID, weekday: Weekday)
    ) {
        let trimmedRoom = roomNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        var effectiveRoom: String? = trimmedRoom.isEmpty ? nil : trimmedRoom

        if isEditing {
            var assignments = editingAssignments
            assignments.removeAll { $0.slotId == cell.slotId && $0.weekday == cell.weekday }

            if effectiveRoom == nil, let subjectId {
                effectiveRoom = appState.data.timetable.defaultRoomBySubjectId[subjectId.uuidString]
            }

            if subjectId != nil || effectiveRoom != nil {
                assignments.append(
                    TimetableAssignment(
                        slotId: cell.slotId,
                        weekday: cell.weekday,
                        subjectId: subjectId,
                        roomNumber: effectiveRoom
                    )
                )
            }

            if let subjectId {
                appState.ensureTimetableColor(for: subjectId)
            }

            if applyRoomToAll, let subjectId, let room = trimmedRoom.nilIfEmpty {
                for index in assignments.indices where assignments[index].subjectId == subjectId {
                    assignments[index].roomNumber = room
                }
            }

            editingAssignments = assignments
            return
        }

        var timetable = appState.data.timetable
        timetable.assignments.removeAll { $0.slotId == cell.slotId && $0.weekday == cell.weekday }

        if effectiveRoom == nil, let subjectId {
            effectiveRoom = timetable.defaultRoomBySubjectId[subjectId.uuidString]
        }

        if subjectId != nil || effectiveRoom != nil {
            timetable.assignments.append(
                TimetableAssignment(
                    slotId: cell.slotId,
                    weekday: cell.weekday,
                    subjectId: subjectId,
                    roomNumber: effectiveRoom
                )
            )
        }

        if let subjectId {
            appState.ensureTimetableColor(for: subjectId)
        }

        if applyRoomToAll, let subjectId, let room = trimmedRoom.nilIfEmpty {
            timetable.defaultRoomBySubjectId[subjectId.uuidString] = room
            for index in timetable.assignments.indices {
                if timetable.assignments[index].subjectId == subjectId {
                    timetable.assignments[index].roomNumber = room
                }
            }
        }

        appState.updateTimetable(timetable)
    }
}

private struct TimetableLayout {
    static let viewportSlotLimit = 8
    static let standardLessonMinutes = 45
    static let actionColumnWidth: CGFloat = 32
    static let editFooterReserve: CGFloat = 88
    static let bottomVisualInset: CGFloat = 32

    let timeColumnWidth: CGFloat
    let dayColumnWidth: CGFloat
    let actionColumnWidth: CGFloat
    let baseRowHeight: CGFloat

    /// Feste Referenzhöhe für eine Standardstunde (45 Min.) – unabhängig von der Blockanzahl.
    var cellHeight: CGFloat { baseRowHeight }

    func rowHeight(for slot: TimeSlot) -> CGFloat {
        let durationMinutes = max(slot.endMinutes - slot.startMinutes, 1)
        return baseRowHeight * CGFloat(durationMinutes) / CGFloat(Self.standardLessonMinutes)
    }

    static func needsVerticalScroll(
        slotCount: Int,
        gridHeight: CGFloat,
        includesEditFooter: Bool,
        availableHeight: CGFloat
    ) -> Bool {
        if slotCount > viewportSlotLimit { return true }
        let headerHeight: CGFloat = 38
        let footer = includesEditFooter ? editFooterReserve : 0
        let verticalPadding: CGFloat = 16 + bottomVisualInset
        let contentHeight = headerHeight + gridHeight + footer + verticalPadding
        return contentHeight > availableHeight
    }

    init(containerWidth: CGFloat, isEditing: Bool) {
        timeColumnWidth = ResponsiveLayout.isPad ? 44 : 34
        actionColumnWidth = isEditing ? Self.actionColumnWidth : 0
        let horizontalPadding: CGFloat = 16
        let available = max(
            containerWidth - horizontalPadding - timeColumnWidth - actionColumnWidth,
            220
        )
        dayColumnWidth = floor(available / 5)
        baseRowHeight = ResponsiveLayout.isPad ? 52 : 44
    }
}

struct SubjectPickerSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let selectedCell: (slotId: UUID, weekday: Weekday)
    let initialSubjectId: UUID?
    let initialRoomNumber: String
    let onSelect: (UUID?, String, Bool, (slotId: UUID, weekday: Weekday)) -> Void

    @State private var selectedSubjectId: UUID?
    @State private var roomNumber = ""
    @State private var applyRoomToAll = false

    private var selectedSubjectName: String? {
        guard let selectedSubjectId else { return nil }
        return appState.data.subjects.first(where: { $0.id == selectedSubjectId })?.name
    }

    var body: some View {
        NavigationStack {
            ViewThatFits(in: .vertical) {
                pickerScrollContent
                ScrollView {
                    pickerScrollContent
                }
            }
            .background(DS.bg)
            .navigationTitle(appState.loc("timetable.chooseSubject"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.cancel")) { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    onSelect(selectedSubjectId, roomNumber, applyRoomToAll, selectedCell)
                    dismiss()
                } label: {
                    Text(appState.loc("common.save"))
                        .font(.headline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(DS.accent)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(DS.bg)
            }
            .onAppear {
                appState.ensureAllTimetableColors()
                selectedSubjectId = initialSubjectId
                roomNumber = initialRoomNumber
            }
        }
        .preferredColorScheme(.dark)
    }

    private var pickerScrollContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text(appState.loc("timetable.selectSubject"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DS.textSecondary)
                    .textCase(.uppercase)
                    .padding(.horizontal, 16)

                TimetableLeaveEmptyRow(isSelected: selectedSubjectId == nil) {
                    selectedSubjectId = nil
                }

                ForEach(appState.data.subjects) { subject in
                    TimetableSubjectPickerRow(
                        subject: subject,
                        isSelected: selectedSubjectId == subject.id,
                        onSelect: { selectedSubjectId = subject.id }
                    )
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(appState.loc("timetable.roomOptional"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DS.textSecondary)
                    .textCase(.uppercase)
                    .padding(.horizontal, 16)

                TextField(appState.loc("timetable.roomPlaceholder"), text: $roomNumber)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .padding(.horizontal, 16)

                if let subjectName = selectedSubjectName,
                   !roomNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    applyRoomToggle(for: subjectName)
                        .padding(.horizontal, 16)
                }
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func applyRoomToggle(for subjectName: String) -> some View {
        Button {
            applyRoomToAll.toggle()
        } label: {
            HStack {
                Text(appState.loc("timetable.applyRoomToAll", subjectName))
                    .foregroundStyle(DS.textPrimary)
                    .multilineTextAlignment(.leading)
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(applyRoomToAll ? DS.accent.opacity(0.22) : Color.white.opacity(0.06))
                        .frame(width: 28, height: 28)
                    Image(systemName: applyRoomToAll ? "checkmark" : "")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(applyRoomToAll ? DS.accent : .clear)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}

private struct TimetableLeaveEmptyRow: View {
    @Environment(AppState.self) private var appState
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack {
                Text(appState.loc("timetable.leaveEmpty"))
                    .foregroundStyle(DS.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(DS.accent)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? DS.accent.opacity(0.14) : Color.white.opacity(0.04))
            )
            .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }
}

private struct TimetableSubjectPickerRow: View {
    let subject: Subject
    let isSelected: Bool
    let onSelect: () -> Void

    private let colorTouchSize: CGFloat = 44
    private let colorVisualSize: CGFloat = 16

    var body: some View {
        ZStack(alignment: .leading) {
            Button(action: onSelect) {
                HStack(spacing: 12) {
                    Color.clear
                        .frame(width: colorTouchSize - 4, height: colorTouchSize)
                    Text(subject.name)
                        .foregroundStyle(DS.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if isSelected {
                        Image(systemName: "checkmark")
                            .foregroundStyle(DS.accent)
                    }
                }
                .padding(.leading, 8)
                .padding(.trailing, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isSelected ? DS.accent.opacity(0.14) : Color.white.opacity(0.04))
                )
                .contentShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)

            TimetableSubjectColorDotButton(subject: subject, size: colorVisualSize)
                .frame(width: colorTouchSize, height: colorTouchSize)
                .contentShape(Rectangle())
                .padding(.leading, 4)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }
}

private struct TimetableColorPickerTarget: Identifiable {
    let id: UUID
}

private struct TimetableSubjectColorDot: View {
    let colorHex: String
    var size: CGFloat = 14

    var body: some View {
        Circle()
            .fill(Color(hex: colorHex) ?? AppTheme.accent)
            .frame(width: size, height: size)
            .overlay(
                Circle()
                    .stroke(Color.white.opacity(0.28), lineWidth: 1)
            )
    }
}

private struct TimetableSubjectColorDotButton: View {
    @Environment(AppState.self) private var appState
    let subject: Subject
    var size: CGFloat = 14

    @State private var pickerTarget: TimetableColorPickerTarget?

    var body: some View {
        Button {
            pickerTarget = TimetableColorPickerTarget(id: subject.id)
        } label: {
            TimetableSubjectColorDot(
                colorHex: subject.resolvedTimetableColorHex,
                size: size
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(appState.loc("subject.color"))
        .sheet(item: $pickerTarget) { target in
            if let current = appState.data.subjects.first(where: { $0.id == target.id }) {
                TimetableSubjectColorPaletteSheet(subject: current)
            }
        }
    }
}

private struct TimetableColorPickerGrid: View {
    @Binding var selectedColorHex: String
    var swatchSize: CGFloat = 28
    var onPick: ((String) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(SubjectColorPalette.rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 8) {
                    ForEach(row, id: \.self) { hex in
                        Button {
                            selectedColorHex = hex
                            onPick?(hex)
                        } label: {
                            Circle()
                                .fill(Color(hex: hex) ?? AppTheme.accent)
                                .frame(width: swatchSize, height: swatchSize)
                                .overlay(
                                    Circle()
                                        .stroke(
                                            Subject.normalizedColorHex(selectedColorHex) == Subject.normalizedColorHex(hex)
                                                ? Color.white.opacity(0.95)
                                                : Color.white.opacity(0.12),
                                            lineWidth: Subject.normalizedColorHex(selectedColorHex) == Subject.normalizedColorHex(hex) ? 2 : 1
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

private struct TimetableSubjectColorPaletteSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let subject: Subject
    @State private var selectedColorHex: String

    init(subject: Subject) {
        self.subject = subject
        _selectedColorHex = State(initialValue: subject.resolvedTimetableColorHex)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                TimetableColorPickerGrid(selectedColorHex: $selectedColorHex, swatchSize: 32) { newValue in
                    saveTimetableColor(newValue)
                    dismiss()
                }
                .padding()
            }
            .background(DS.bg)
            .navigationTitle(subject.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.cancel")) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
    }

    private func saveTimetableColor(_ newValue: String) {
        guard let current = appState.data.subjects.first(where: { $0.id == subject.id }) else { return }
        let currentHex = current.resolvedTimetableColorHex
        guard Subject.normalizedColorHex(newValue) != Subject.normalizedColorHex(currentHex) else { return }
        var updated = current
        updated.timetableColorHex = newValue
        appState.updateSubject(updated)
    }
}
