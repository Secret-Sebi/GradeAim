import XCTest
@testable import SchulNoten

final class SchoolDirectoryTests: XCTestCase {

    func testGymnasiumBayernSuggestionsExcludeRealschulePrefix() {
        let results = SchoolDirectory.suggestions(
            query: "Gymnasium München",
            bundesland: .bayern,
            schoolType: .gymnasium,
            limit: 20
        )
        XCTAssertFalse(results.isEmpty)
        XCTAssertTrue(results.allSatisfy { $0.localizedCaseInsensitiveContains("Gymnasium") })
        XCTAssertFalse(results.contains { $0.localizedCaseInsensitiveContains("Realschule") })
    }

    func testRealschuleBayernDefaultSuggestionsAreInBayern() {
        let results = SchoolDirectory.suggestions(
            query: "",
            bundesland: .bayern,
            schoolType: .realschule,
            limit: 40
        )
        XCTAssertFalse(results.isEmpty)
        XCTAssertLessThanOrEqual(results.count, 40)
        XCTAssertFalse(results.contains { $0.hasPrefix("Gymnasium ") })
    }

    func testRealschuleSearchMuenchenFindsMunichSchools() {
        let results = SchoolDirectory.suggestions(
            query: "München",
            bundesland: .bayern,
            schoolType: .realschule,
            limit: 30
        )
        XCTAssertFalse(results.isEmpty)
        XCTAssertTrue(
            results.contains { $0.localizedCaseInsensitiveContains("München") || $0.localizedCaseInsensitiveContains("Muenchen") }
        )
    }

    func testRealschuleBadenWuerttembergSuggestionsNotGymnasium() {
        let results = SchoolDirectory.suggestions(
            query: "",
            bundesland: .badenWuerttemberg,
            schoolType: .realschule,
            limit: 30
        )
        XCTAssertFalse(results.isEmpty)
        XCTAssertFalse(results.contains { name in
            name.lowercased().hasPrefix("gymnasium ") && !name.lowercased().contains("realsch")
        })
    }

    func testRealschuleBundeslandDefaultsDiffer() {
        let bayern = SchoolDirectory.suggestions(
            query: "",
            bundesland: .bayern,
            schoolType: .realschule,
            limit: 80
        )
        let hessen = SchoolDirectory.suggestions(
            query: "",
            bundesland: .hessen,
            schoolType: .realschule,
            limit: 80
        )
        XCTAssertNotEqual(Set(bayern), Set(hessen))
    }

    func testRealschuleHessenSearchReturnsResults() {
        let results = SchoolDirectory.suggestions(
            query: "Frankfurt",
            bundesland: .hessen,
            schoolType: .realschule,
            limit: 20
        )
        XCTAssertFalse(results.isEmpty)
    }

    func testGymnasiumUnchangedForHessen() {
        let results = SchoolDirectory.suggestions(
            query: "",
            bundesland: .hessen,
            schoolType: .gymnasium,
            limit: 5
        )
        XCTAssertFalse(results.isEmpty)
        XCTAssertTrue(results.allSatisfy { $0.localizedCaseInsensitiveContains("Gymnasium") || $0.localizedCaseInsensitiveContains("Schule") })
    }
}
