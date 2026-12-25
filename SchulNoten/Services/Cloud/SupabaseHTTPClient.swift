import Foundation

private func parseGradeAimServerDate(_ value: String) -> Date? {
    let withFraction = ISO8601DateFormatter()
    withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let date = withFraction.date(from: value) { return date }
    let plain = ISO8601DateFormatter()
    plain.formatOptions = [.withInternetDateTime]
    if let date = plain.date(from: value) { return date }
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    for format in ["yyyy-MM-dd'T'HH:mm:ss.SSSSSSXXXXX", "yyyy-MM-dd'T'HH:mm:ssXXXXX", "yyyy-MM-dd HH:mm:ss.SSSSSSXXXXX", "yyyy-MM-dd HH:mm:ssXXXXX"] {
        formatter.dateFormat = format
        if let date = formatter.date(from: value) { return date }
    }
    return nil
}

struct GradeAimUserProfileRow: Codable {
    let userId: UUID
    var username: String?

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case username
    }
}

struct GradeAimSnapshotRow: Codable {
    let userId: UUID
    var revision: Int64
    var payload: AppData
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case revision
        case payload
        case updatedAt = "updated_at"
    }
}

struct SupabaseAuthSession: Codable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Int?
    let user: SupabaseAuthUser

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case user
    }
}

struct SupabaseAuthUser: Codable {
    let id: UUID
    let email: String?
}

enum SupabaseHTTPError: LocalizedError {
    case notConfigured
    case invalidResponse
    case httpStatus(Int, String?)
    case revisionConflict
    case notAuthenticated

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Supabase is not configured"
        case .invalidResponse: return "Invalid server response"
        case .httpStatus(let code, let body): return "HTTP \(code): \(body ?? "")"
        case .revisionConflict: return "revision_conflict"
        case .notAuthenticated: return "not_authenticated"
        }
    }
}

final class SupabaseHTTPClient {
    static let shared = SupabaseHTTPClient()

    private let jsonEncoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    private let jsonDecoder: JSONDecoder

    private init() {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            if let date = parseGradeAimServerDate(value) {
                return date
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unrecognized date: \(value)"
            )
        }
        jsonDecoder = decoder
    }

    // MARK: - Auth

    func signUp(email: String, password: String) async throws -> SupabaseAuthSession {
        let body: [String: Any] = ["email": email, "password": password]
        return try await postAuth(path: "signup", body: body)
    }

    func signIn(email: String, password: String) async throws -> SupabaseAuthSession {
        let body: [String: String] = ["email": email, "password": password]
        return try await postAuthToken(grantType: "password", body: body)
    }

    func signInWithApple(idToken: String, nonce: String?) async throws -> SupabaseAuthSession {
        var body: [String: String] = ["provider": "apple", "id_token": idToken]
        if let nonce { body["nonce"] = nonce }
        return try await postAuthToken(grantType: "id_token", body: body)
    }

    func refreshSession(refreshToken: String) async throws -> SupabaseAuthSession {
        let body = ["refresh_token": refreshToken]
        return try await postAuthToken(grantType: "refresh_token", body: body)
    }

    func deleteAuthUser(accessToken: String) async throws {
        _ = try await request(
            method: "DELETE",
            path: "/auth/v1/user",
            accessToken: accessToken,
            body: Optional<Data>.none
        )
    }

    func googleOAuthURL() throws -> URL {
        guard let base = GradeAimCloudConfig.supabaseURL,
              let anonKey = GradeAimCloudConfig.anonKey else {
            throw SupabaseHTTPError.notConfigured
        }
        var components = URLComponents(url: base.appendingPathComponent("auth/v1/authorize"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "provider", value: "google"),
            URLQueryItem(name: "redirect_to", value: GradeAimCloudConfig.oauthRedirectURL),
            URLQueryItem(name: "apikey", value: anonKey)
        ]
        guard let url = components.url else { throw SupabaseHTTPError.invalidResponse }
        return url
    }

    func parseOAuthCallbackURL(_ url: URL) -> SupabaseAuthSession? {
        let fragment = url.fragment ?? ""
        let query = url.query ?? ""
        let params = parseParams(from: fragment.isEmpty ? query : fragment)
        guard let access = params["access_token"], let refresh = params["refresh_token"] else {
            return nil
        }
        let expiresIn = params["expires_in"].flatMap { Int($0) }
        guard let userIdString = params["user_id"] ?? jwtSubject(from: access),
              let userId = UUID(uuidString: userIdString) else {
            return nil
        }
        return SupabaseAuthSession(
            accessToken: access,
            refreshToken: refresh,
            expiresIn: expiresIn,
            user: SupabaseAuthUser(id: userId, email: params["email"])
        )
    }

    // MARK: - Profiles

    func upsertProfile(username: String, accessToken: String) async throws {
        let row = ["user_id": jwtSubject(from: accessToken) ?? "", "username": username] as [String: String]
        let body = try JSONSerialization.data(withJSONObject: [row])
        _ = try await request(
            method: "POST",
            path: "/rest/v1/gradeaim_profiles",
            accessToken: accessToken,
            body: body,
            extraHeaders: ["Prefer": "resolution=merge-duplicates,return=minimal"]
        )
    }

    /// Ensures a `gradeaim_profiles` row exists for the signed-in user (idempotent).
    func ensureProfileExists(accessToken: String, preferredUsername: String?) async throws {
        if try await fetchProfile(accessToken: accessToken) != nil { return }
        let fallbackId = jwtSubject(from: accessToken) ?? UUID().uuidString
        let username = sanitizeUsername(preferredUsername)
            ?? "user-\(String(fallbackId.prefix(8)).lowercased())"
        try await upsertProfile(username: username, accessToken: accessToken)
    }

    private func sanitizeUsername(_ raw: String?) -> String? {
        guard var value = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }
        value = value
            .lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        guard value.count >= 2 else { return nil }
        return String(value.prefix(32))
    }

    func fetchProfile(accessToken: String) async throws -> GradeAimUserProfileRow? {
        let data = try await request(
            method: "GET",
            path: "/rest/v1/gradeaim_profiles?select=user_id,username&limit=1",
            accessToken: accessToken,
            body: Optional<Data>.none
        )
        let rows = try jsonDecoder.decode([GradeAimUserProfileRow].self, from: data)
        return rows.first
    }

    // MARK: - Snapshots

    func fetchSnapshot(accessToken: String) async throws -> GradeAimSnapshotRow? {
        let data = try await request(
            method: "GET",
            path: "/rest/v1/gradeaim_snapshots?select=user_id,revision,payload,updated_at&limit=1",
            accessToken: accessToken,
            body: Optional<Data>.none
        )
        let rows = try jsonDecoder.decode([GradeAimSnapshotRow].self, from: data)
        return rows.first
    }

    func pushSnapshot(expectedRevision: Int64, payload: AppData, accessToken: String) async throws -> GradeAimSnapshotRow {
        let payloadData = try jsonEncoder.encode(payload)
        let payloadObject = try JSONSerialization.jsonObject(with: payloadData)
        let rpcBody: [String: Any] = [
            "p_expected_revision": expectedRevision,
            "p_payload": payloadObject
        ]
        let body = try JSONSerialization.data(withJSONObject: rpcBody)
        let data = try await request(
            method: "POST",
            path: "/rest/v1/rpc/push_gradeaim_snapshot",
            accessToken: accessToken,
            body: body,
            extraHeaders: ["Prefer": "return=representation"]
        )
        if let rows = try? jsonDecoder.decode([GradeAimSnapshotRow].self, from: data), let first = rows.first {
            return first
        }
        return try jsonDecoder.decode(GradeAimSnapshotRow.self, from: data)
    }

    func deleteAccountData(accessToken: String) async throws {
        _ = try await request(
            method: "POST",
            path: "/rest/v1/rpc/delete_gradeaim_account_data",
            accessToken: accessToken,
            body: Data("{}".utf8)
        )
    }

    // MARK: - Private

    private func postAuth(path: String, body: [String: Any]) async throws -> SupabaseAuthSession {
        let data = try JSONSerialization.data(withJSONObject: body)
        let responseData = try await request(
            method: "POST",
            path: "/auth/v1/\(path)",
            accessToken: nil,
            body: data
        )
        return try decodeAuthSession(from: responseData)
    }

    private func postAuthToken(grantType: String, body: [String: String]) async throws -> SupabaseAuthSession {
        let data = try JSONSerialization.data(withJSONObject: body)
        let responseData = try await request(
            method: "POST",
            path: "/auth/v1/token?grant_type=\(grantType)",
            accessToken: nil,
            body: data
        )
        return try decodeAuthSession(from: responseData)
    }

    private func decodeAuthSession(from data: Data) throws -> SupabaseAuthSession {
        if let session = try? jsonDecoder.decode(SupabaseAuthSession.self, from: data) {
            return session
        }
        struct SignUpWrapper: Codable {
            let session: SupabaseAuthSession?
        }
        if let wrapped = try? jsonDecoder.decode(SignUpWrapper.self, from: data), let session = wrapped.session {
            return session
        }
        throw SupabaseHTTPError.invalidResponse
    }

    private func request(
        method: String,
        path: String,
        accessToken: String?,
        body: Data?,
        extraHeaders: [String: String] = [:]
    ) async throws -> Data {
        guard let base = GradeAimCloudConfig.supabaseURL,
              let anonKey = GradeAimCloudConfig.anonKey else {
            throw SupabaseHTTPError.notConfigured
        }
        let url = Self.endpointURL(base: base, path: path)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(accessToken ?? anonKey)", forHTTPHeaderField: "Authorization")
        for (key, value) in extraHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SupabaseHTTPError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8)
            if text?.contains("revision_conflict") == true {
                throw SupabaseHTTPError.revisionConflict
            }
            throw SupabaseHTTPError.httpStatus(http.statusCode, text)
        }
        return data
    }

    private static func endpointURL(base: URL, path: String) -> URL {
        if path.hasPrefix("http"), let absolute = URL(string: path) {
            return absolute
        }
        let root = base.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let suffix = path.hasPrefix("/") ? path : "/" + path
        return URL(string: root + suffix) ?? base
    }

    private func parseParams(from raw: String) -> [String: String] {
        var result: [String: String] = [:]
        for pair in raw.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            let key = parts[0].removingPercentEncoding ?? parts[0]
            let value = parts[1].removingPercentEncoding ?? parts[1]
            result[key] = value
        }
        return result
    }

    private func jwtSubject(from token: String) -> String? {
        let segments = token.split(separator: ".")
        guard segments.count >= 2 else { return nil }
        var base64 = String(segments[1])
        let remainder = base64.count % 4
        if remainder > 0 { base64 += String(repeating: "=", count: 4 - remainder) }
        guard let data = Data(base64Encoded: base64),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return json["sub"] as? String
    }
}
