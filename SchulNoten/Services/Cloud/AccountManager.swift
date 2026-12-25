import Foundation

struct GradeAimAccountSession: Equatable {
    let userId: String
    var email: String?
    var username: String?
    var accessToken: String
    var refreshToken: String
    var expiresAt: Date?
    var isLocalApple: Bool

    init(from auth: SupabaseAuthSession, username: String? = nil) {
        userId = auth.user.id.uuidString.lowercased()
        email = auth.user.email
        self.username = username
        accessToken = auth.accessToken
        refreshToken = auth.refreshToken
        if let expiresIn = auth.expiresIn {
            expiresAt = Date().addingTimeInterval(TimeInterval(expiresIn))
        }
        isLocalApple = false
    }

    init(tokens: GradeAimAuthTokens, username: String? = nil) {
        userId = tokens.userId
        email = tokens.email
        self.username = username
        accessToken = tokens.accessToken
        refreshToken = tokens.refreshToken
        expiresAt = tokens.expiresAt
        isLocalApple = tokens.isLocalApple
    }

    init(localAppleUserId: String, email: String?, username: String?) {
        userId = localAppleUserId
        self.email = email
        self.username = username
        accessToken = ""
        refreshToken = ""
        expiresAt = nil
        isLocalApple = true
    }

    func asKeychainTokens() -> GradeAimAuthTokens {
        GradeAimAuthTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresAt: expiresAt,
            userId: userId,
            email: email,
            isLocalApple: isLocalApple
        )
    }
}

enum CloudSyncStatus: Equatable {
    case synced
    case syncing
    case offline
    case error(String)
}

@MainActor
@Observable
final class AccountManager {
    static let shared = AccountManager()

    private(set) var session: GradeAimAccountSession?
    private(set) var syncStatus: CloudSyncStatus = .offline
    private(set) var isRestoringSession = false
    var authErrorMessage: String?

    private init() {}

    var isSignedIn: Bool { session != nil }

    func setSyncStatus(_ status: CloudSyncStatus) {
        syncStatus = status
    }

    func applySession(_ auth: SupabaseAuthSession, username: String? = nil) throws {
        let accountSession = GradeAimAccountSession(from: auth, username: username)
        try KeychainTokenStore.save(accountSession.asKeychainTokens())
        session = accountSession
        authErrorMessage = nil
    }

    func applyLocalAppleSession(userId: String, email: String?, username: String?) throws {
        let accountSession = GradeAimAccountSession(
            localAppleUserId: userId,
            email: email,
            username: username
        )
        try KeychainTokenStore.save(accountSession.asKeychainTokens())
        session = accountSession
        syncStatus = .offline
        authErrorMessage = nil
    }

    func restoreSessionIfNeeded() async {
        guard session == nil, let tokens = KeychainTokenStore.load() else { return }
        isRestoringSession = true
        defer { isRestoringSession = false }

        if tokens.isLocalApple {
            session = GradeAimAccountSession(
                localAppleUserId: tokens.userId,
                email: tokens.email,
                username: nil
            )
            syncStatus = .offline
            return
        }

        do {
            let auth: SupabaseAuthSession
            if let expiresAt = tokens.expiresAt, expiresAt > Date().addingTimeInterval(60) {
                auth = SupabaseAuthSession(
                    accessToken: tokens.accessToken,
                    refreshToken: tokens.refreshToken,
                    expiresIn: nil,
                    user: SupabaseAuthUser(id: UUID(uuidString: tokens.userId) ?? UUID(), email: tokens.email)
                )
            } else {
                auth = try await SupabaseHTTPClient.shared.refreshSession(refreshToken: tokens.refreshToken)
                try KeychainTokenStore.save(
                    GradeAimAuthTokens(
                        accessToken: auth.accessToken,
                        refreshToken: auth.refreshToken,
                        expiresAt: auth.expiresIn.map { Date().addingTimeInterval(TimeInterval($0)) },
                        userId: auth.user.id.uuidString.lowercased(),
                        email: auth.user.email
                    )
                )
            }
            var username: String?
            if let profile = try? await SupabaseHTTPClient.shared.fetchProfile(accessToken: auth.accessToken) {
                username = profile.username
            }
            session = GradeAimAccountSession(from: auth, username: username)
        } catch {
            KeychainTokenStore.clear()
            session = nil
        }
    }

    var isCloudSession: Bool { session?.isLocalApple == false }

    func validAccessToken() async throws -> String {
        guard var current = session, !current.isLocalApple else { throw SupabaseHTTPError.notAuthenticated }
        if let expiresAt = current.expiresAt, expiresAt <= Date().addingTimeInterval(90) {
            let refreshed = try await SupabaseHTTPClient.shared.refreshSession(refreshToken: current.refreshToken)
            current = GradeAimAccountSession(from: refreshed, username: current.username)
            try KeychainTokenStore.save(current.asKeychainTokens())
            session = current
        }
        return current.accessToken
    }

    /// Ends the Apple session. Grades on this iPhone stay and are attached to the next Apple sign-in.
    func signOutKeepingGrades(appState: AppState) {
        let localSnapshot = appState.data
        DataStore.shared.save(localSnapshot)
        endSession()
        UserDefaults.standard.set(false, forKey: CloudSyncService.skipLegacyMergeKey)
        DataStore.shared.configure(userId: nil)
        DataStore.shared.save(localSnapshot)
        appState.data = localSnapshot
        appState.finishLaunchSetup()
        WidgetDataStore.update(from: appState)
    }

    private func endSession() {
        KeychainTokenStore.clear()
        session = nil
        syncStatus = .offline
        CloudSyncService.shared.prepareForAccountSwitch()
    }

    func deleteAccount(appState: AppState) async throws {
        if isCloudSession {
            do {
                let token = try await validAccessToken()
                try await SupabaseHTTPClient.shared.deleteAccountData(accessToken: token)
                try await SupabaseHTTPClient.shared.deleteAuthUser(accessToken: token)
            } catch SupabaseHTTPError.notAuthenticated {
                // The Apple login exists only on this iPhone.
            }
        }
        signOutKeepingGrades(appState: appState)
    }
}
