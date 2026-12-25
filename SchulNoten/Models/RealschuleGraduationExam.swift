import Foundation
import SwiftUI

// MARK: - Rule sources

struct ExamRuleSource: Equatable, Codable {
    var title: String
    var url: String
    var validFrom: String?
    var lastVerified: String
}

enum GraduationExamComponentType: String, Codable, Equatable {
    case written
    case oral
    case presentation
    case communication
    case practical
    case project
}

enum GraduationExamSubjectSelectionMode: String, Codable, Equatable {
    case fixed
    case selectableFromUserSubjects
    case profileElective
    case presentationSubject
}

enum GraduationExamCalculationType: String, Codable, Equatable {
    case examAverageOnly
    case examPlusAnnualGrades
    case stateSpecific
}

struct GraduationExamPartTemplate: Equatable, Codable {
    var id: String
    var type: GraduationExamComponentType
    var weightInComponent: Double
    var localizationTitleKey: String
}

struct GraduationExamComponentTemplate: Equatable, Codable, Identifiable {
    var id: String
    var localizationTitleKey: String
    var type: GraduationExamComponentType
    var subjectSelection: GraduationExamSubjectSelectionMode
    var fixedSubjectName: String?
    var required: Bool
    var contributesToExamAverage: Bool
    var defaultFormat: AbiExamFormat?
    var parts: [GraduationExamPartTemplate]
    var weight: Double?

    var usesMultiPartGrading: Bool { parts.count > 1 }

    /// Pflichtfächer mit festem Fach (z. B. Deutsch) sind nicht per Wischgeste entfernbar.
    var isDeletable: Bool {
        subjectSelection != .fixed
    }
}

struct RealschuleGraduationExamConfiguration: Equatable {
    var configVersion: String
    var bundesland: Bundesland
    var schoolYearKey: String
    var displayNameKey: String
    var shortNameKey: String
    var gradeLevel: Int
    var showsExamsNavigation: Bool
    var calculationType: GraduationExamCalculationType
    var includeAnnualGradesInDisplay: Bool
    var showEinbringungenUI: Bool
    var components: [GraduationExamComponentTemplate]
    var sources: [ExamRuleSource]
    /// Wenn true: Regeln noch nicht vollständig gegen Primärquelle geprüft – UI zeigt Hinweis.
    var requiresOfficialVerification: Bool

    var requiredComponents: [GraduationExamComponentTemplate] {
        components.filter(\.required)
    }
}

struct RealschuleFinalExamSlot: Identifiable, Codable, Equatable {
    var id: String
    var subjectId: UUID?
    var format: AbiExamFormat?
    var grade: Double?
    var partGrades: [String: Double]
    var isUngraded: Bool
    var syncUpdatedAt: Date?

    init(
        id: String,
        subjectId: UUID? = nil,
        format: AbiExamFormat? = nil,
        grade: Double? = nil,
        partGrades: [String: Double] = [:],
        isUngraded: Bool = false
    ) {
        self.id = id
        self.subjectId = subjectId
        self.format = format
        self.grade = grade
        self.partGrades = partGrades
        self.isUngraded = isUngraded
    }

    enum CodingKeys: String, CodingKey {
        case id, subjectId, format, grade, partGrades, isUngraded, syncUpdatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        subjectId = try c.decodeIfPresent(UUID.self, forKey: .subjectId)
        format = try c.decodeIfPresent(AbiExamFormat.self, forKey: .format)
        grade = try c.decodeIfPresent(Double.self, forKey: .grade)
        partGrades = try c.decodeIfPresent([String: Double].self, forKey: .partGrades) ?? [:]
        isUngraded = try c.decodeIfPresent(Bool.self, forKey: .isUngraded) ?? false
        syncUpdatedAt = try c.decodeIfPresent(Date.self, forKey: .syncUpdatedAt)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encodeIfPresent(subjectId, forKey: .subjectId)
        try c.encodeIfPresent(format, forKey: .format)
        try c.encodeIfPresent(grade, forKey: .grade)
        try c.encode(partGrades, forKey: .partGrades)
        if isUngraded {
            try c.encode(isUngraded, forKey: .isUngraded)
        }
    }

    var hasSubject: Bool { subjectId != nil }

    var effectiveGrade: Double? {
        if !partGrades.isEmpty {
            let values = partGrades.values
            guard !values.isEmpty else { return grade }
            return values.reduce(0, +) / Double(values.count)
        }
        return grade
    }

    var hasScoredGrade: Bool {
        if isUngraded { return false }
        return effectiveGrade != nil
    }

    func displayColor(subjects: [Subject]) -> Color {
        guard let subjectId,
              let subject = subjects.first(where: { $0.id == subjectId }) else {
            return AppTheme.secondaryText.opacity(0.35)
        }
        return subject.color
    }
}

enum RealschuleGraduationExamProvider {
    static func resolve(profile: UserProfile) -> RealschuleGraduationExamConfiguration {
        resolve(
            bundesland: profile.bundesland,
            schoolYearLabel: profile.schoolYearLabel,
            gradeLevel: profile.gradeLevel
        )
    }

    static func resolve(
        bundesland: Bundesland,
        schoolYearLabel: String,
        gradeLevel: GradeLevelSelection
    ) -> RealschuleGraduationExamConfiguration {
        guard case .regular(let grade) = gradeLevel else {
            return emptyConfig(bundesland: bundesland, schoolYearLabel: schoolYearLabel)
        }
        let yearKey = schoolYearKey(from: schoolYearLabel)
        let registry = configurations(for: bundesland, schoolYearKey: yearKey, grade: grade)
        return registry
    }

    static func showsExamsNavigation(profile: UserProfile) -> Bool {
        guard profile.schoolType == .realschule else { return false }
        return resolve(profile: profile).showsExamsNavigation
    }

    static func defaultSlots(for profile: UserProfile) -> [RealschuleFinalExamSlot] {
        defaultSlots(for: resolve(profile: profile))
    }

    static func defaultSlots(for config: RealschuleGraduationExamConfiguration) -> [RealschuleFinalExamSlot] {
        config.components.map { component in
            RealschuleFinalExamSlot(
                id: component.id,
                format: component.defaultFormat
            )
        }
    }

    static func component(id: String, in config: RealschuleGraduationExamConfiguration) -> GraduationExamComponentTemplate? {
        config.components.first { $0.id == id }
    }

    private static func schoolYearKey(from label: String) -> String {
        let parts = label.split(separator: "/")
        guard let start = parts.first else { return label }
        return String(start)
    }

    private static func emptyConfig(bundesland: Bundesland, schoolYearLabel: String) -> RealschuleGraduationExamConfiguration {
        RealschuleGraduationExamConfiguration(
            configVersion: "empty",
            bundesland: bundesland,
            schoolYearKey: schoolYearKey(from: schoolYearLabel),
            displayNameKey: "realschule.graduation.generic",
            shortNameKey: "realschule.graduation.genericShort",
            gradeLevel: 0,
            showsExamsNavigation: false,
            calculationType: .examAverageOnly,
            includeAnnualGradesInDisplay: false,
            showEinbringungenUI: false,
            components: [],
            sources: [],
            requiresOfficialVerification: false
        )
    }

    private static func configurations(for bundesland: Bundesland, schoolYearKey: String, grade: Int) -> RealschuleGraduationExamConfiguration {
        let yearConfigs = yearRegistry[bundesland] ?? [:]
        let config = yearConfigs[schoolYearKey] ?? yearConfigs["default"] ?? fallbackRegistry[bundesland]
        guard var resolved = config else {
            return placeholderConfig(for: bundesland, grade: grade, schoolYearKey: schoolYearKey)
        }
        let configuredExamGrade = resolved.gradeLevel
        resolved.gradeLevel = grade
        resolved.showsExamsNavigation = grade >= configuredExamGrade
        if grade < 10 {
            resolved = RealschuleGraduationExamConfiguration(
                configVersion: resolved.configVersion,
                bundesland: resolved.bundesland,
                schoolYearKey: resolved.schoolYearKey,
                displayNameKey: resolved.displayNameKey,
                shortNameKey: resolved.shortNameKey,
                gradeLevel: grade,
                showsExamsNavigation: false,
                calculationType: resolved.calculationType,
                includeAnnualGradesInDisplay: resolved.includeAnnualGradesInDisplay,
                showEinbringungenUI: false,
                components: [],
                sources: resolved.sources,
                requiresOfficialVerification: resolved.requiresOfficialVerification
            )
        }
        return resolved
    }

    private static func writtenFixed(_ id: String, _ key: String, _ subject: String) -> GraduationExamComponentTemplate {
        GraduationExamComponentTemplate(
            id: id,
            localizationTitleKey: key,
            type: .written,
            subjectSelection: .fixed,
            fixedSubjectName: subject,
            required: true,
            contributesToExamAverage: true,
            defaultFormat: .schriftlich,
            parts: [],
            weight: 1
        )
    }

    private static func oralFixed(_ id: String, _ key: String, _ subject: String, required: Bool = true) -> GraduationExamComponentTemplate {
        GraduationExamComponentTemplate(
            id: id,
            localizationTitleKey: key,
            type: .oral,
            subjectSelection: .fixed,
            fixedSubjectName: subject,
            required: required,
            contributesToExamAverage: required,
            defaultFormat: .muendlich,
            parts: [],
            weight: 1
        )
    }

    private static func choiceComponent(
        _ id: String,
        _ key: String,
        type: GraduationExamComponentType,
        required: Bool = true
    ) -> GraduationExamComponentTemplate {
        GraduationExamComponentTemplate(
            id: id,
            localizationTitleKey: key,
            type: type,
            subjectSelection: .selectableFromUserSubjects,
            fixedSubjectName: nil,
            required: required,
            contributesToExamAverage: true,
            defaultFormat: type == .oral ? .muendlich : nil,
            parts: [],
            weight: 1
        )
    }

    private static func multipartFixed(
        _ id: String,
        _ key: String,
        _ subject: String,
        secondPartKey: String
    ) -> GraduationExamComponentTemplate {
        GraduationExamComponentTemplate(
            id: id,
            localizationTitleKey: key,
            type: .written,
            subjectSelection: .fixed,
            fixedSubjectName: subject,
            required: true,
            contributesToExamAverage: true,
            defaultFormat: .schriftlich,
            parts: [
                GraduationExamPartTemplate(id: "written", type: .written, weightInComponent: 0.5, localizationTitleKey: "realschule.exam.part.written"),
                GraduationExamPartTemplate(id: "oral", type: .oral, weightInComponent: 0.5, localizationTitleKey: secondPartKey)
            ],
            weight: 1
        )
    }

    // MARK: - Bundesland registry (school year keyed)

    private static let yearRegistry: [Bundesland: [String: RealschuleGraduationExamConfiguration]] = [
        .bayern: ["default": bayern2025],
        .hessen: ["default": hessen2025],
        .hamburg: ["default": hamburg2025],
        .schleswigHolstein: ["default": schleswigHolstein2025],
        .badenWuerttemberg: ["default": badenWuerttemberg2025],
        .berlin: ["default": berlinPlaceholder],
        .brandenburg: ["default": brandenburgPlaceholder],
        .bremen: ["default": bremenPlaceholder],
        .mecklenburgVorpommern: ["default": mvPlaceholder],
        .niedersachsen: ["default": niedersachsenPlaceholder],
        .nordrheinWestfalen: ["default": nrwPlaceholder],
        .rheinlandPfalz: ["default": rlpPlaceholder],
        .saarland: ["default": saarlandPlaceholder],
        .sachsen: ["default": sachsenPlaceholder],
        .sachsenAnhalt: ["default": sachsenAnhalt2025],
        .thueringen: ["default": thueringenPlaceholder]
    ]

    private static let fallbackRegistry: [Bundesland: RealschuleGraduationExamConfiguration] = [:]

    private static let bayern2025 = RealschuleGraduationExamConfiguration(
        configVersion: "bayern-2025",
        bundesland: .bayern,
        schoolYearKey: "default",
        displayNameKey: "realschule.graduation.bayern",
        shortNameKey: "realschule.graduation.bayernShort",
        gradeLevel: 10,
        showsExamsNavigation: true,
        calculationType: .examPlusAnnualGrades,
        includeAnnualGradesInDisplay: true,
        showEinbringungenUI: false,
        components: [
            writtenFixed("bay-de", "realschule.exam.deutsch", "Deutsch"),
            oralFixed("bay-de-oral", "realschule.exam.optionalOral", "Deutsch", required: false),
            writtenFixed("bay-en", "realschule.exam.englisch", "Englisch"),
            oralFixed("bay-en-oral", "realschule.exam.optionalOral", "Englisch", required: false),
            writtenFixed("bay-ma", "realschule.exam.mathematik", "Mathematik"),
            oralFixed("bay-ma-oral", "realschule.exam.optionalOral", "Mathematik", required: false),
            GraduationExamComponentTemplate(
                id: "bay-profile",
                localizationTitleKey: "realschule.exam.profile",
                type: .written,
                subjectSelection: .profileElective,
                fixedSubjectName: nil,
                required: true,
                contributesToExamAverage: true,
                defaultFormat: .schriftlich,
                parts: [],
                weight: 1
            )
        ],
        sources: [
            ExamRuleSource(
                title: "KM Bayern – Profilfächer und Realschulabschluss",
                url: "https://www.km.bayern.de/lernen/schularten/realschule/profilfaecher-und-realschulabschluss",
                validFrom: "2025",
                lastVerified: "2026-03-14"
            ),
            ExamRuleSource(
                title: "BayMBl. 2025 Nr. 98 – Abschlussprüfung Realschule 2026",
                url: "https://www.verkuendung-bayern.de/baymbl/2025-98/",
                validFrom: "2026",
                lastVerified: "2026-03-14"
            )
        ],
        requiresOfficialVerification: false
    )

    private static let hessen2025 = RealschuleGraduationExamConfiguration(
        configVersion: "hessen-2025",
        bundesland: .hessen,
        schoolYearKey: "default",
        displayNameKey: "realschule.graduation.hessen",
        shortNameKey: "realschule.graduation.hessenShort",
        gradeLevel: 10,
        showsExamsNavigation: true,
        calculationType: .examPlusAnnualGrades,
        includeAnnualGradesInDisplay: true,
        showEinbringungenUI: false,
        components: [
            writtenFixed("he-de", "realschule.exam.deutsch", "Deutsch"),
            writtenFixed("he-ma", "realschule.exam.mathematik", "Mathematik"),
            GraduationExamComponentTemplate(
                id: "he-fl",
                localizationTitleKey: "realschule.exam.firstForeignLanguage",
                type: .written,
                subjectSelection: .selectableFromUserSubjects,
                fixedSubjectName: "Englisch",
                required: true,
                contributesToExamAverage: true,
                defaultFormat: .schriftlich,
                parts: [],
                weight: 1
            ),
            GraduationExamComponentTemplate(
                id: "he-presentation",
                localizationTitleKey: "realschule.exam.presentation",
                type: .presentation,
                subjectSelection: .presentationSubject,
                fixedSubjectName: nil,
                required: true,
                contributesToExamAverage: true,
                defaultFormat: nil,
                parts: [],
                weight: 1
            )
        ],
        sources: [
            ExamRuleSource(
                title: "Hessen Kultus – Realschulabschluss",
                url: "https://kultus.hessen.de/schulsystem/schulformen-und-bildungsgaenge/realschule/realschulabschluss",
                validFrom: "2025/2026",
                lastVerified: "2026-03-14"
            )
        ],
        requiresOfficialVerification: false
    )

    private static let hamburg2025 = RealschuleGraduationExamConfiguration(
        configVersion: "hamburg-2025",
        bundesland: .hamburg,
        schoolYearKey: "default",
        displayNameKey: "realschule.graduation.hamburgMSA",
        shortNameKey: "realschule.graduation.hamburgMSAShort",
        gradeLevel: 10,
        showsExamsNavigation: true,
        calculationType: .stateSpecific,
        includeAnnualGradesInDisplay: false,
        showEinbringungenUI: false,
        components: [
            writtenFixed("hh-de", "realschule.exam.deutsch", "Deutsch"),
            writtenFixed("hh-ma", "realschule.exam.mathematik", "Mathematik"),
            oralFixed("hh-en", "realschule.exam.englisch", "Englisch"),
            choiceComponent("hh-oral", "realschule.exam.chosenOral", type: .oral)
        ],
        sources: [
            ExamRuleSource(
                title: "hamburg.de – MSA",
                url: "https://www.hamburg.de/politik-und-verwaltung/behoerden/bsfb/einrichtungen-beratung/das-schulinformationszentrum-siz/extern-mittlerer-abschluss-120122",
                lastVerified: "2026-03-14"
            )
        ],
        requiresOfficialVerification: false
    )

    private static let schleswigHolstein2025 = RealschuleGraduationExamConfiguration(
        configVersion: "sh-2025",
        bundesland: .schleswigHolstein,
        schoolYearKey: "default",
        displayNameKey: "realschule.graduation.sh",
        shortNameKey: "realschule.graduation.shShort",
        gradeLevel: 10,
        showsExamsNavigation: true,
        calculationType: .examAverageOnly,
        includeAnnualGradesInDisplay: false,
        showEinbringungenUI: false,
        components: [
            writtenFixed("sh-de", "realschule.exam.deutsch", "Deutsch"),
            oralFixed("sh-de-oral", "realschule.exam.optionalOral", "Deutsch", required: false),
            writtenFixed("sh-ma", "realschule.exam.mathematik", "Mathematik"),
            oralFixed("sh-ma-oral", "realschule.exam.optionalOral", "Mathematik", required: false),
            GraduationExamComponentTemplate(
                id: "sh-en",
                localizationTitleKey: "realschule.exam.firstForeignLanguage",
                type: .written,
                subjectSelection: .fixed,
                fixedSubjectName: "Englisch",
                required: true,
                contributesToExamAverage: true,
                defaultFormat: .schriftlich,
                parts: [
                    GraduationExamPartTemplate(id: "written", type: .written, weightInComponent: 0.5, localizationTitleKey: "realschule.exam.part.written"),
                    GraduationExamPartTemplate(id: "oral", type: .oral, weightInComponent: 0.5, localizationTitleKey: "realschule.exam.part.oralPractical")
                ],
                weight: 1
            )
        ],
        sources: [
            ExamRuleSource(
                title: "Schleswig-Holstein Kultusministerium",
                url: "https://www.schleswig-holstein.de/DE/landesregierung/ministerien-bevollmaechtigte/MMBJG/schule",
                lastVerified: "2026-03-14"
            )
        ],
        requiresOfficialVerification: true
    )

    private static let badenWuerttemberg2025 = RealschuleGraduationExamConfiguration(
        configVersion: "bw-2025",
        bundesland: .badenWuerttemberg,
        schoolYearKey: "default",
        displayNameKey: "realschule.graduation.bw",
        shortNameKey: "realschule.graduation.bwShort",
        gradeLevel: 10,
        showsExamsNavigation: true,
        calculationType: .stateSpecific,
        includeAnnualGradesInDisplay: false,
        showEinbringungenUI: false,
        components: [
            writtenFixed("bw-de", "realschule.exam.deutsch", "Deutsch"),
            oralFixed("bw-de-oral", "realschule.exam.optionalOral", "Deutsch", required: false),
            writtenFixed("bw-ma", "realschule.exam.mathematik", "Mathematik"),
            oralFixed("bw-ma-oral", "realschule.exam.optionalOral", "Mathematik", required: false),
            writtenFixed("bw-en", "realschule.exam.englisch", "Englisch"),
            GraduationExamComponentTemplate(
                id: "bw-profile",
                localizationTitleKey: "realschule.exam.profile",
                type: .written,
                subjectSelection: .profileElective,
                fixedSubjectName: nil,
                required: true,
                contributesToExamAverage: true,
                defaultFormat: .schriftlich,
                parts: [],
                weight: 1
            ),
            GraduationExamComponentTemplate(
                id: "bw-communication",
                localizationTitleKey: "realschule.exam.communication",
                type: .communication,
                subjectSelection: .fixed,
                fixedSubjectName: "Englisch",
                required: true,
                contributesToExamAverage: true,
                defaultFormat: nil,
                parts: [],
                weight: 1
            ),
            GraduationExamComponentTemplate(
                id: "bw-profile-practical",
                localizationTitleKey: "realschule.exam.profilePractical",
                type: .practical,
                subjectSelection: .profileElective,
                fixedSubjectName: nil,
                required: true,
                contributesToExamAverage: true,
                defaultFormat: nil,
                parts: [],
                weight: 1
            ),
            GraduationExamComponentTemplate(
                id: "bw-optional-oral",
                localizationTitleKey: "realschule.exam.optionalOral",
                type: .oral,
                subjectSelection: .selectableFromUserSubjects,
                fixedSubjectName: nil,
                required: false,
                contributesToExamAverage: false,
                defaultFormat: .muendlich,
                parts: [],
                weight: nil
            )
        ],
        sources: [
            ExamRuleSource(
                title: "Kultusministerium Baden-Württemberg",
                url: "https://km.baden-wuerttemberg.de/",
                lastVerified: "2026-03-14"
            )
        ],
        requiresOfficialVerification: true
    )

    private static let sachsenAnhalt2025 = RealschuleGraduationExamConfiguration(
        configVersion: "sa-2025",
        bundesland: .sachsenAnhalt,
        schoolYearKey: "default",
        displayNameKey: "realschule.graduation.sa",
        shortNameKey: "realschule.graduation.saShort",
        gradeLevel: 10,
        showsExamsNavigation: true,
        calculationType: .examPlusAnnualGrades,
        includeAnnualGradesInDisplay: true,
        showEinbringungenUI: false,
        components: [
            writtenFixed("sa-de", "realschule.exam.deutsch", "Deutsch"),
            writtenFixed("sa-en", "realschule.exam.englisch", "Englisch"),
            writtenFixed("sa-ma", "realschule.exam.mathematik", "Mathematik"),
            choiceComponent("sa-oral-science", "realschule.exam.scienceOral", type: .oral),
            choiceComponent("sa-oral-other", "realschule.exam.chosenOral", type: .oral),
            choiceComponent("sa-oral", "realschule.exam.oralAdditional", type: .oral, required: false)
        ],
        sources: [
            ExamRuleSource(
                title: "Sachsen-Anhalt Kultusministerium",
                url: "https://bildung-lsa.de/",
                lastVerified: "2026-03-14"
            )
        ],
        requiresOfficialVerification: true
    )

    private static func placeholderConfig(for bundesland: Bundesland, grade: Int, schoolYearKey: String) -> RealschuleGraduationExamConfiguration {
        RealschuleGraduationExamConfiguration(
            configVersion: "placeholder-\(bundesland.rawValue)",
            bundesland: bundesland,
            schoolYearKey: schoolYearKey,
            displayNameKey: "realschule.graduation.generic",
            shortNameKey: "realschule.graduation.genericShort",
            gradeLevel: 10,
            showsExamsNavigation: grade == 10,
            calculationType: .examAverageOnly,
            includeAnnualGradesInDisplay: false,
            showEinbringungenUI: false,
            components: [],
            sources: [],
            requiresOfficialVerification: true
        )
    }

    private static var berlinPlaceholder: RealschuleGraduationExamConfiguration {
        placeholderWithCentralWritten(.berlin, components: [
            writtenFixed("be-de", "realschule.exam.deutsch", "Deutsch"),
            writtenFixed("be-ma", "realschule.exam.mathematik", "Mathematik"),
            multipartFixed("be-en", "realschule.exam.firstForeignLanguage", "Englisch", secondPartKey: "realschule.exam.part.oralPractical"),
            choiceComponent("be-presentation", "realschule.exam.presentation", type: .presentation)
        ], sourceURL: "https://www.berlin.de/sen/bildung/")
    }

    private static var brandenburgPlaceholder: RealschuleGraduationExamConfiguration {
        placeholderWithCentralWritten(.brandenburg, components: [
            writtenFixed("bb-de", "realschule.exam.deutsch", "Deutsch"),
            oralFixed("bb-de-oral", "realschule.exam.optionalOral", "Deutsch", required: false),
            writtenFixed("bb-ma", "realschule.exam.mathematik", "Mathematik"),
            oralFixed("bb-ma-oral", "realschule.exam.optionalOral", "Mathematik", required: false),
            multipartFixed("bb-en", "realschule.exam.englisch", "Englisch", secondPartKey: "realschule.exam.part.oral")
        ], sourceURL: "https://bravors.brandenburg.de/verordnungen/sek_i_v")
    }

    private static var bremenPlaceholder: RealschuleGraduationExamConfiguration {
        placeholderWithCentralWritten(.bremen, components: [
            writtenFixed("hb-de", "realschule.exam.deutsch", "Deutsch"),
            writtenFixed("hb-ma", "realschule.exam.mathematik", "Mathematik"),
            writtenFixed("hb-en", "realschule.exam.englisch", "Englisch"),
            choiceComponent("hb-oral", "realschule.exam.chosenOral", type: .oral)
        ], sourceURL: "https://www.bildung.bremen.de/")
    }

    private static var mvPlaceholder: RealschuleGraduationExamConfiguration {
        placeholderWithCentralWritten(.mecklenburgVorpommern, components: [
            writtenFixed("mv-de", "realschule.exam.deutsch", "Deutsch"),
            writtenFixed("mv-ma", "realschule.exam.mathematik", "Mathematik"),
            writtenFixed("mv-en", "realschule.exam.englisch", "Englisch"),
            choiceComponent("mv-oral", "realschule.exam.chosenOral", type: .oral)
        ], sourceURL: "https://www.bildung-mv.de/")
    }

    private static var niedersachsenPlaceholder: RealschuleGraduationExamConfiguration {
        placeholderWithCentralWritten(.niedersachsen, components: [
            writtenFixed("ni-de", "realschule.exam.deutsch", "Deutsch"),
            writtenFixed("ni-ma", "realschule.exam.mathematik", "Mathematik"),
            multipartFixed("ni-en", "realschule.exam.englisch", "Englisch", secondPartKey: "realschule.exam.part.oral"),
            choiceComponent("ni-oral", "realschule.exam.chosenOral", type: .oral)
        ], sourceURL: "https://www.mk.niedersachsen.de/")
    }

    private static var nrwPlaceholder: RealschuleGraduationExamConfiguration {
        placeholderWithCentralWritten(.nordrheinWestfalen, components: [
            writtenFixed("nw-de", "realschule.exam.deutsch", "Deutsch"),
            oralFixed("nw-de-oral", "realschule.exam.optionalOral", "Deutsch", required: false),
            writtenFixed("nw-ma", "realschule.exam.mathematik", "Mathematik"),
            oralFixed("nw-ma-oral", "realschule.exam.optionalOral", "Mathematik", required: false),
            writtenFixed("nw-en", "realschule.exam.englisch", "Englisch"),
            oralFixed("nw-en-oral", "realschule.exam.optionalOral", "Englisch", required: false)
        ], sourceURL: "https://www.schulministerium.nrw/")
    }

    private static var rlpPlaceholder: RealschuleGraduationExamConfiguration {
        RealschuleGraduationExamConfiguration(
            configVersion: "rlp-2025",
            bundesland: .rheinlandPfalz,
            schoolYearKey: "default",
            displayNameKey: "realschule.graduation.generic",
            shortNameKey: "realschule.graduation.genericShort",
            gradeLevel: 10,
            showsExamsNavigation: true,
            calculationType: .stateSpecific,
            includeAnnualGradesInDisplay: true,
            showEinbringungenUI: false,
            components: [],
            sources: [
                ExamRuleSource(
                    title: "Übergreifende Schulordnung § 75",
                    url: "https://bildung.rlp.de/",
                    lastVerified: "2026-12-25"
                )
            ],
            requiresOfficialVerification: false
        )
    }

    private static var saarlandPlaceholder: RealschuleGraduationExamConfiguration {
        RealschuleGraduationExamConfiguration(
            configVersion: "saarland-2026",
            bundesland: .saarland,
            schoolYearKey: "default",
            displayNameKey: "realschule.graduation.generic",
            shortNameKey: "realschule.graduation.genericShort",
            gradeLevel: 10,
            showsExamsNavigation: true,
            calculationType: .stateSpecific,
            includeAnnualGradesInDisplay: true,
            showEinbringungenUI: false,
            components: [
                writtenFixed("sl-de", "realschule.exam.deutsch", "Deutsch"),
                writtenFixed("sl-ma", "realschule.exam.mathematik", "Mathematik"),
                writtenFixed("sl-fs", "realschule.exam.firstForeignLanguage", "Englisch"),
                GraduationExamComponentTemplate(
                    id: "sl-praesentation",
                    localizationTitleKey: "realschule.exam.presentation",
                    type: .presentation,
                    subjectSelection: .selectableFromUserSubjects,
                    fixedSubjectName: nil,
                    required: true,
                    contributesToExamAverage: true,
                    defaultFormat: nil,
                    parts: [],
                    weight: 1
                ),
                GraduationExamComponentTemplate(
                    id: "sl-projekt",
                    localizationTitleKey: "realschule.exam.project",
                    type: .project,
                    subjectSelection: .selectableFromUserSubjects,
                    fixedSubjectName: nil,
                    required: true,
                    contributesToExamAverage: true,
                    defaultFormat: nil,
                    parts: [],
                    weight: 1
                ),
                GraduationExamComponentTemplate(
                    id: "sl-individuell",
                    localizationTitleKey: "realschule.exam.individual",
                    type: .oral,
                    subjectSelection: .selectableFromUserSubjects,
                    fixedSubjectName: nil,
                    required: true,
                    contributesToExamAverage: true,
                    defaultFormat: .muendlich,
                    parts: [],
                    weight: 1
                )
            ],
            sources: [
                ExamRuleSource(
                    title: "Saarland Prüfungsordnung mittlerer Bildungsabschluss vom 1. Juli 2025, § 6",
                    url: "https://www.saarland.de/mbk/DE/portale/bildungsserver/eltern-schueler/abschlusspruefungen/mittlererbildungsabschluss",
                    validFrom: "2026/27",
                    lastVerified: "2026-12-25"
                )
            ],
            requiresOfficialVerification: false
        )
    }

    private static var sachsenPlaceholder: RealschuleGraduationExamConfiguration {
        placeholderWithCentralWritten(.sachsen, components: [
            writtenFixed("sn-de", "realschule.exam.deutsch", "Deutsch"),
            writtenFixed("sn-ma", "realschule.exam.mathematik", "Mathematik"),
            writtenFixed("sn-en", "realschule.exam.englisch", "Englisch"),
            choiceComponent("sn-science", "realschule.exam.science", type: .written),
            choiceComponent("sn-oral", "realschule.exam.chosenOral", type: .oral)
        ], sourceURL: "https://www.revosax.sachsen.de/")
    }

    private static var thueringenPlaceholder: RealschuleGraduationExamConfiguration {
        placeholderWithCentralWritten(.thueringen, components: [
            writtenFixed("th-de", "realschule.exam.deutsch", "Deutsch"),
            writtenFixed("th-ma", "realschule.exam.mathematik", "Mathematik"),
            multipartFixed("th-en", "realschule.exam.englisch", "Englisch", secondPartKey: "realschule.exam.part.oralPractical"),
            choiceComponent("th-oral", "realschule.exam.chosenOral", type: .oral)
        ], sourceURL: "https://bildung.thueringen.de/")
    }

    private static func placeholderWithCentralWritten(
        _ bundesland: Bundesland,
        components: [GraduationExamComponentTemplate],
        sourceURL: String
    ) -> RealschuleGraduationExamConfiguration {
        RealschuleGraduationExamConfiguration(
            configVersion: "draft-\(bundesland.rawValue)-2025",
            bundesland: bundesland,
            schoolYearKey: "default",
            displayNameKey: "realschule.graduation.generic",
            shortNameKey: "realschule.graduation.genericShort",
            gradeLevel: 10,
            showsExamsNavigation: true,
            calculationType: .examAverageOnly,
            includeAnnualGradesInDisplay: false,
            showEinbringungenUI: false,
            components: components,
            sources: [
                ExamRuleSource(
                    title: "Landesportal Bildung",
                    url: sourceURL,
                    lastVerified: "2026-03-14"
                )
            ],
            requiresOfficialVerification: true
        )
    }
}
