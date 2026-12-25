import XCTest
@testable import SchulNoten

final class AppDataMergerTests: XCTestCase {

    func testGradeConflictMergeKeepsNewerTimestamp() {
        let subjectId = UUID()
        let gradeId = UUID()
        let subject = Subject(id: subjectId, name: "Mathe")

        var local = AppData.empty
        local.subjects = [subject]
        local.grades = [
            Grade(
                id: gradeId,
                subjectId: subjectId,
                points: 10,
                type: .test,
                date: Date(timeIntervalSince1970: 100),
                syncUpdatedAt: Date(timeIntervalSince1970: 200)
            )
        ]

        var remote = AppData.empty
        remote.subjects = [subject]
        remote.grades = [
            Grade(
                id: gradeId,
                subjectId: subjectId,
                points: 14,
                type: .test,
                date: Date(timeIntervalSince1970: 100),
                syncUpdatedAt: Date(timeIntervalSince1970: 300)
            )
        ]

        let merged = AppDataMerger.merge(local: local, remote: remote)
        XCTAssertEqual(merged.grades.count, 1)
        XCTAssertEqual(merged.grades[0].points, 14)
    }

    func testGradeConflictMergeKeepsLocalWhenNewer() {
        let subjectId = UUID()
        let gradeId = UUID()
        let subject = Subject(id: subjectId, name: "Deutsch")

        var local = AppData.empty
        local.subjects = [subject]
        local.grades = [
            Grade(
                id: gradeId,
                subjectId: subjectId,
                points: 12,
                type: .klausur,
                syncUpdatedAt: Date(timeIntervalSince1970: 500)
            )
        ]

        var remote = AppData.empty
        remote.subjects = [subject]
        remote.grades = [
            Grade(
                id: gradeId,
                subjectId: subjectId,
                points: 8,
                type: .klausur,
                syncUpdatedAt: Date(timeIntervalSince1970: 100)
            )
        ]

        let merged = AppDataMerger.merge(local: local, remote: remote)
        XCTAssertEqual(merged.grades[0].points, 12)
    }

    func testPhoneDropsOldSubjectsWhenAccountAlreadyHasThatName() {
        let oldMath = UUID()
        let accountMath = UUID()
        let physics = UUID()
        var account = AppData.empty
        account.subjects = [
            Subject(id: oldMath, name: "Mathe"),
            Subject(id: accountMath, name: "Mathe"),
            Subject(id: physics, name: "Physik")
        ]
        account.grades = [
            Grade(id: UUID(), subjectId: oldMath, points: 5, type: .test),
            Grade(id: UUID(), subjectId: accountMath, points: 13, type: .test)
        ]

        let cleaned = AppDataMerger.removingPreviousAccountDuplicates(
            account: account,
            deviceSubjectIds: [oldMath]
        )

        XCTAssertEqual(cleaned.subjects.map(\.id), [accountMath, physics])
        XCTAssertEqual(cleaned.grades.map(\.subjectId), [accountMath])
    }

    func testIPadDropsPhoneCopiesOfTheSameSubject() {
        let accountMath = UUID()
        let phoneMath = UUID()
        let physics = UUID()
        var account = AppData.empty
        account.subjects = [
            Subject(id: accountMath, name: "Deutsch"),
            Subject(id: phoneMath, name: "Deutsch"),
            Subject(id: physics, name: "Englisch")
        ]

        let cleaned = AppDataMerger.removingPreviousAccountDuplicates(
            account: account,
            deviceSubjectIds: [accountMath, physics]
        )

        XCTAssertEqual(Set(cleaned.subjects.map(\.id)), [accountMath, physics])
    }
}
