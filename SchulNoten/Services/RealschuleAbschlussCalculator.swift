import Foundation

enum RealschuleEndnoteDecision: Equatable {
    case calculated
    case teacher
    case committee
    case separate
}

struct RealschuleEndnoteResult: Equatable {
    var value: Double?
    var alternateValue: Double?
    var decision: RealschuleEndnoteDecision
}

enum RealschuleAbschlussCalculator {

    static func bayernPruefungsnote(schriftlich: Double, muendlich: Double?) -> Double {
        guard let muendlich else { return schriftlich }
        return (2 * schriftlich + muendlich) / 3
    }

    static func roundedHalfFavoringStudent(_ value: Double) -> Double {
        let lower = floor(value)
        if abs(value - lower - 0.5) < 0.000_001 {
            return lower
        }
        return value.rounded()
    }

    static func endnote(
        bundesland: Bundesland,
        jahresnote: Double,
        pruefungsnote: Double,
        muendlich: Double? = nil
    ) -> RealschuleEndnoteResult {
        switch bundesland {
        case .bayern, .thueringen:
            return decisiveExamGrade(jahresnote: jahresnote, pruefungsnote: pruefungsnote)
        case .badenWuerttemberg:
            return calculated(oneDecimal((jahresnote + pruefungsnote) / 2))
        case .hessen, .niedersachsen, .schleswigHolstein:
            return calculated(((2 * jahresnote + pruefungsnote) / 3).rounded())
        case .bremen:
            return calculated(bremenDecimal((2 * jahresnote + pruefungsnote) / 3))
        case .brandenburg:
            return calculated(roundedHalfFavoringStudent((3 * jahresnote + 2 * pruefungsnote) / 5))
        case .mecklenburgVorpommern:
            return mecklenburgEndnote((3 * jahresnote + 2 * pruefungsnote) / 5)
        case .hamburg:
            return calculated((0.8 * jahresnote + 0.2 * pruefungsnote).rounded())
        case .nordrheinWestfalen:
            return nrwEndnote(jahresnote: jahresnote, pruefungsnote: pruefungsnote, muendlich: muendlich)
        case .sachsen:
            return committeeAverage(parts: sachsenParts(jahresnote: jahresnote, pruefungsnote: pruefungsnote, muendlich: muendlich))
        case .sachsenAnhalt:
            return committeeAverage(parts: sachsenAnhaltParts(jahresnote: jahresnote, pruefungsnote: pruefungsnote, muendlich: muendlich))
        case .berlin, .rheinlandPfalz, .saarland:
            return RealschuleEndnoteResult(value: nil, alternateValue: nil, decision: .separate)
        }
    }

    static func saarlandGesamtpruefungsleistung(
        deutsch: Double,
        mathematik: Double,
        fremdsprache: Double,
        praesentation: Double,
        projekt: Double,
        individuell: Double
    ) -> Double? {
        let raw = deutsch * 0.20
            + mathematik * 0.20
            + fremdsprache * 0.20
            + praesentation * 0.15
            + projekt * 0.15
            + individuell * 0.10
        return oneDecimal(raw)
    }

    static func pruefungsDurchschnitt(
        slots: [RealschuleFinalExamSlot],
        config: RealschuleGraduationExamConfiguration
    ) -> Double? {
        if config.bundesland == .saarland {
            return saarlandPruefung(slots: slots, config: config)
        }
        return RealschuleGraduationExamCalculator.examAverage(slots: slots, config: config)
    }

    static func yearGrade(subject: Subject, grades: [Grade]) -> Double? {
        let first = GradeCalculator.regularSubjectHalbjahrAverage(subject: subject, grades: grades, halbjahr: 1)
        let second = GradeCalculator.regularSubjectHalbjahrAverage(subject: subject, grades: grades, halbjahr: 2)
        switch (first, second) {
        case let (a?, b?): return (a + b) / 2
        case let (a?, nil): return a
        case let (nil, b?): return b
        case (nil, nil): return nil
        }
    }

    static func abschlussSchnitt(
        slots: [RealschuleFinalExamSlot],
        config: RealschuleGraduationExamConfiguration,
        subjects: [Subject],
        grades: [Grade]
    ) -> Double? {
        switch config.bundesland {
        case .rheinlandPfalz, .berlin:
            return yearAverage(subjects: subjects, grades: grades, wholeGrades: true)
        case .saarland:
            return saarlandSchnitt(slots: slots, config: config, subjects: subjects, grades: grades)
        default:
            return mixedSchnitt(slots: slots, config: config, subjects: subjects, grades: grades)
        }
    }

    private static func mixedSchnitt(
        slots: [RealschuleFinalExamSlot],
        config: RealschuleGraduationExamConfiguration,
        subjects: [Subject],
        grades: [Grade]
    ) -> Double? {
        var endnoten: [(value: Double, weight: Double)] = []
        var examinedSubjectIds = Set<UUID>()
        var groups: [UUID: [GraduationExamComponentTemplate]] = [:]

        for component in config.components {
            guard let slot = slots.first(where: { $0.id == component.id }) else {
                if component.required { return nil }
                continue
            }
            let scored = hasExamInput(slot: slot, component: component)
            if !component.required && !scored { continue }
            guard scored,
                  let subject = subject(for: slot, component: component, subjects: subjects) else {
                return nil
            }
            groups[subject.id, default: []].append(component)
        }

        for (subjectId, components) in groups {
            guard let subject = subjects.first(where: { $0.id == subjectId }),
                  let rawYear = yearGrade(subject: subject, grades: grades) else {
                return nil
            }
            let jahresnote = preparedYearGrade(rawYear, bundesland: config.bundesland)
            guard let result = subjectEndnote(
                bundesland: config.bundesland,
                subject: subject,
                components: components,
                slots: slots,
                jahresnote: jahresnote
            ) else {
                return nil
            }
            guard result.decision == .calculated, let value = result.value else { return nil }
            let weight = config.bundesland == .hessen ? 2.0 : 1.0
            endnoten.append((value, weight))
            examinedSubjectIds.insert(subjectId)
        }

        for subject in subjects where !examinedSubjectIds.contains(subject.id) {
            guard let rawYear = yearGrade(subject: subject, grades: grades) else { continue }
            endnoten.append((preparedYearGrade(rawYear, bundesland: config.bundesland), 1))
        }

        guard !endnoten.isEmpty else { return nil }
        let weightSum = endnoten.reduce(0) { $0 + $1.weight }
        let raw = endnoten.reduce(0) { $0 + $1.value * $1.weight } / weightSum
        if config.bundesland == .hessen {
            return floor(raw * 10) / 10
        }
        return raw
    }

    private static func subjectEndnote(
        bundesland: Bundesland,
        subject: Subject,
        components: [GraduationExamComponentTemplate],
        slots: [RealschuleFinalExamSlot],
        jahresnote: Double
    ) -> RealschuleEndnoteResult? {
        if bundesland == .brandenburg, subject.name.caseInsensitiveCompare("Englisch") == .orderedSame {
            guard let english = components.first(where: { $0.fixedSubjectName == "Englisch" }),
                  let slot = slots.first(where: { $0.id == english.id }),
                  let schriftlich = slot.partGrades["written"] ?? slot.grade,
                  let muendlich = slot.partGrades["oral"] else {
                return nil
            }
            let raw = (3 * jahresnote + schriftlich + muendlich) / 5
            return calculated(roundedHalfFavoringStudent(raw))
        }

        if bundesland == .brandenburg,
           let written = components.first(where: { $0.type == .written }),
           let writtenSlot = slots.first(where: { $0.id == written.id }),
           let schriftlich = writtenSlot.grade,
           let oral = components.first(where: { $0.type == .oral }),
           let oralSlot = slots.first(where: { $0.id == oral.id }),
           let zusatz = oralSlot.grade {
            let raw = (2 * jahresnote + schriftlich + zusatz) / 4
            return calculated(roundedHalfFavoringStudent(raw))
        }

        guard let pruefungsnote = combinedExamGrade(
            bundesland: bundesland,
            subject: subject,
            components: components,
            slots: slots
        ) else {
            return nil
        }
        let additionalOral = components.contains(where: { $0.type == .written || $0.usesMultiPartGrading })
            ? oralGrade(components: components, slots: slots)
            : nil
        return endnote(
            bundesland: bundesland,
            jahresnote: jahresnote,
            pruefungsnote: pruefungsnote,
            muendlich: additionalOral
        )
    }

    private static func combinedExamGrade(
        bundesland: Bundesland,
        subject: Subject,
        components: [GraduationExamComponentTemplate],
        slots: [RealschuleFinalExamSlot]
    ) -> Double? {
        func grade(for component: GraduationExamComponentTemplate) -> Double? {
            guard let slot = slots.first(where: { $0.id == component.id }) else { return nil }
            return RealschuleGraduationExamCalculator.resolvedGrade(for: slot, component: component)
        }

        if bundesland == .badenWuerttemberg {
            return badenWuerttembergExamGrade(subject: subject, components: components, slots: slots)
        }

        if bundesland == .bayern,
           let written = components.first(where: { $0.type == .written }),
           let schriftlich = grade(for: written) {
            let muendlich = components.first(where: { $0.type == .oral }).flatMap(grade(for:))
            return bayernPruefungsnote(schriftlich: schriftlich, muendlich: muendlich)
        }

        if bundesland == .thueringen,
           subject.name.caseInsensitiveCompare("Englisch") == .orderedSame,
           let english = components.first,
           let slot = slots.first(where: { $0.id == english.id }),
           let schriftlich = slot.partGrades["written"] ?? slot.grade,
           let kommunikation = slot.partGrades["oral"] {
            return (0.75 * schriftlich + 0.25 * kommunikation).rounded()
        }

        if bundesland == .niedersachsen,
           let written = components.first(where: { $0.parts.contains(where: { $0.id == "written" }) }),
           let slot = slots.first(where: { $0.id == written.id }),
           let schriftlich = slot.partGrades["written"] ?? slot.grade,
           let muendlich = slot.partGrades["oral"] {
            return (2 * schriftlich + muendlich) / 3
        }

        if bundesland == .schleswigHolstein,
           ["Deutsch", "Mathematik"].contains(where: { $0.caseInsensitiveCompare(subject.name) == .orderedSame }),
           let written = components.first(where: { $0.type == .written }),
           let schriftlich = grade(for: written) {
            if let oral = components.first(where: { $0.type == .oral }).flatMap(grade(for:)) {
                return roundedHalfFavoringStudent((schriftlich + oral) / 2)
            }
            return schriftlich
        }

        if bundesland == .schleswigHolstein,
           subject.name.caseInsensitiveCompare("Englisch") == .orderedSame,
           let english = components.first,
           let slot = slots.first(where: { $0.id == english.id }),
           let schriftlich = slot.partGrades["written"],
           let praktisch = slot.partGrades["oral"] {
            return (schriftlich + praktisch) / 2
        }

        if let written = components.first(where: { $0.type == .written || $0.usesMultiPartGrading }),
           let value = grade(for: written) {
            return value
        }
        return components.compactMap(grade(for:)).first
    }

    private static func badenWuerttembergExamGrade(
        subject: Subject,
        components: [GraduationExamComponentTemplate],
        slots: [RealschuleFinalExamSlot]
    ) -> Double? {
        func grade(_ type: GraduationExamComponentType) -> Double? {
            guard let component = components.first(where: { $0.type == type }),
                  let slot = slots.first(where: { $0.id == component.id }) else { return nil }
            return RealschuleGraduationExamCalculator.resolvedGrade(for: slot, component: component)
        }
        let schriftlich = grade(.written)
        let kommunikation = grade(.communication)
        let praktisch = grade(.practical)
        let muendlich = grade(.oral)

        if subject.name.caseInsensitiveCompare("Englisch") == .orderedSame {
            guard let schriftlich, let kommunikation else { return nil }
            return (3 * schriftlich + 2 * kommunikation) / 5
        }
        if let schriftlich, let praktisch {
            return (schriftlich + praktisch) / 2
        }
        if let schriftlich, let kommunikation {
            return (schriftlich + kommunikation) / 2
        }
        if let schriftlich, let muendlich {
            return (3 * schriftlich + muendlich) / 4
        }
        return schriftlich ?? kommunikation ?? praktisch ?? muendlich
    }

    private static func oralGrade(
        components: [GraduationExamComponentTemplate],
        slots: [RealschuleFinalExamSlot]
    ) -> Double? {
        guard let oral = components.first(where: { $0.type == .oral }),
              let slot = slots.first(where: { $0.id == oral.id }) else {
            return slots.first(where: { components.map(\.id).contains($0.id) })?.partGrades["oral"]
        }
        return RealschuleGraduationExamCalculator.resolvedGrade(for: slot, component: oral)
    }

    private static func hasExamInput(slot: RealschuleFinalExamSlot, component: GraduationExamComponentTemplate) -> Bool {
        RealschuleGraduationExamCalculator.resolvedGrade(for: slot, component: component) != nil
    }

    private static func saarlandSchnitt(
        slots: [RealschuleFinalExamSlot],
        config: RealschuleGraduationExamConfiguration,
        subjects: [Subject],
        grades: [Grade]
    ) -> Double? {
        guard let pruefung = saarlandPruefung(slots: slots, config: config),
              let years = yearAverage(subjects: subjects, grades: grades, wholeGrades: false) else {
            return nil
        }
        let subjectCount = subjects.filter { yearGrade(subject: $0, grades: grades) != nil }.count
        guard subjectCount > 0 else { return pruefung }
        return (years * Double(subjectCount) + pruefung) / Double(subjectCount + 1)
    }

    private static func saarlandPruefung(
        slots: [RealschuleFinalExamSlot],
        config: RealschuleGraduationExamConfiguration
    ) -> Double? {
        func grade(_ id: String) -> Double? {
            guard let component = config.components.first(where: { $0.id == id }),
                  let slot = slots.first(where: { $0.id == id }) else { return nil }
            return RealschuleGraduationExamCalculator.resolvedGrade(for: slot, component: component)
        }
        guard let deutsch = grade("sl-de"),
              let mathematik = grade("sl-ma"),
              let fremdsprache = grade("sl-fs"),
              let praesentation = grade("sl-praesentation"),
              let projekt = grade("sl-projekt"),
              let individuell = grade("sl-individuell") else {
            return nil
        }
        return saarlandGesamtpruefungsleistung(
            deutsch: deutsch,
            mathematik: mathematik,
            fremdsprache: fremdsprache,
            praesentation: praesentation,
            projekt: projekt,
            individuell: individuell
        )
    }

    private static func yearAverage(subjects: [Subject], grades: [Grade], wholeGrades: Bool) -> Double? {
        let values = subjects.compactMap { subject -> Double? in
            guard let raw = yearGrade(subject: subject, grades: grades) else { return nil }
            return wholeGrades ? GradingScale.regular.displayGradeForHome(raw) : raw
        }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    private static func preparedYearGrade(_ raw: Double, bundesland: Bundesland) -> Double {
        switch bundesland {
        case .badenWuerttemberg, .bremen, .mecklenburgVorpommern:
            return raw
        default:
            return GradingScale.regular.displayGradeForHome(raw)
        }
    }

    private static func subject(
        for slot: RealschuleFinalExamSlot,
        component: GraduationExamComponentTemplate,
        subjects: [Subject]
    ) -> Subject? {
        if let subjectId = slot.subjectId {
            return subjects.first { $0.id == subjectId }
        }
        guard let name = component.fixedSubjectName else { return nil }
        return subjects.first { $0.name.caseInsensitiveCompare(name) == .orderedSame }
    }

    private static func decisiveExamGrade(jahresnote: Double, pruefungsnote: Double) -> RealschuleEndnoteResult {
        let raw = (jahresnote + pruefungsnote) / 2
        if abs(raw - raw.rounded()) < 0.000_001 {
            return calculated(raw.rounded())
        }
        let lower = floor(raw)
        if abs(raw - lower - 0.5) < 0.000_001 {
            return calculated(pruefungsnote >= raw ? lower + 1 : lower)
        }
        return calculated(raw.rounded())
    }

    private static func nrwEndnote(jahresnote: Double, pruefungsnote: Double, muendlich: Double?) -> RealschuleEndnoteResult {
        if let muendlich, abs(jahresnote - pruefungsnote) > 1 {
            let raw = (5 * jahresnote + 3 * pruefungsnote + 2 * muendlich) / 10
            let whole = floor(raw)
            let decimal = raw - whole
            let value = decimal <= 0.5 + 0.000_001 ? whole : whole + 1
            return calculated(value)
        }
        if abs(jahresnote - pruefungsnote) < 0.000_001 {
            return calculated(jahresnote)
        }
        return RealschuleEndnoteResult(value: nil, alternateValue: nil, decision: .teacher)
    }

    private static func mecklenburgEndnote(_ raw: Double) -> RealschuleEndnoteResult {
        let truncated = floor(raw * 10 + 0.000_001) / 10
        let decimal = Int((truncated * 10).rounded()) % 10
        if decimal == 5 {
            return RealschuleEndnoteResult(value: nil, alternateValue: truncated.rounded(.up), decision: .committee)
        }
        if decimal <= 4 {
            return calculated(floor(truncated))
        }
        return calculated(ceil(truncated))
    }

    private static func committeeAverage(parts: [Double]) -> RealschuleEndnoteResult {
        let raw = parts.reduce(0, +) / Double(parts.count)
        if abs(raw - raw.rounded()) < 0.000_001 {
            return calculated(raw.rounded())
        }
        return RealschuleEndnoteResult(
            value: nil,
            alternateValue: raw.rounded(.up),
            decision: .committee
        )
    }

    private static func sachsenParts(jahresnote: Double, pruefungsnote: Double, muendlich: Double?) -> [Double] {
        if let muendlich { return [jahresnote, pruefungsnote, muendlich] }
        return [jahresnote, pruefungsnote]
    }

    private static func sachsenAnhaltParts(jahresnote: Double, pruefungsnote: Double, muendlich: Double?) -> [Double] {
        if let muendlich { return [jahresnote, jahresnote, pruefungsnote, muendlich] }
        return [jahresnote, pruefungsnote]
    }

    private static func calculated(_ value: Double) -> RealschuleEndnoteResult {
        RealschuleEndnoteResult(value: value, alternateValue: nil, decision: .calculated)
    }

    private static func oneDecimal(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }

    private static func bremenDecimal(_ value: Double) -> Double {
        let scaled = value * 10
        let first = floor(scaled)
        let secondDigit = Int(((scaled - first) * 10).rounded(.down))
        let rounded = secondDigit >= 5 ? first + 1 : first
        return rounded / 10
    }
}
