import Foundation

/// Zentrale App-Store-Links für GradeAim (Bundle: `de.jankhudaidagradeaim.app`).
enum AppStoreLinks {
    /// Apple App Store ID (iTunes Lookup über Bundle Identifier).
    static let appleAppID = "6807576239"

    static var writeReviewURL: URL? {
        URL(string: "https://apps.apple.com/app/id\(appleAppID)?action=write-review")
    }
}
