import AuthenticationServices
import SwiftUI
import UIKit

struct AccountAuthView: View {
    @Environment(AppState.self) private var appState
    @Environment(AccountManager.self) private var accountManager
    @Environment(CloudSyncService.self) private var cloudSync
    @Environment(\.dismiss) private var dismiss

    @State private var mode: AuthMode = .signIn
    @State private var email = ""
    @State private var password = ""
    @State private var username = ""
    @State private var isBusy = false
    @State private var errorMessage: String?

    private enum AuthMode: String, CaseIterable, Identifiable {
        case signIn
        case signUp

        var id: String { rawValue }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerCard
                providerButtons
                emailForm
                    .opacity(GradeAimCloudConfig.isConfigured ? 1 : 0.45)
                    .allowsHitTesting(GradeAimCloudConfig.isConfigured && !isBusy)
            }
            .padding(12)
        }
        .background(AppTheme.screenBackground)
        .alert(errorMessage ?? "", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button(appState.loc("common.ok"), role: .cancel) {}
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(appState.loc("account.title"))
                .font(.title2.bold())
                .foregroundStyle(AppTheme.primaryText)
            Text(appState.loc("account.subtitle"))
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .darkCard()
    }

    private var providerButtons: some View {
        VStack(spacing: 10) {
            SignInWithAppleButtonView(
                mode: mode == .signIn ? .signIn : .signUp,
                isEnabled: !isBusy
            ) {
                Task { await signInWithApple() }
            }
            .frame(height: 50)
            .accessibilityLabel(
                mode == .signIn ? appState.loc("account.signInApple") : appState.loc("account.signUpApple")
            )

            Button {
                Task { await signInWithGoogle() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "globe")
                    Text(appState.loc("account.google"))
                }
                .font(.headline)
                .foregroundStyle(AppTheme.primaryText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.white.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .disabled(isBusy)
        }
        .darkCard()
    }

    private var emailForm: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("", selection: $mode) {
                Text(appState.loc("account.signIn")).tag(AuthMode.signIn)
                Text(appState.loc("account.signUp")).tag(AuthMode.signUp)
            }
            .pickerStyle(.segmented)

            TextField(appState.loc("account.email"), text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .autocapitalization(.none)
                .padding(12)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            SecureField(appState.loc("account.password"), text: $password)
                .textContentType(mode == .signUp ? .newPassword : .password)
                .padding(12)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            if mode == .signUp {
                TextField(appState.loc("account.username"), text: $username)
                    .textContentType(.username)
                    .autocapitalization(.none)
                    .padding(12)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            Button {
                Task { await submitEmail() }
            } label: {
                Group {
                    if isBusy {
                        ProgressView().tint(.white)
                    } else {
                        Text(mode == .signIn ? appState.loc("account.signIn") : appState.loc("account.signUp"))
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.accent)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .disabled(isBusy || !canSubmitEmail)
        }
        .darkCard()
    }

    private var canSubmitEmail: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty
            && password.count >= 6
            && (mode == .signIn || !username.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    private func signInWithApple() async {
        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await AccountAuthService.shared.signInWithApple()
            try await AccountSignInFlow.finishApple(
                result,
                accountManager: accountManager,
                cloudSync: cloudSync,
                appState: appState
            )
            dismiss()
        } catch {
            presentAuthError(error)
        }
    }

    private func signInWithGoogle() async {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = scene.windows.first(where: \.isKeyWindow) else {
            errorMessage = appState.loc("account.authFailed")
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let session = try await AccountAuthService.shared.signInWithGoogle(presentationAnchor: window)
            try await completeSignIn(session, username: nil)
        } catch {
            presentAuthError(error)
        }
    }

    private func submitEmail() async {
        isBusy = true
        defer { isBusy = false }
        do {
            let session: SupabaseAuthSession
            let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
            if mode == .signUp {
                session = try await AccountAuthService.shared.signUp(
                    email: email.trimmingCharacters(in: .whitespaces),
                    password: password,
                    username: name
                )
                try await completeSignIn(session, username: name)
            } else {
                session = try await AccountAuthService.shared.signIn(
                    email: email.trimmingCharacters(in: .whitespaces),
                    password: password
                )
                try await completeSignIn(session, username: nil)
            }
        } catch {
            presentAuthError(error)
        }
    }

    private func presentAuthError(_ error: Error) {
        if let authError = error as? AccountAuthError, case .cancelled = authError {
            return
        }
        if let httpError = error as? SupabaseHTTPError, case .notConfigured = httpError {
            errorMessage = appState.loc("account.setupRequiredMessage")
            return
        }
        if let httpError = error as? SupabaseHTTPError, case .httpStatus(let code, let body) = httpError {
            if body?.localizedCaseInsensitiveContains("already registered") == true {
                errorMessage = appState.loc("account.errorAlreadyRegistered")
                return
            }
            if code == 422 {
                errorMessage = appState.loc("account.authFailed")
                return
            }
        }
        errorMessage = appState.loc("account.authFailed")
    }

    private func completeSignIn(
        _ session: SupabaseAuthSession,
        username: String?,
        appleDisplayName: String? = nil
    ) async throws {
        try await AccountSignInFlow.finish(
            session,
            username: username,
            appleDisplayName: appleDisplayName,
            accountManager: accountManager,
            cloudSync: cloudSync,
            appState: appState
        )
        dismiss()
    }
}

@MainActor
enum AccountSignInFlow {
    static func finishApple(
        _ result: AccountAuthService.AppleSignInResult,
        accountManager: AccountManager,
        cloudSync: CloudSyncService,
        appState: AppState
    ) async throws {
        if let session = result.session {
            try await finish(
                session,
                appleDisplayName: result.suggestedDisplayName,
                accountManager: accountManager,
                cloudSync: cloudSync,
                appState: appState
            )
            return
        }
        guard let userId = result.localAppleUserId else {
            throw AccountAuthError.appleCredentialMissing
        }
        try accountManager.applyLocalAppleSession(
            userId: userId,
            email: result.email,
            username: result.suggestedDisplayName
        )
        cloudSync.bind(appState: appState)
    }

    /// Saves the session, then merges this device's existing grades into the account.
    static func finish(
        _ session: SupabaseAuthSession,
        username: String? = nil,
        appleDisplayName: String? = nil,
        accountManager: AccountManager,
        cloudSync: CloudSyncService,
        appState: AppState
    ) async throws {
        try accountManager.applySession(session, username: username)
        let token = try await accountManager.validAccessToken()
        try await SupabaseHTTPClient.shared.ensureProfileExists(
            accessToken: token,
            preferredUsername: username ?? appleDisplayName
        )
        if let profile = try? await SupabaseHTTPClient.shared.fetchProfile(accessToken: token) {
            try accountManager.applySession(session, username: profile.username)
        }
        cloudSync.bind(appState: appState)
        try await cloudSync.bootstrapAfterLogin()
    }

    static func message(for error: Error, loc: (String) -> String) -> String? {
        if let authError = error as? AccountAuthError, case .cancelled = authError {
            return nil
        }
        if let httpError = error as? SupabaseHTTPError, case .notConfigured = httpError {
            return loc("account.setupRequiredMessage")
        }
        if let httpError = error as? SupabaseHTTPError, case .httpStatus(let code, let body) = httpError {
            if body?.localizedCaseInsensitiveContains("already registered") == true {
                return loc("account.errorAlreadyRegistered")
            }
            let detail = body?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let short = detail.count > 160 ? String(detail.prefix(160)) : detail
            if short.isEmpty {
                return loc("account.authFailed")
            }
            return "\(loc("account.authFailed")) (\(code)) \(short)"
        }
        return loc("account.authFailed")
    }
}
