import Foundation

enum GradeAimCloudConfig {
    static let oauthRedirectScheme = "gradeaim"
    static let oauthRedirectURL = "\(oauthRedirectScheme)://auth-callback"

    static var supabaseURL: URL? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "GradeAimSupabaseURL") as? String else {
            return nil
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("$("),
              trimmed.contains("supabase"), !trimmed.contains("YOUR_PROJECT") else {
            return nil
        }
        return URL(string: trimmed)
    }

    static var anonKey: String? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "GradeAimSupabaseAnonKey") as? String else {
            return nil
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("$("), !trimmed.contains("YOUR_SUPABASE") else {
            return nil
        }
        return trimmed
    }

    static var isConfigured: Bool {
        supabaseURL != nil && anonKey != nil
    }
}
