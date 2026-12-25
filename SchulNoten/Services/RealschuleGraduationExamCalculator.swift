import Foundation

enum RealschuleGraduationExamCalculator {

    static func examAverage(
        slots: [RealschuleFinalExamSlot],
        config: RealschuleGraduationExamConfiguration
    ) -> Double? {
        let contributing = config.components.filter(\.contributesToExamAverage)
        guard !contributing.isEmpty else { return nil }

        var grades: [Double] = []
        for component in contributing {
            guard let slot = slots.first(where: { $0.id == component.id }) else { return nil }
            guard let grade = resolvedGrade(for: slot, component: component) else { return nil }
            grades.append(grade)
        }
        guard grades.count == contributing.count else { return nil }
        return grades.reduce(0, +) / Double(grades.count)
    }

    static func prognosticAverage(
        slots: [RealschuleFinalExamSlot],
        config: RealschuleGraduationExamConfiguration
    ) -> Double? {
        let contributing = config.components.filter(\.contributesToExamAverage)
        guard !contributing.isEmpty else { return nil }
        var collected: [Double] = []
        for component in contributing {
            guard let slot = slots.first(where: { $0.id == component.id }) else { continue }
            if let grade = resolvedGrade(for: slot, component: component) {
                collected.append(grade)
            }
        }
        guard !collected.isEmpty else { return nil }
        return collected.reduce(0, +) / Double(collected.count)
    }

    static func overallDisplayScore(
        slots: [RealschuleFinalExamSlot],
        config: RealschuleGraduationExamConfiguration,
        annualAverage: Double?
    ) -> Double? {
        switch config.calculationType {
        case .examAverageOnly, .stateSpecific, .examPlusAnnualGrades:
            return examAverage(slots: slots, config: config) ?? prognosticAverage(slots: slots, config: config)
        }
    }

    static func boardMarks(
        slots: [RealschuleFinalExamSlot],
        subjects: [Subject],
        config: RealschuleGraduationExamConfiguration
    ) -> [AbiBoardMark] {
        let subjectNames = subjects.map(\.name)
        var marks: [AbiBoardMark] = []
        for component in config.components where component.contributesToExamAverage {
            guard let slot = slots.first(where: { $0.id == component.id }),
                  let grade = resolvedGrade(for: slot, component: component) else { continue }
            let name = subjectName(for: slot, component: component, subjects: subjects)
            let abbreviation = SubjectAbbreviation.label(for: name, among: subjectNames)
            let boardValue = boardPoints(for: grade)
            marks.append(
                AbiBoardMark(
                    id: "realschule.\(slot.id)",
                    points: boardValue,
                    abbreviation: abbreviation,
                    isGolden: false
                )
            )
        }
        if allRequiredScored(slots: slots, config: config),
           let average = RealschuleAbschlussCalculator.pruefungsDurchschnitt(slots: slots, config: config) {
            marks.append(
                AbiBoardMark(
                    id: "realschule.golden",
                    points: boardPoints(for: average),
                    abbreviation: nil,
                    isGolden: true
                )
            )
        }
        return marks
    }

    static func subjectCandidates(
        for component: GraduationExamComponentTemplate,
        subjects: [Subject],
        bundesland: Bundesland
    ) -> [Subject] {
        switch component.subjectSelection {
        case .fixed:
            guard let name = component.fixedSubjectName else { return [] }
            return subjects.filter { $0.name.caseInsensitiveCompare(name) == .orderedSame }
        case .profileElective:
            return RealschuleSubjectCatalog.profileExamCandidateSubjects(from: subjects, bundesland: bundesland)
        case .presentationSubject:
            let excluded = Set(["Deutsch", "Mathematik", "Englisch"].map { $0.lowercased() })
            return subjects.filter { !excluded.contains($0.name.lowercased()) }
        case .selectableFromUserSubjects:
            if let name = component.fixedSubjectName {
                return subjects.filter { $0.name.caseInsensitiveCompare(name) == .orderedSame }
            }
            if bundesland == .hamburg {
                let excluded = Set(["deutsch", "mathematik", "sport"])
                return subjects.filter { !excluded.contains($0.name.lowercased()) }
            }
            return subjects
        }
    }

    static func resolvedGrade(for slot: RealschuleFinalExamSlot, component: GraduationExamComponentTemplate) -> Double? {
        if slot.isUngraded { return nil }
        if component.usesMultiPartGrading {
            let weights = component.parts
            var sum = 0.0
            var weightTotal = 0.0
            for part in weights {
                guard let value = slot.partGrades[part.id] else { return nil }
                sum += value * part.weightInComponent
                weightTotal += part.weightInComponent
            }
            guard weightTotal > 0 else { return slot.effectiveGrade }
            return sum / weightTotal
        }
        return slot.grade
    }

    private static func subjectName(
        for slot: RealschuleFinalExamSlot,
        component: GraduationExamComponentTemplate,
        subjects: [Subject]
    ) -> String {
        if let subjectId = slot.subjectId,
           let subject = subjects.first(where: { $0.id == subjectId }) {
            return subject.name
        }
        return component.fixedSubjectName ?? ""
    }

    /// Maps 1–6 grade to board radial position (same raw scale as TargetBoardStyle for `.regular`).
    private static func boardPoints(for grade: Double) -> Double {
        grade
    }

    static func allRequiredScored(
        slots: [RealschuleFinalExamSlot],
        config: RealschuleGraduationExamConfiguration
    ) -> Bool {
        for component in config.components where component.required && component.contributesToExamAverage {
            guard let slot = slots.first(where: { $0.id == component.id }) else { return false }
            if component.subjectSelection != .fixed, slot.subjectId == nil { return false }
            guard resolvedGrade(for: slot, component: component) != nil else { return false }
        }
        return true
    }
}
