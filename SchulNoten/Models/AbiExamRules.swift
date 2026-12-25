import Foundation

/// Kategorie einer Abi-Prüfung – reguläre Prüfungen zählen getrennt von Zusatz-/Nachprüfungen.
enum AbiExamCategory: String, Codable, CaseIterable, Identifiable {
    case regularExam
    case additionalOralExam
    case makeupExam
    case specialLearningAchievement
    case presentationExam
    case replacementExam

    var id: String { rawValue }

    var isRegular: Bool { self == .regularExam }

    var displayName: String {
        switch self {
        case .regularExam: return "Reguläre Prüfung"
        case .additionalOralExam: return "Zusätzliche mündliche Prüfung"
        case .makeupExam: return "Nachprüfung"
        case .specialLearningAchievement: return "Besondere Lernleistung"
        case .presentationExam: return "Präsentationsprüfung"
        case .replacementExam: return "Ersatzprüfung"
        }
    }
}

/// Untertyp für Sonderkomponenten (Legacy-Daten).
enum AbiComponentSubtype: String, Codable, CaseIterable, Identifiable {
    case presentationExam = "Präsentation"
    case specialLearningAchievement = "BLL"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .presentationExam: return "P"
        case .specialLearningAchievement: return "BL"
        }
    }
}

struct AbiOptionalSlotDefinition: Equatable {
    let category: AbiExamCategory
    let maxCount: Int
    let label: String
    let usesWrittenOralFormat: Bool
    let allowedSubtypes: [AbiComponentSubtype]
}

struct AbiRulesConfiguration: Equatable {
    let bundesland: Bundesland
    let graduationYear: Int
    let regularExamCount: Int
    let writtenLimit: Int
    let oralLimit: Int
    let requiredEinbringungen: Int
    let summaryLocalizationKey: String
    let legalReference: String
    let optionalSlots: [AbiOptionalSlotDefinition]
    let mandatorySpecialComponents: [AbiOptionalSlotDefinition]

    func localizedSummary(language: AppLanguage) -> String {
        LocalizationCatalog.localized(summaryLocalizationKey, language: language)
    }

    func canAssign(
        _ format: AbiExamFormat,
        to slot: AbiExamSlot,
        in regularExams: [AbiExamSlot]
    ) -> Bool {
        guard slot.category == .regularExam else { return true }
        switch format {
        case .schriftlich:
            return writtenCount(in: regularExams, excluding: slot.id) < writtenLimit
        case .muendlich:
            return oralCount(in: regularExams, excluding: slot.id) < oralLimit
        }
    }

    private func writtenCount(in slots: [AbiExamSlot], excluding slotId: String) -> Int {
        slots.filter { $0.id != slotId && $0.category == .regularExam && $0.format == .schriftlich }.count
    }

    func combinedOverallPoints(blockI: Double, blockII: Double) -> Double {
        let totalWeight = blockIWeight + blockIIWeight
        guard totalWeight > 0 else { return blockI }
        return (blockI * blockIWeight + blockII * blockIIWeight) / totalWeight
    }

    private var blockIWeight: Double {
        switch bundesland {
        case .berlin, .nordrheinWestfalen:
            return 2
        default:
            return 2
        }
    }

    private var blockIIWeight: Double {
        switch bundesland {
        case .berlin, .nordrheinWestfalen:
            return 1
        default:
            return 1
        }
    }

    private func oralCount(in slots: [AbiExamSlot], excluding slotId: String) -> Int {
        slots.filter { $0.id != slotId && $0.category == .regularExam && $0.format == .muendlich }.count
    }
}

enum AbiRulesProvider {
    static func graduationYear(from profile: UserProfile, date: Date = Date()) -> Int {
        if let year = profile.abiturYear { return year }
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        switch profile.jahrgangsstufe {
        case "Q2", "12": return year
        case "Q1", "11": return year + 1
        case "EF", "10": return year + 2
        case "13": return year
        default: return year + 1
        }
    }

    static func rules(for profile: UserProfile, date: Date = Date()) -> AbiRulesConfiguration {
        rules(for: profile.bundesland, graduationYear: graduationYear(from: profile, date: date))
    }

    static func rules(for bundesland: Bundesland, graduationYear: Int) -> AbiRulesConfiguration {
        switch bundesland {
        case .bayern:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "BayMBl. 2024 Nr. 398 / GSO (G9-Abitur 2026)"
            )
        case .badenWuerttemberg:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "APO-GOSt BW (Abitur 2026)"
            )
        case .berlin:
            return AbiRulesConfiguration(
                bundesland: bundesland,
                graduationYear: graduationYear,
                regularExamCount: 4,
                writtenLimit: 3,
                oralLimit: 1,
                requiredEinbringungen: 38,
                summaryLocalizationKey: "abi.rules.summary.fourThreeOne",
                legalReference: "VO-GO Berlin §§ 23, 30, 44 (Stand 2026)",
                optionalSlots: [],
                mandatorySpecialComponents: []
            )
        case .brandenburg:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "APO-GOSt Brandenburg"
            )
        case .bremen:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "Oberstufenverordnung Bremen"
            )
        case .hamburg:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "APO-AH Hamburg"
            )
        case .hessen:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "APO-GOSt Hessen"
            )
        case .mecklenburgVorpommern:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "APO-GOSt Mecklenburg-Vorpommern"
            )
        case .niedersachsen:
            return niedersachsenRules(graduationYear: graduationYear)
        case .nordrheinWestfalen:
            return AbiRulesConfiguration(
                bundesland: bundesland,
                graduationYear: graduationYear,
                regularExamCount: 4,
                writtenLimit: 3,
                oralLimit: 1,
                requiredEinbringungen: 36,
                summaryLocalizationKey: "abi.rules.summary.fourThreeOne",
                legalReference: "Abiturverfügung NRW 2026 / Schulministerium NRW",
                optionalSlots: [],
                mandatorySpecialComponents: []
            )
        case .rheinlandPfalz:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "APO-GOSt/MSS Rheinland-Pfalz"
            )
        case .saarland:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "Oberstufenverordnung Saarland"
            )
        case .sachsen:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "Sächsische Abiturprüfungsordnung"
            )
        case .sachsenAnhalt:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "APO-GOSt Sachsen-Anhalt"
            )
        case .schleswigHolstein:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "OAPVO Schleswig-Holstein"
            )
        case .thueringen:
            return baseFiveThreeTwo(
                bundesland: bundesland,
                graduationYear: graduationYear,
                legal: "Thüringer Abiturprüfungsverordnung"
            )
        }
    }

    static func defaultFormat(forSlotIndex index: Int, rules: AbiRulesConfiguration) -> AbiExamFormat {
        index <= rules.writtenLimit ? .schriftlich : .muendlich
    }

    static func defaultRegularSlots(for rules: AbiRulesConfiguration) -> [AbiExamSlot] {
        (1...rules.regularExamCount).map { index in
            AbiExamSlot(
                id: "regular-\(index)",
                category: .regularExam,
                format: defaultFormat(forSlotIndex: index, rules: rules)
            )
        }
    }

    static func templateSlot(id: String, rules: AbiRulesConfiguration) -> AbiExamSlot? {
        if id.hasPrefix("regular-"),
           let index = Int(id.split(separator: "-").last ?? "") {
            return AbiExamSlot(
                id: id,
                category: .regularExam,
                format: defaultFormat(forSlotIndex: index, rules: rules)
            )
        }
        return nil
    }

    static func defaultMandatorySpecialSlots(for rules: AbiRulesConfiguration) -> [AbiExamSlot] {
        []
    }

    private static func baseFiveThreeTwo(
        bundesland: Bundesland,
        graduationYear: Int,
        summaryKey: String = "abi.rules.summary.fiveThreeTwo",
        legal: String
    ) -> AbiRulesConfiguration {
        AbiRulesConfiguration(
            bundesland: bundesland,
            graduationYear: graduationYear,
            regularExamCount: 5,
            writtenLimit: 3,
            oralLimit: 2,
            requiredEinbringungen: requiredEinbringungen(for: bundesland, graduationYear: graduationYear),
            summaryLocalizationKey: summaryKey,
            legalReference: legal,
            optionalSlots: [],
            mandatorySpecialComponents: []
        )
    }

    private static func requiredEinbringungen(for bundesland: Bundesland, graduationYear: Int) -> Int {
        switch bundesland {
        case .bayern, .badenWuerttemberg, .brandenburg, .hessen, .mecklenburgVorpommern,
             .rheinlandPfalz, .sachsen, .sachsenAnhalt, .thueringen:
            return 40
        case .berlin:
            return 38
        case .bremen, .hamburg, .saarland, .schleswigHolstein:
            return 38
        case .nordrheinWestfalen:
            return 36
        case .niedersachsen:
            return graduationYear >= 2030 ? 40 : 38
        }
    }

    private static func niedersachsenRules(graduationYear: Int) -> AbiRulesConfiguration {
        if graduationYear >= 2030 {
            return AbiRulesConfiguration(
                bundesland: .niedersachsen,
                graduationYear: graduationYear,
                regularExamCount: 5,
                writtenLimit: 3,
                oralLimit: 2,
                requiredEinbringungen: 40,
                summaryLocalizationKey: "abi.rules.summary.fiveThreeTwoReform2030",
                legalReference: "Geplante Oberstufenreform Niedersachsen (Ab 2030)",
                optionalSlots: [],
                mandatorySpecialComponents: []
            )
        }
        return AbiRulesConfiguration(
            bundesland: .niedersachsen,
            graduationYear: graduationYear,
            regularExamCount: 5,
            writtenLimit: 4,
            oralLimit: 1,
            requiredEinbringungen: 38,
            summaryLocalizationKey: "abi.rules.summary.fiveFourOne",
            legalReference: "AVO-GOBAK Niedersachsen (bis Abitur 2029)",
            optionalSlots: [],
            mandatorySpecialComponents: []
        )
    }
}
