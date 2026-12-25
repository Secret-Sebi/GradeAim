import AuthenticationServices
import CryptoKit
import Foundation
import UIKit

@MainActor
final class AccountAuthService: NSObject {
    static let shared = AccountAuthService()

    private var appleSignInContinuation: CheckedContinuation<ASAuthorization, Error>?
    private var currentAppleNonce: String?
    private var activeGoogleAuthSession: ASWebAuthenticationSession?
    private var googleAuthContext: WebAuthPresentationContext?

    private override init() {
        super.init()
    }

    struct AppleSignInResult {
        let session: SupabaseAuthSession?
        let localAppleUserId: String?
        let email: String?
        /// Only provided on the first Apple authorization (name may be nil afterward).
        let suggestedDisplayName: String?
    }

    func signInWithApple() async throws -> AppleSignInResult {
        let nonce = randomNonce()
        currentAppleNonce = nonce
        let hashed = sha256(nonce)

        let provider = ASAuthorizationAppleIDProvider()
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = hashed

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self

        let authorization = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<ASAuthorization, Error>) in
            appleSignInContinuation = continuation
            controller.performRequests()
        }

        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            throw AccountAuthError.appleCredentialMissing
        }
        let displayName = Self.displayName(from: credential)

        if !GradeAimCloudConfig.isConfigured {
            return AppleSignInResult(
                session: nil,
                localAppleUserId: credential.user,
                email: credential.email,
                suggestedDisplayName: displayName
            )
        }

        guard let tokenData = credential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8) else {
            throw AccountAuthError.appleCredentialMissing
        }

        let session = try await SupabaseHTTPClient.shared.signInWithApple(idToken: idToken, nonce: nonce)
        return AppleSignInResult(
            session: session,
            localAppleUserId: nil,
            email: credential.email,
            suggestedDisplayName: displayName
        )
    }

    private static func displayName(from credential: ASAuthorizationAppleIDCredential) -> String? {
        let parts = [credential.fullName?.givenName, credential.fullName?.familyName]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !parts.isEmpty else { return nil }
        return parts.joined(separator: " ")
    }

    func signInWithGoogle(presentationAnchor: ASPresentationAnchor) async throws -> SupabaseAuthSession {
        let authURL = try SupabaseHTTPClient.shared.googleOAuthURL()
        return try await withCheckedThrowingContinuation { continuation in
            let context = WebAuthPresentationContext(anchor: presentationAnchor)
            googleAuthContext = context

            let session = ASWebAuthenticationSession(url: authURL, callbackURLScheme: GradeAimCloudConfig.oauthRedirectScheme) { [weak self] callbackURL, error in
                defer {
                    Task { @MainActor in
                        self?.activeGoogleAuthSession = nil
                        self?.googleAuthContext = nil
                    }
                }
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let callbackURL,
                      let authSession = SupabaseHTTPClient.shared.parseOAuthCallbackURL(callbackURL) else {
                    continuation.resume(throwing: AccountAuthError.oauthCallbackInvalid)
                    return
                }
                continuation.resume(returning: authSession)
            }
            session.presentationContextProvider = context
            session.prefersEphemeralWebBrowserSession = false
            activeGoogleAuthSession = session
            session.start()
        }
    }

    func signUp(email: String, password: String, username: String) async throws -> SupabaseAuthSession {
        let session = try await SupabaseHTTPClient.shared.signUp(email: email, password: password)
        try await SupabaseHTTPClient.shared.upsertProfile(username: username, accessToken: session.accessToken)
        return session
    }

    func signIn(email: String, password: String) async throws -> SupabaseAuthSession {
        try await SupabaseHTTPClient.shared.signIn(email: email, password: password)
    }

    private func randomNonce(length: Int = 32) -> String {
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remaining = length
        while remaining > 0 {
            var random: UInt8 = 0
            _ = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
            if random < charset.count {
                result.append(charset[Int(random)])
                remaining -= 1
            }
        }
        return result
    }

    private func sha256(_ input: String) -> String {
        let data = Data(input.utf8)
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
}

enum AccountAuthError: LocalizedError {
    case appleCredentialMissing
    case oauthCallbackInvalid
    case cancelled

    var errorDescription: String? {
        switch self {
        case .appleCredentialMissing: return "Apple sign-in failed"
        case .oauthCallbackInvalid: return "OAuth callback invalid"
        case .cancelled: return "Cancelled"
        }
    }
}

extension AccountAuthService: ASAuthorizationControllerDelegate {
    nonisolated func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        Task { @MainActor in
            appleSignInContinuation?.resume(returning: authorization)
            appleSignInContinuation = nil
        }
    }

    nonisolated func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        Task { @MainActor in
            if Self.isUserCancellation(error) {
                appleSignInContinuation?.resume(throwing: AccountAuthError.cancelled)
            } else {
                appleSignInContinuation?.resume(throwing: error)
            }
            appleSignInContinuation = nil
        }
    }

    private static func isUserCancellation(_ error: Error) -> Bool {
        if let authError = error as? ASAuthorizationError, authError.code == .canceled {
            return true
        }
        let nsError = error as NSError
        if nsError.domain == ASAuthorizationError.errorDomain,
           nsError.code == ASAuthorizationError.canceled.rawValue {
            return true
        }
        return false
    }
}

extension AccountAuthService: ASAuthorizationControllerPresentationContextProviding {
    nonisolated func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        MainActor.assumeIsolated {
            UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap(\.windows)
                .first { $0.isKeyWindow } ?? ASPresentationAnchor()
        }
    }
}

private final class WebAuthPresentationContext: NSObject, ASWebAuthenticationPresentationContextProviding {
    let anchor: ASPresentationAnchor

    init(anchor: ASPresentationAnchor) {
        self.anchor = anchor
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        anchor
    }
}
