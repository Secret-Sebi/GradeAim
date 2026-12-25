import XCTest
@testable import SchulNoten

final class RealschuleAbschlussTests: XCTestCase {

    func testBayernExamGradeWeightsWrittenTwice() {
        XCTAssertEqual(
            RealschuleAbschlussCalculator.bayernPruefungsnote(schriftlich: 2, muendlich: 4),
            8.0 / 3.0,
            accuracy: 0.001
        )
        XCTAssertEqual(
            RealschuleAbschlussCalculator.bayernPruefungsnote(schriftlich: 3, muendlich: nil),
            3,
            accuracy: 0.001
        )
    }

    func testBayernHalfPointFollowsExamGrade() {
        let worse = RealschuleAbschlussCalculator.endnote(bundesland: .bayern, jahresnote: 2, pruefungsnote: 3)
        XCTAssertEqual(worse.value, 3)
        let better = RealschuleAbschlussCalculator.endnote(bundesland: .bayern, jahresnote: 3, pruefungsnote: 2)
        XCTAssertEqual(better.value, 2)
        let far = RealschuleAbschlussCalculator.endnote(bundesland: .bayern, jahresnote: 1, pruefungsnote: 4)
        // Mittelwert 2.5, Prüfungsnote gibt den Ausschlag zur schlechteren Seite: 3
        XCTAssertEqual(far.value, 3)
    }

    func testBayernOverallUsesSubjectEndnotenNotCombinedAverages() {
        let subjects = [
            subject("Deutsch"),
            subject("Englisch"),
            subject("Mathematik"),
            subject("Physik"),
            subject("Sport")
        ]
        let grades = subjects.flatMap { yearGrades(subject: $0, grade: $0.name == "Sport" ? 2 : 2) }
        let config = config(.bayern)
        let slots = slots(for: config, grades: [
            "Deutsch": 3, "Englisch": 3, "Mathematik": 3, "Physik": 3
        ], subjects: subjects)

        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots,
            config: config,
            subjects: subjects,
            grades: grades
        )
        // Four exam subjects: Jahresnote 2, Prüfung 3 → Endnote 3. Sport stays 2.
        // (3+3+3+3+2) / 5 = 2.8
        // Old formula: exam average 3, annual average 2, combined 2.5
        XCTAssertEqual(score ?? -1, 2.8, accuracy: 0.001)
    }

    func testHessenEndnoteWeightsYearGradeTwice() {
        let result = RealschuleAbschlussCalculator.endnote(bundesland: .hessen, jahresnote: 3, pruefungsnote: 4)
        XCTAssertEqual(result.value, 3)
    }

    func testHessenGesamtleistungDoublesExamSubjectsAndTruncates() {
        let subjects = [subject("Deutsch"), subject("Sport")]
        let grades = yearGrades(subject: subjects[0], grade: 3) + yearGrades(subject: subjects[1], grade: 2)
        let config = config(.hessen)
        var slots = RealschuleGraduationExamProvider.defaultSlots(for: config)
        slots = slots.map { slot in
            var copy = slot
            if let name = config.components.first(where: { $0.id == slot.id })?.fixedSubjectName,
               let subject = subjects.first(where: { $0.name == name }) {
                copy.subjectId = subject.id
                copy.grade = 3
            } else if slot.id == "he-presentation" {
                copy.subjectId = subjects[1].id
                copy.grade = 3
            } else {
                copy.grade = 3
            }
            return copy
        }
        // Only Deutsch is a user subject among the written exams. Give every exam component grade 3
        // and Jahresnote 3 so each exam Endnote is 3. Sport stays 2 and counts once.
        // Exam subjects: Deutsch, Mathematik, Englisch, presentation. Only Deutsch and the presentation
        // subject exist in this fixture, so the Schnitt waits until every exam subject has a Jahresnote.
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots,
            config: config,
            subjects: subjects,
            grades: grades
        )
        XCTAssertNil(score)
    }

    func testBadenWuerttembergEndnoteIsAverageToOneDecimal() {
        let result = RealschuleAbschlussCalculator.endnote(bundesland: .badenWuerttemberg, jahresnote: 2, pruefungsnote: 3)
        XCTAssertEqual(result.value ?? -1, 2.5, accuracy: 0.001)
    }

    func testNordrheinWestfalenTeacherDecidesWhenNotesDiffer() {
        let same = RealschuleAbschlussCalculator.endnote(bundesland: .nordrheinWestfalen, jahresnote: 3, pruefungsnote: 3)
        XCTAssertEqual(same.value, 3)
        let differ = RealschuleAbschlussCalculator.endnote(bundesland: .nordrheinWestfalen, jahresnote: 2, pruefungsnote: 3)
        XCTAssertNil(differ.value)
        XCTAssertEqual(differ.decision, .teacher)
    }

    func testNordrheinWestfalenOralUsesFiveThreeTwoAndHalfFavorsStudent() {
        let better = RealschuleAbschlussCalculator.endnote(
            bundesland: .nordrheinWestfalen,
            jahresnote: 2,
            pruefungsnote: 4,
            muendlich: 1
        )
        // Difference is more than one note. (5*2 + 3*4 + 2*1) / 10 = 2.4 → better grade 2
        XCTAssertEqual(better.value, 2)
        let worse = RealschuleAbschlussCalculator.endnote(
            bundesland: .nordrheinWestfalen,
            jahresnote: 2,
            pruefungsnote: 4,
            muendlich: 3
        )
        // (5*2 + 3*4 + 2*3) / 10 = 2.8 → 3
        XCTAssertEqual(worse.value, 3)
    }

    func testNiedersachsenExamCountsOneThird() {
        let result = RealschuleAbschlussCalculator.endnote(bundesland: .niedersachsen, jahresnote: 2, pruefungsnote: 5)
        XCTAssertEqual(result.value, 3)
    }

    func testBrandenburgWeightsYearThreeExamTwoAndMidpointFavorsStudent() {
        let rounded = RealschuleAbschlussCalculator.endnote(bundesland: .brandenburg, jahresnote: 2, pruefungsnote: 4)
        XCTAssertEqual(rounded.value, 3)
        let midpoint = RealschuleAbschlussCalculator.endnote(bundesland: .brandenburg, jahresnote: 2, pruefungsnote: 3)
        // (6+6)/5 = 2.4 → 2
        XCTAssertEqual(midpoint.value, 2)
        let exact = RealschuleAbschlussCalculator.endnote(bundesland: .brandenburg, jahresnote: 1, pruefungsnote: 2)
        // (3+4)/5 = 1.4 → 1
        XCTAssertEqual(exact.value, 1)
        let half = RealschuleAbschlussCalculator.roundedHalfFavoringStudent(2.5)
        XCTAssertEqual(half, 2)
    }

    func testBremenKeepsOneDecimal() {
        let result = RealschuleAbschlussCalculator.endnote(bundesland: .bremen, jahresnote: 2, pruefungsnote: 4)
        XCTAssertEqual(result.value ?? -1, 2.7, accuracy: 0.001)
    }

    func testMecklenburgVorpommernSixtyFortyAndHalfIsCommittee() {
        let down = RealschuleAbschlussCalculator.endnote(bundesland: .mecklenburgVorpommern, jahresnote: 2, pruefungsnote: 3)
        XCTAssertEqual(down.value, 2)
        let up = RealschuleAbschlussCalculator.endnote(bundesland: .mecklenburgVorpommern, jahresnote: 3, pruefungsnote: 2)
        // 0.6*3 + 0.4*2 = 2.6 → 3
        XCTAssertEqual(up.value, 3)
        let half = RealschuleAbschlussCalculator.endnote(bundesland: .mecklenburgVorpommern, jahresnote: 2.5, pruefungsnote: 2.5)
        XCTAssertNil(half.value)
        XCTAssertEqual(half.decision, .committee)
    }

    func testSachsenHalfPointIsCommittee() {
        let result = RealschuleAbschlussCalculator.endnote(bundesland: .sachsen, jahresnote: 2, pruefungsnote: 3)
        XCTAssertNil(result.value)
        XCTAssertEqual(result.decision, .committee)
        XCTAssertEqual(result.alternateValue, 3)
    }

    func testSachsenAnhaltHalfPointIsCommittee() {
        let result = RealschuleAbschlussCalculator.endnote(bundesland: .sachsenAnhalt, jahresnote: 2, pruefungsnote: 3)
        XCTAssertNil(result.value)
        XCTAssertEqual(result.decision, .committee)
    }

    func testThueringenFractionFollowsExamGrade() {
        let result = RealschuleAbschlussCalculator.endnote(bundesland: .thueringen, jahresnote: 2, pruefungsnote: 3)
        XCTAssertEqual(result.value, 3)
        let far = RealschuleAbschlussCalculator.endnote(bundesland: .thueringen, jahresnote: 1, pruefungsnote: 4)
        XCTAssertEqual(far.value, 3)
    }

    func testSchleswigHolsteinWeightsYearTwoExamOne() {
        let result = RealschuleAbschlussCalculator.endnote(bundesland: .schleswigHolstein, jahresnote: 2, pruefungsnote: 4)
        // (4+4)/3 = 2.666 → 3
        XCTAssertEqual(result.value, 3)
    }

    func testHamburgWeightsExamTwentyPercent() {
        let result = RealschuleAbschlussCalculator.endnote(bundesland: .hamburg, jahresnote: 2, pruefungsnote: 4)
        // 0.8*2 + 0.2*4 = 2.4 → 2
        XCTAssertEqual(result.value, 2)
    }

    func testBerlinDoesNotMixYearAndExamIntoOneEndnote() {
        let result = RealschuleAbschlussCalculator.endnote(bundesland: .berlin, jahresnote: 2, pruefungsnote: 4)
        XCTAssertNil(result.value)
        XCTAssertEqual(result.decision, .separate)
    }

    func testRheinlandPfalzUsesYearGradesOnly() {
        let subjects = [subject("Deutsch"), subject("Sport")]
        let grades = yearGrades(subject: subjects[0], grade: 2) + yearGrades(subject: subjects[1], grade: 4)
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: [],
            config: config(.rheinlandPfalz),
            subjects: subjects,
            grades: grades
        )
        XCTAssertEqual(score ?? -1, 3, accuracy: 0.001)
    }

    func testSaarlandGesamtpruefungsleistung() {
        let value = RealschuleAbschlussCalculator.saarlandGesamtpruefungsleistung(
            deutsch: 2, mathematik: 3, fremdsprache: 2, praesentation: 1, projekt: 2, individuell: 3
        )
        XCTAssertEqual(value ?? -1, 2.2, accuracy: 0.001)
    }

    func testBrandenburgEnglishUsesYearWrittenAndOral() {
        let subjects = [subject("Deutsch"), subject("Mathematik"), subject("Englisch")]
        let grades = subjects.flatMap { yearGrades(subject: $0, grade: 3) }
        let config = config(.brandenburg)
        var slots = filledSlots(config: config, subjects: subjects, examGrade: 3)
        slots = slots.map { slot in
            guard slot.id == "bb-en" else { return slot }
            var copy = slot
            copy.grade = 5
            copy.partGrades = ["written": 2, "oral": 1]
            return copy
        }
        // Englisch: (3*3 + 2 + 1) / 5 = 2.4 → 2. Deutsch und Mathematik bleiben 3.
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots, config: config, subjects: subjects, grades: grades
        )
        XCTAssertEqual(score ?? -1, 8.0 / 3.0, accuracy: 0.001)
    }

    func testBrandenburgEnglishWithoutOralDoesNotInventASchnitt() {
        let subjects = [subject("Deutsch"), subject("Mathematik"), subject("Englisch")]
        let grades = subjects.flatMap { yearGrades(subject: $0, grade: 2) }
        let config = config(.brandenburg)
        var slots = filledSlots(config: config, subjects: subjects, examGrade: 2)
        slots = slots.map { slot in
            guard slot.id == "bb-en" else { return slot }
            var copy = slot
            copy.grade = 4
            copy.partGrades = ["written": 4]
            return copy
        }
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots, config: config, subjects: subjects, grades: grades
        )
        XCTAssertNil(score)
    }

    func testHamburgUsesWrittenGermanMathAndOralEnglishPlusChoice() {
        let config = config(.hamburg)
        XCTAssertEqual(Set(config.components.map(\.id)), ["hh-de", "hh-ma", "hh-en", "hh-oral"])
        XCTAssertEqual(config.components.first { $0.id == "hh-de" }?.parts.count, 0)
        XCTAssertEqual(config.components.first { $0.id == "hh-en" }?.type, .oral)
        XCTAssertEqual(config.components.first { $0.id == "hh-oral" }?.subjectSelection, .selectableFromUserSubjects)
    }

    func testHamburgSchnittWeightsExamTwentyPercent() {
        let subjects = [subject("Deutsch"), subject("Mathematik"), subject("Englisch"), subject("Geschichte")]
        let grades = subjects.flatMap { yearGrades(subject: $0, grade: 2) }
        let config = config(.hamburg)
        var slots = filledSlots(config: config, subjects: subjects, examGrade: 4)
        if let index = slots.firstIndex(where: { $0.id == "hh-oral" }) {
            slots[index].subjectId = subjects[3].id
        }
        // Jedes Prüfungsfach: 0.8*2 + 0.2*4 = 2.4 → 2
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots, config: config, subjects: subjects, grades: grades
        )
        XCTAssertEqual(score ?? -1, 2.0, accuracy: 0.001)
    }

    func testSaarlandExamAverageUsesOfficialWeights() {
        let config = config(.saarland)
        let slots = [
            RealschuleFinalExamSlot(id: "sl-de", grade: 2),
            RealschuleFinalExamSlot(id: "sl-ma", grade: 4),
            RealschuleFinalExamSlot(id: "sl-fs", grade: 3),
            RealschuleFinalExamSlot(id: "sl-praesentation", grade: 1),
            RealschuleFinalExamSlot(id: "sl-projekt", grade: 2),
            RealschuleFinalExamSlot(id: "sl-individuell", grade: 3)
        ]
        let average = RealschuleAbschlussCalculator.pruefungsDurchschnitt(slots: slots, config: config)
        XCTAssertEqual(average ?? -1, 2.6, accuracy: 0.001)
    }

    func testSaarlandIncompleteExamDoesNotFallBackToYearAverage() {
        let subjects = [subject("Deutsch"), subject("Sport")]
        let grades = yearGrades(subject: subjects[0], grade: 2) + yearGrades(subject: subjects[1], grade: 4)
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: [RealschuleFinalExamSlot(id: "sl-de", grade: 3)],
            config: config(.saarland),
            subjects: subjects,
            grades: grades
        )
        XCTAssertNil(score)
    }

    func testSaarlandCompleteSchnittAveragesYearsAndGesamtpruefung() {
        let subjects = [subject("Deutsch"), subject("Sport")]
        let grades = yearGrades(subject: subjects[0], grade: 2) + yearGrades(subject: subjects[1], grade: 4)
        let slots = [
            RealschuleFinalExamSlot(id: "sl-de", grade: 2),
            RealschuleFinalExamSlot(id: "sl-ma", grade: 4),
            RealschuleFinalExamSlot(id: "sl-fs", grade: 3),
            RealschuleFinalExamSlot(id: "sl-praesentation", grade: 1),
            RealschuleFinalExamSlot(id: "sl-projekt", grade: 2),
            RealschuleFinalExamSlot(id: "sl-individuell", grade: 3)
        ]
        // Jahresnoten 2 und 4, Gesamtprüfungsleistung 2.6 → (2+4+2.6)/3
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots, config: config(.saarland), subjects: subjects, grades: grades
        )
        XCTAssertEqual(score ?? -1, 8.6 / 3.0, accuracy: 0.001)
    }

    func testBadenWuerttembergEnglishWeightsWrittenThreeCommunicationTwo() {
        let subjects = [
            subject("Deutsch"), subject("Mathematik"), subject("Englisch"), subject("Technik"), subject("Sport")
        ]
        let grades = subjects.flatMap { yearGrades(subject: $0, grade: 2) }
        let config = config(.badenWuerttemberg)
        var slots = filledSlots(config: config, subjects: subjects, examGrade: 2)
        slots = slots.map { slot in
            var copy = slot
            if slot.id == "bw-en" { copy.grade = 2 }
            if slot.id == "bw-communication" {
                copy.subjectId = subjects[2].id
                copy.grade = 4
            }
            if slot.id == "bw-profile" || slot.id == "bw-profile-practical" {
                copy.subjectId = subjects[3].id
                copy.grade = 2
            }
            return copy
        }
        // Englisch Prüfungsleistung (3*2 + 2*4) / 5 = 2.8. Endnote (2+2.8)/2 = 2.4
        // Übrige Prüfungsfächer 2, Sport 2. Schnitt (2+2+2.4+2+2)/5 = 2.08
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots, config: config, subjects: subjects, grades: grades
        )
        XCTAssertEqual(score ?? -1, 2.08, accuracy: 0.001)
    }

    func testSchleswigHolsteinDeutschOralHalfFavorsStudent() {
        let subjects = [subject("Deutsch"), subject("Mathematik"), subject("Englisch")]
        let grades = subjects.flatMap { yearGrades(subject: $0, grade: 3) }
        let config = config(.schleswigHolstein)
        var slots = filledSlots(config: config, subjects: subjects, examGrade: 3)
        slots = slots.map { slot in
            var copy = slot
            if slot.id == "sh-de-oral" {
                copy.subjectId = subjects[0].id
                copy.grade = 2
            }
            if slot.id == "sh-en" {
                copy.partGrades = ["written": 3, "oral": 3]
                copy.grade = nil
            }
            return copy
        }
        // Deutsch Prüfungsnote (3+2)/2 = 2.5 → 2. Endnote (3+3+2)/3 = 2.666 → 3
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots, config: config, subjects: subjects, grades: grades
        )
        XCTAssertEqual(score ?? -1, 3.0, accuracy: 0.001)
    }

    func testNiedersachsenEnglishWeightsWrittenTwoOralOne() {
        let subjects = [subject("Deutsch"), subject("Mathematik"), subject("Englisch"), subject("Geschichte")]
        let grades = subjects.flatMap { yearGrades(subject: $0, grade: 3) }
        let config = config(.niedersachsen)
        var slots = filledSlots(config: config, subjects: subjects, examGrade: 3)
        slots = slots.map { slot in
            guard slot.id == "ni-en" else { return slot }
            var copy = slot
            copy.grade = nil
            copy.partGrades = ["written": 4, "oral": 2]
            return copy
        }
        if let index = slots.firstIndex(where: { $0.id == "ni-oral" }) {
            slots[index].subjectId = subjects[3].id
            slots[index].grade = 3
        }
        // Englisch Prüfungsnote (2*4 + 2) / 3 = 3.333. Endnote (2*3 + 3.333) / 3 = 3.111 → 3
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots, config: config, subjects: subjects, grades: grades
        )
        XCTAssertEqual(score ?? -1, 3.0, accuracy: 0.001)
    }

    func testThueringenEnglishWeightsWrittenSeventyFive() {
        let subjects = [subject("Deutsch"), subject("Mathematik"), subject("Englisch"), subject("Geschichte")]
        let grades = yearGrades(subject: subjects[0], grade: 3)
            + yearGrades(subject: subjects[1], grade: 3)
            + yearGrades(subject: subjects[2], grade: 4)
            + yearGrades(subject: subjects[3], grade: 3)
        let config = config(.thueringen)
        var slots = filledSlots(config: config, subjects: subjects, examGrade: 3)
        slots = slots.map { slot in
            guard slot.id == "th-en" else { return slot }
            var copy = slot
            copy.grade = nil
            copy.partGrades = ["written": 3, "oral": 4]
            return copy
        }
        if let index = slots.firstIndex(where: { $0.id == "th-oral" }) {
            slots[index].subjectId = subjects[3].id
            slots[index].grade = 3
        }
        // Englisch Prüfungsnote 0.75*3 + 0.25*4 = 3.25 → 3. Endnote aus 4 und 3 → 3
        let score = RealschuleAbschlussCalculator.abschlussSchnitt(
            slots: slots, config: config, subjects: subjects, grades: grades
        )
        XCTAssertEqual(score ?? -1, 3.0, accuracy: 0.001)
    }

    func testRheinlandPfalzHasNoAbschlussExam() {
        XCTAssertTrue(config(.rheinlandPfalz).components.isEmpty)
    }

    func testEveryStateWithUniformGradesKeepsThatGrade() {
        let names = ["Deutsch", "Mathematik", "Englisch", "Physik", "Geschichte", "Sport", "Technik"]
        for land in Bundesland.allCases {
            let subjects = names.map(subject)
            let grades = subjects.flatMap { yearGrades(subject: $0, grade: 2) }
            let config = config(land)
            let slots = filledSlots(config: config, subjects: subjects, examGrade: 2)
            let score = RealschuleAbschlussCalculator.abschlussSchnitt(
                slots: slots, config: config, subjects: subjects, grades: grades
            )
            XCTAssertEqual(score ?? -1, 2.0, accuracy: 0.001, "\(land)")
        }
    }

    private func config(_ land: Bundesland) -> RealschuleGraduationExamConfiguration {
        var profile = UserProfile.default
        profile.schoolType = .realschule
        profile.bundesland = land
        profile.mode = .regular
        profile.gradeLevel = .regular(10)
        return RealschuleGraduationExamProvider.resolve(profile: profile)
    }

    private func subject(_ name: String) -> Subject {
        Subject(name: name, colorHex: "FFFFFF")
    }

    private func yearGrades(subject: Subject, grade: Int) -> [Grade] {
        [
            Grade(subjectId: subject.id, points: grade, type: .test, halbjahr: 1),
            Grade(subjectId: subject.id, points: grade, type: .test, halbjahr: 2)
        ]
    }

    private func slots(
        for config: RealschuleGraduationExamConfiguration,
        grades examGrades: [String: Double],
        subjects: [Subject]
    ) -> [RealschuleFinalExamSlot] {
        config.components.map { component in
            let name = component.fixedSubjectName ?? subjects.first { $0.name == "Physik" }?.name
            let subject = subjects.first { $0.name == name }
            return RealschuleFinalExamSlot(
                id: component.id,
                subjectId: subject?.id,
                grade: name.flatMap { examGrades[$0] } ?? examGrades["Physik"]
            )
        }
    }

    private func filledSlots(
        config: RealschuleGraduationExamConfiguration,
        subjects: [Subject],
        examGrade: Double
    ) -> [RealschuleFinalExamSlot] {
        let fallback = ["Physik", "Geschichte", "Technik", "Sport"]
        var used = Set<UUID>()
        return config.components.map { component in
            let subject: Subject?
            if let name = component.fixedSubjectName {
                subject = subjects.first { $0.name == name }
            } else if component.subjectSelection == .profileElective {
                subject = subjects.first { $0.name == "Physik" || $0.name == "Technik" }
            } else {
                subject = subjects.first { fallback.contains($0.name) && !used.contains($0.id) }
            }
            if let subject { used.insert(subject.id) }
            var slot = RealschuleFinalExamSlot(
                id: component.id,
                subjectId: subject?.id,
                grade: component.parts.isEmpty ? examGrade : nil
            )
            if !component.parts.isEmpty {
                slot.partGrades = Dictionary(uniqueKeysWithValues: component.parts.map { ($0.id, examGrade) })
            }
            return slot
        }
    }
}
