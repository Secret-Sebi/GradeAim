import XCTest
@testable import SchulNoten

final class DataSyncMergerImportTests: XCTestCase {
    func testBackupImportMergeKeepsBothSubjects() throws {
        var local = AppData.empty
        local.profile.schoolType = .gymnasium
        local.profile.mode = .regular
        local.subjects = [Subject(name: "Deutsch")]

        var remote = AppData.empty
        remote.profile.schoolType = .gymnasium
        remote.profile.mode = .regular
        remote.subjects = [Subject(name: "Mathematik")]

        let merged = AppDataMerger.merge(local: local, remote: remote)
        XCTAssertEqual(merged.subjects.count, 2)
        XCTAssertTrue(merged.subjects.contains { $0.name == "Deutsch" })
        XCTAssertTrue(merged.subjects.contains { $0.name == "Mathematik" })
    }
}
