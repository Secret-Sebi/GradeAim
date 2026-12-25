import Foundation

/// Where a grade sits inside Bavarian G9 Leistungsfach Sport.
/// GSO § 29 Abs. 5. Ordinary Sport courses do not set this.
enum SportLeistungArea: String, Codable, Equatable {
    /// Practical mark in the chosen sport (Handlungsfeld).
    case practical
    /// Small assessment inside Fach Sport.
    case sportSmall
    /// The one Sporttheorie Schulaufgabe.
    case theoryExam
    /// Small assessment inside Sporttheorie.
    case theorySmall
    /// Klausur. Not the same as a Bavarian Schulaufgabe or an Abitur exam.
    case klausur
    /// Sonstige Mitarbeit, including practical work where the state puts practice in that bucket.
    case sonstigeMitarbeit
    case muendlich
    case referat
    /// Abitur exam. Never included in the half-year grade.
    case abiturExam
}

/// GSO § 29 Abs. 2 Satz 5: the result is rounded to a whole Endpunktzahl.
/// Rounding up to 1 is not allowed, so every value below 1 becomes 0.
enum BavarianPointRounding {
    static func roundEndpunktzahl(_ value: Double) -> Int {
        guard value.isFinite else { return 0 }
        if value < 1 { return 0 }
        if value >= 15 { return 15 }
        let thousandths = (value * 1000).rounded()
        let whole = Int(thousandths / 1000)
        let fraction = thousandths - Double(whole) * 1000
        if fraction >= 500 {
            return min(15, whole + 1)
        }
        return max(0, whole)
    }

    /// GSO § 29 Abs. 1 point table.
    static func tendencyLabel(for points: Int) -> String {
        switch min(15, max(0, points)) {
        case 15: return "1+"
        case 14: return "1"
        case 13: return "1−"
        case 12: return "2+"
        case 11: return "2"
        case 10: return "2−"
        case 9: return "3+"
        case 8: return "3"
        case 7: return "3−"
        case 6: return "4+"
        case 5: return "4"
        case 4: return "4−"
        case 3: return "5+"
        case 2: return "5"
        case 1: return "5−"
        default: return "6"
        }
    }

    static func formatDecimal(_ value: Double) -> String {
        let hundredths = (value * 100).rounded() / 100
        if abs(hundredths - hundredths.rounded()) < 0.001 {
            return String(format: "%.0f", hundredths.rounded())
        }
        if abs(hundredths * 10 - (hundredths * 10).rounded()) < 0.001 {
            return String(format: "%.1f", hundredths).replacingOccurrences(of: ".", with: ",")
        }
        return String(format: "%.2f", hundredths).replacingOccurrences(of: ".", with: ",")
    }
}

enum SportRuleKind: Equatable {
    /// A statewide formula may produce the official half-year points.
    case statutoryFormula
    /// The state defines the areas, but forbids treating their average as the official grade.
    case areasWithoutArithmeticFinal
    /// No confirmed statewide formula. No grade is calculated.
    case notConfirmed
}

struct SportRuleSource: Equatable {
    let document: String
    let section: String
    let url: String
    let asOf: String
}

struct SportComponentGroup: Equatable {
    let titleKey: String
    let areas: [SportLeistungArea]
    let addArea: SportLeistungArea
}

struct SportStateRule: Equatable {
    let id: String
    let bundesland: Bundesland
    let kind: SportRuleKind
    let groups: [SportComponentGroup]
    let source: SportRuleSource
    let noteKey: String

    var emitsOfficialHalfYearGrade: Bool { kind == .statutoryFormula }
}

enum SportRuleCatalog {
    static func rule(id: String) -> SportStateRule? {
        if id == bayern.id { return bayern }
        if id == nordrheinWestfalen.id { return nordrheinWestfalen }
        if id == badenWuerttemberg.id { return badenWuerttemberg }
        return Bundesland.allCases
            .map { notConfirmed($0) }
            .first { $0.id == id }
    }

    /// A semester that was saved under one rule stays on that rule.
    static func rule(for grades: [Grade], subjectId: UUID, halbjahr: Int, profile: UserProfile) -> SportStateRule {
        let ids = Set(
            grades
                .filter { $0.subjectId == subjectId && ($0.halbjahr ?? halbjahr) == halbjahr && $0.sportArea != nil }
                .compactMap(\.sportRuleId)
        )
        if ids.count == 1, let stored = ids.first.flatMap(rule(id:)) {
            return stored
        }
        if ids.count > 1 {
            return notConfirmed(profile.bundesland)
        }
        return rule(for: profile)
    }

    static func rule(for profile: UserProfile) -> SportStateRule {
        switch profile.bundesland {
        case .bayern:
            return profile.schoolModel == .g9 ? bayern : notConfirmed(.bayern)
        case .nordrheinWestfalen:
            return nordrheinWestfalen
        case .badenWuerttemberg:
            return badenWuerttemberg
        default:
            return notConfirmed(profile.bundesland)
        }
    }

    static func confirmedStates() -> [Bundesland] {
        Bundesland.allCases.filter { rule(for: profile($0)).kind != .notConfirmed }
    }

    private static func profile(_ state: Bundesland) -> UserProfile {
        var profile = UserProfile.default
        profile.bundesland = state
        return profile
    }

    /// GSO § 29 Abs. 5, read on 5 December 2026.
    static let bayern = SportStateRule(
        id: "BY-GSO-29-5-G9-LK-2026",
        bundesland: .bayern,
        kind: .statutoryFormula,
        groups: [],
        source: SportRuleSource(
            document: "Schulordnung für die Gymnasien in Bayern (GSO)",
            section: "§ 29 Abs. 5 und Abs. 2 Satz 2 und Satz 5",
            url: "https://www.gesetze-bayern.de/Content/Document/BayGSO-29",
            asOf: "Fassung 23.01.2007, Text ab 01.08.2026"
        ),
        noteKey: "sport.note.bayern"
    )

    /// APO-GOSt § 13: equal weight, but a purely arithmetic course grade is not allowed.
    static let nordrheinWestfalen = SportStateRule(
        id: "NW-APO-GOSt-13-LK-2026",
        bundesland: .nordrheinWestfalen,
        kind: .areasWithoutArithmeticFinal,
        groups: [
            SportComponentGroup(titleKey: "sport.klausuren", areas: [.klausur], addArea: .klausur),
            SportComponentGroup(
                titleKey: "sport.sonstige",
                areas: [.sonstigeMitarbeit, .practical, .muendlich, .referat],
                addArea: .sonstigeMitarbeit
            )
        ],
        source: SportRuleSource(
            document: "APO-GOSt Nordrhein-Westfalen",
            section: "§ 13 Abs. 1, § 15 Abs. 1",
            url: "https://bass.schule.nrw/Inhalt/9607.htm",
            asOf: "BASS, abgerufen Dezember 2026"
        ),
        noteKey: "sport.note.nrw"
    )

    /// Facherlass says practice to theory "sollte" be 2:1. NVO § 7 makes the report grade a pedagogical judgment.
    static let badenWuerttemberg = SportStateRule(
        id: "BW-Facherlass-Sport-LF-2025",
        bundesland: .badenWuerttemberg,
        kind: .areasWithoutArithmeticFinal,
        groups: [
            SportComponentGroup(titleKey: "sport.practical", areas: [.practical], addArea: .practical),
            SportComponentGroup(titleKey: "sport.theoryWritten", areas: [.klausur, .theoryExam], addArea: .klausur)
        ],
        source: SportRuleSource(
            document: "Facherlass für die Abiturprüfung, Fach Sport, Leistungsfach",
            section: "31.1.2 Leistungsmessung; Notenbildungsverordnung § 7",
            url: "https://km.baden-wuerttemberg.de/fileadmin/redaktion/m-km/intern/PDF/Dateien/Gymnasium/Dokumente_Abitur/Abitur_2025/Facherlass_2025_Stand_11.07.2024.pdf",
            asOf: "Facherlass Stand 11.07.2024"
        ),
        noteKey: "sport.note.bw"
    )

    static func notConfirmed(_ state: Bundesland) -> SportStateRule {
        SportStateRule(
            id: "\(state.shortName)-SPORT-LK-NOT-CONFIRMED",
            bundesland: state,
            kind: .notConfirmed,
            groups: [],
            source: SportRuleSource(
                document: "Keine eindeutig belegte landesweite Rechenformel übernommen",
                section: "—",
                url: "",
                asOf: "Dezember 2026"
            ),
            noteKey: "sport.notConfirmed"
        )
    }
}

enum SportLeistungsfachPolicy {
    /// Gymnasium, Qualifikationsphase (12/1–13/2), Sport as Leistungsfach.
    /// The formula itself depends on the state profile and may refuse a numeric grade.
    static func applies(subject: Subject, profile: UserProfile, halbjahr: Int) -> Bool {
        guard profile.schoolType == .gymnasium else { return false }
        guard profile.isAbiturMode else { return false }
        guard SubjectGradingRule.isSport(subject.name) else { return false }
        guard subject.courseType == .lk else { return false }
        return (1...4).contains(halbjahr)
    }
}

struct SportLeistungsfachResult: Equatable {
    var practicalAverage: Double?
    var sportSmallAverage: Double?
    var fachSportRaw: Double?
    var fachSportPoints: Int?
    var theoryExamPoints: Int?
    var theorySmallAverage: Double?
    var theoryRaw: Double?
    var theoryPoints: Int?
    var semesterRaw: Double?
    var semesterPoints: Int?
    var rule: SportStateRule?
    var componentAverages: [String: Double] = [:]

    var isFachSportComplete: Bool { fachSportPoints != nil }
    var isTheoryComplete: Bool { theoryPoints != nil }
    var isComplete: Bool { semesterPoints != nil }
}

enum SportLeistungsfachCalculator {
    static func evaluate(subjectId: UUID, grades: [Grade], halbjahr: Int) -> SportLeistungsfachResult {
        let termGrades = grades.filter {
            $0.subjectId == subjectId && ($0.halbjahr ?? halbjahr) == halbjahr && $0.sportArea != nil
        }
        let practical = points(in: termGrades, area: .practical)
        let sportSmall = points(in: termGrades, area: .sportSmall)
        let theoryExam = points(in: termGrades, area: .theoryExam)
        let theorySmall = points(in: termGrades, area: .theorySmall)

        let practicalAverage = mean(practical)
        let sportSmallAverage = mean(sportSmall)
        let theorySmallAverage = mean(theorySmall)
        let exam = theoryExam.count == 1 ? theoryExam[0] : nil

        var result = SportLeistungsfachResult(
            practicalAverage: practicalAverage,
            sportSmallAverage: sportSmallAverage,
            fachSportRaw: nil,
            fachSportPoints: nil,
            theoryExamPoints: exam,
            theorySmallAverage: theorySmallAverage,
            theoryRaw: nil,
            theoryPoints: nil,
            semesterRaw: nil,
            semesterPoints: nil
        )

        if let practicalAverage, let sportSmallAverage {
            let raw = (practicalAverage * 2 + sportSmallAverage) / 3
            result.fachSportRaw = raw
            result.fachSportPoints = BavarianPointRounding.roundEndpunktzahl(raw)
        }
        if let exam, let theorySmallAverage {
            let raw = (Double(exam) + theorySmallAverage) / 2
            result.theoryRaw = raw
            result.theoryPoints = BavarianPointRounding.roundEndpunktzahl(raw)
        }
        if let fach = result.fachSportPoints, let theory = result.theoryPoints {
            let raw = (Double(fach) + Double(theory)) / 2
            result.semesterRaw = raw
            result.semesterPoints = BavarianPointRounding.roundEndpunktzahl(raw)
        }
        return result
    }

    static func semesterPoints(subjectId: UUID, grades: [Grade], halbjahr: Int) -> Int? {
        evaluate(subjectId: subjectId, grades: grades, halbjahr: halbjahr).semesterPoints
    }

    /// Official half-year points only when the loaded state profile says the formula is statutory.
    static func evaluate(subjectId: UUID, grades: [Grade], halbjahr: Int, profile: UserProfile) -> SportLeistungsfachResult {
        let stateRule = SportRuleCatalog.rule(
            for: grades,
            subjectId: subjectId,
            halbjahr: halbjahr,
            profile: profile
        )
        switch stateRule.kind {
        case .statutoryFormula:
            var result = evaluate(subjectId: subjectId, grades: grades, halbjahr: halbjahr)
            result.rule = stateRule
            return result
        case .areasWithoutArithmeticFinal:
            var result = SportLeistungsfachResult(
                practicalAverage: nil,
                sportSmallAverage: nil,
                fachSportRaw: nil,
                fachSportPoints: nil,
                theoryExamPoints: nil,
                theorySmallAverage: nil,
                theoryRaw: nil,
                theoryPoints: nil,
                semesterRaw: nil,
                semesterPoints: nil,
                rule: stateRule,
                componentAverages: [:]
            )
            let term = grades.filter {
                $0.subjectId == subjectId
                    && ($0.halbjahr ?? halbjahr) == halbjahr
                    && $0.sportArea != .abiturExam
            }
            for group in stateRule.groups {
                let values = term.compactMap { grade -> Int? in
                    guard let area = grade.sportArea, group.areas.contains(area), let points = grade.points else { return nil }
                    return points
                }
                if let average = mean(values) {
                    result.componentAverages[group.titleKey] = average
                }
            }
            return result
        case .notConfirmed:
            return SportLeistungsfachResult(
                practicalAverage: nil,
                sportSmallAverage: nil,
                fachSportRaw: nil,
                fachSportPoints: nil,
                theoryExamPoints: nil,
                theorySmallAverage: nil,
                theoryRaw: nil,
                theoryPoints: nil,
                semesterRaw: nil,
                semesterPoints: nil,
                rule: stateRule,
                componentAverages: [:]
            )
        }
    }

    static func semesterPoints(subjectId: UUID, grades: [Grade], halbjahr: Int, profile: UserProfile) -> Int? {
        let result = evaluate(subjectId: subjectId, grades: grades, halbjahr: halbjahr, profile: profile)
        guard result.rule?.emitsOfficialHalfYearGrade == true else { return nil }
        return result.semesterPoints
    }

    private static func points(in grades: [Grade], area: SportLeistungArea) -> [Int] {
        grades.compactMap { grade in
            guard grade.sportArea == area, let points = grade.points else { return nil }
            return points
        }
    }

    private static func mean(_ values: [Int]) -> Double? {
        guard !values.isEmpty else { return nil }
        return Double(values.reduce(0, +)) / Double(values.count)
    }
}
