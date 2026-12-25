import SwiftUI

struct SportLeistungsfachSection: View {
    @Environment(AppState.self) private var appState

    let subject: Subject
    let halbjahr: Int
    let isEditable: Bool

    @State private var editingGrade: Grade?
    @State private var showPoints = false
    @State private var renamingGrade: Grade?
    @State private var draftTitle = ""
    @State private var draftNote = ""

    private var result: SportLeistungsfachResult {
        SportLeistungsfachCalculator.evaluate(
            subjectId: subject.id,
            grades: appState.data.grades,
            halbjahr: halbjahr,
            profile: appState.profile
        )
    }

    private var termGrades: [Grade] {
        appState.grades(for: subject, halbjahr: halbjahr).filter { $0.sportArea != nil }
    }

    private var stateRule: SportStateRule {
        result.rule ?? SportRuleCatalog.rule(for: appState.profile)
    }

    var body: some View {
        switch stateRule.kind {
        case .statutoryFormula:
            bayernBody
        case .areasWithoutArithmeticFinal:
            componentBody
        case .notConfirmed:
            Text(appState.loc("sport.notConfirmed"))
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .darkCard()
        }
    }

    private var bayernBody: some View {
        VStack(alignment: .leading, spacing: 16) {
            areaCard(
                title: appState.loc("sport.fach"),
                practicalTitle: appState.loc("sport.practical"),
                practicalArea: .practical,
                smallTitle: appState.loc("sport.smallSport"),
                smallArea: .sportSmall,
                practicalAverage: result.practicalAverage,
                smallAverage: result.sportSmallAverage,
                rounded: result.fachSportPoints,
                formula: fachFormula
            )

            areaCard(
                title: appState.loc("sport.theory"),
                practicalTitle: appState.loc("sport.schulaufgabe"),
                practicalArea: .theoryExam,
                smallTitle: appState.loc("sport.smallTheory"),
                smallArea: .theorySmall,
                practicalAverage: result.theoryExamPoints.map(Double.init),
                smallAverage: result.theorySmallAverage,
                rounded: result.theoryPoints,
                formula: theoryFormula,
                singlePractical: true
            )

            semesterCard
        }
        .sheet(isPresented: $showPoints) {
            if let grade = editingGrade {
                PointSelectionSheet(subject: subject, editingGrade: grade, gradeType: grade.type)
            }
        }
    }

    private var componentBody: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(appState.loc(stateRule.noteKey))
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            ForEach(stateRule.groups, id: \.titleKey) { group in
                let grades = termGrades.filter { grade in
                    guard let area = grade.sportArea else { return false }
                    return group.areas.contains(area)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(appState.loc(group.titleKey))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                    ForEach(grades) { grade in
                        let displayedTitle = grade.customTitle?.isEmpty == false ? grade.customTitle! : appState.loc(group.titleKey)
                        let canRename = isEditable && grade.sportArea != .klausur && grade.sportArea != .theoryExam && grade.sportArea != .abiturExam
                        PerformanceBlock(
                            title: displayedTitle,
                            points: grade.points,
                            gradingScale: .abitur,
                            action: {
                                guard isEditable else { return }
                                editingGrade = grade
                                showPoints = true
                            },
                            onSwipeDelete: isEditable ? { appState.deleteGrade(grade) } : nil,
                            allowsSwipeDelete: isEditable,
                            onRename: canRename ? {
                                renamingGrade = grade
                                draftTitle = displayedTitle
                            } : nil,
                            renameLabel: appState.loc("subject.renameSmallPerformance")
                        )
                        .popover(isPresented: Binding(
                            get: { renamingGrade?.id == grade.id },
                            set: { if !$0 { renamingGrade = nil } }
                        )) {
                            SmallGradeRenamePopover(
                                label: $draftTitle,
                                defaultLabel: appState.loc(group.titleKey),
                                onSave: {
                                    guard appState.renameSmallGrade(id: grade.id, title: draftTitle) else { return }
                                    renamingGrade = nil
                                },
                                onCancel: { renamingGrade = nil }
                            )
                            .presentationCompactAdaptation(.popover)
                        }
                    }
                    if isEditable {
                        AddRowButton(title: appState.loc(group.titleKey)) {
                            add(group.addArea)
                        }
                    }
                    HStack {
                        Text(appState.loc("sport.areaAverage"))
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                        Spacer()
                        Text(result.componentAverages[group.titleKey].map { BavarianPointRounding.formatDecimal($0) } ?? "–")
                            .font(.headline.bold())
                            .foregroundStyle(AppTheme.primaryText)
                    }
                }
                .darkCard()
            }
            Text(appState.loc("sport.noOfficialFinal"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .darkCard()
        }
        .sheet(isPresented: $showPoints) {
            if let grade = editingGrade {
                PointSelectionSheet(subject: subject, editingGrade: grade, gradeType: grade.type)
            }
        }
    }

    private var fachFormula: String? {
        guard let practical = result.practicalAverage,
              let small = result.sportSmallAverage,
              let raw = result.fachSportRaw,
              let rounded = result.fachSportPoints else { return nil }
        return appState.loc(
            "sport.formulaFach",
            BavarianPointRounding.formatDecimal(practical),
            BavarianPointRounding.formatDecimal(small),
            BavarianPointRounding.formatDecimal(raw),
            rounded
        )
    }

    private var theoryFormula: String? {
        guard let exam = result.theoryExamPoints,
              let small = result.theorySmallAverage,
              let raw = result.theoryRaw,
              let rounded = result.theoryPoints else { return nil }
        return appState.loc(
            "sport.formulaTheory",
            exam,
            BavarianPointRounding.formatDecimal(small),
            BavarianPointRounding.formatDecimal(raw),
            rounded
        )
    }

    private var semesterCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(appState.loc("sport.semester"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)

            HStack {
                summaryColumn(appState.loc("sport.fach"), result.fachSportPoints)
                summaryColumn(appState.loc("sport.theory"), result.theoryPoints)
                summaryColumn(appState.loc("sport.semesterShort"), result.semesterPoints, prominent: true)
            }

            if let points = result.semesterPoints, let raw = result.semesterRaw, let fach = result.fachSportPoints, let theory = result.theoryPoints {
                Text(appState.loc(
                    "sport.formulaSemester",
                    fach,
                    theory,
                    BavarianPointRounding.formatDecimal(raw),
                    points
                ))
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
                Text(appState.loc("sport.gradeLabel", BavarianPointRounding.tendencyLabel(for: points)))
                    .font(.headline.bold())
                    .foregroundStyle(AppTheme.scoreColor(for: Double(points), scale: .abitur))
            } else {
                Text(appState.loc("sport.incomplete"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .darkCard()
    }

    private func summaryColumn(_ title: String, _ points: Int?, prominent: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
            Text(points.map(String.init) ?? "–")
                .font(prominent ? .title2.bold() : .headline.bold())
                .foregroundStyle(points.map { AppTheme.scoreColor(for: Double($0), scale: .abitur) } ?? AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func areaCard(
        title: String,
        practicalTitle: String,
        practicalArea: SportLeistungArea,
        smallTitle: String,
        smallArea: SportLeistungArea,
        practicalAverage: Double?,
        smallAverage: Double?,
        rounded: Int?,
        formula: String?,
        singlePractical: Bool = false
    ) -> some View {
        let practicalGrades = termGrades.filter { $0.sportArea == practicalArea }
        let smallGrades = termGrades.filter { $0.sportArea == smallArea }
        return VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)

            gradeGroup(title: practicalTitle, grades: practicalGrades, area: practicalArea)
            if isEditable, !(singlePractical && !practicalGrades.isEmpty) {
                AddRowButton(title: practicalTitle) {
                    add(practicalArea)
                }
            }
            averageLine(appState.loc(singlePractical ? "sport.examPoints" : "sport.practicalAverage"), practicalAverage)

            gradeGroup(title: smallTitle, grades: smallGrades, area: smallArea)
            if isEditable {
                AddRowButton(title: smallTitle) {
                    add(smallArea)
                }
            }
            averageLine(appState.loc("sport.smallAverage"), smallAverage)

            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.primaryText)
                Spacer()
                Text(rounded.map { "\($0)" } ?? "–")
                    .font(.title3.bold())
                    .foregroundStyle(rounded.map { AppTheme.scoreColor(for: Double($0), scale: .abitur) } ?? AppTheme.secondaryText)
            }
            if let formula {
                Text(formula)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .darkCard()
    }

    private func averageLine(_ title: String, _ value: Double?) -> some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            Spacer()
            Text(value.map { BavarianPointRounding.formatDecimal($0) } ?? "–")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.primaryText)
        }
    }

    private func gradeGroup(title: String, grades: [Grade], area: SportLeistungArea) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
            if grades.isEmpty {
                Text("–")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            ForEach(grades) { grade in
                VStack(alignment: .leading, spacing: 2) {
                    let displayedTitle = grade.customTitle?.isEmpty == false ? grade.customTitle! : title
                    let canRename = isEditable && (area == .sportSmall || area == .theorySmall)
                    PerformanceBlock(
                        title: displayedTitle,
                        points: grade.points,
                        isUngraded: grade.isUngraded,
                        gradingScale: .abitur,
                        action: {
                            guard isEditable else { return }
                            editingGrade = grade
                            showPoints = true
                        },
                        onSwipeDelete: isEditable ? { appState.deleteGrade(grade) } : nil,
                        allowsSwipeDelete: isEditable,
                        onRename: canRename ? {
                            renamingGrade = grade
                            draftTitle = displayedTitle
                        } : nil,
                        renameLabel: appState.loc("subject.renameSmallPerformance")
                    )
                    if let note = grade.note, !note.isEmpty {
                        Text(note)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.secondaryText)
                            .padding(.leading, 4)
                    }
                }
                .popover(isPresented: Binding(
                    get: { renamingGrade?.id == grade.id },
                    set: { if !$0 { renamingGrade = nil } }
                )) {
                    SmallGradeRenamePopover(
                        label: $draftTitle,
                        defaultLabel: title,
                        onSave: {
                            guard appState.renameSmallGrade(id: grade.id, title: draftTitle) else { return }
                            renamingGrade = nil
                        },
                        onCancel: { renamingGrade = nil }
                    )
                    .presentationCompactAdaptation(.popover)
                }
            }
        }
    }

    private func sportTextEditor(defaultTitle: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField(defaultTitle, text: $draftTitle)
                .textFieldStyle(.roundedBorder)
            TextField(appState.loc("sport.note"), text: $draftNote)
                .textFieldStyle(.roundedBorder)
            HStack {
                Button(appState.loc("common.cancel")) { renamingGrade = nil }
                    .buttonStyle(.bordered)
                Spacer()
                Button(appState.loc("common.save")) {
                    if let grade = renamingGrade {
                        appState.updateSportLeistungText(id: grade.id, title: draftTitle, note: draftNote)
                    }
                    renamingGrade = nil
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(16)
        .frame(width: 280)
        .background(AppTheme.cardBackground)
    }

    private func add(_ area: SportLeistungArea) {
        guard let created = appState.addSportLeistung(subjectId: subject.id, area: area, halbjahr: halbjahr) else { return }
        editingGrade = created
        showPoints = true
    }
}
