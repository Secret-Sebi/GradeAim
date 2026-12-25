import XCTest
@testable import SchulNoten

final class AccountAuthErrorTests: XCTestCase {
    func testCancelledErrorHasDescription() {
        let error = AccountAuthError.cancelled
        XCTAssertEqual(error.errorDescription, "Cancelled")
    }
}