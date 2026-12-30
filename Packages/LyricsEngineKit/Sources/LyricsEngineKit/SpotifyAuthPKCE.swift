import Foundation
import CryptoKit
import Security

public struct SpotifyTokens: Codable, Equatable, Sendable {
    public let accessToken: String
    public let refreshToken: String?
    public let expiresAt: Date

    public init(accessToken: String, refreshToken: String?, expiresAt: Date) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
    }

    public var isExpired: Bool {
        // Refresh 60 seconds early to avoid mid-request 401s.
        Date.now.addingTimeInterval(60) >= expiresAt
    }
}

/// Official Spotify OAuth 2.0 Authorization Code Flow with PKCE.
/// Note: No client secret is embedded in the iOS app.
public enum SpotifyAuthPKCE {
    public static let authorizeEndpoint = URL(string: "https://accounts.spotify.com/authorize")!
    public static let tokenEndpoint = URL(string: "https://accounts.spotify.com/api/token")!
    public static let defaultScopes = "user-read-currently-playing user-read-playback-state"

    public static func generateCodeVerifier(length: Int = 64) -> String {
        let chars = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        var bytes = [UInt8](repeating: 0, count: length)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return String(bytes.map { chars[Int($0) % chars.count] })
    }

    public static func codeChallenge(for verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return Data(digest)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    public static func buildAuthorizeURL(
        clientId: String,
        redirectURI: String,
        codeChallenge: String,
        state: String = UUID().uuidString,
        scopes: String = defaultScopes
    ) -> URL? {
        var components = URLComponents(url: authorizeEndpoint, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: codeChallenge),
            URLQueryItem(name: "scope", value: scopes),
            URLQueryItem(name: "state", value: state)
        ]
        return components?.url
    }

    public static func exchangeCode(
        code: String,
        codeVerifier: String,
        clientId: String,
        redirectURI: String,
        session: URLSession = .shared
    ) async throws -> SpotifyTokens {
        var request = URLRequest(url: tokenEndpoint)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let body = [
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": redirectURI,
            "client_id": clientId,
            "code_verifier": codeVerifier
        ]
        request.httpBody = formEncode(body)
        return try await performTokenRequest(request, fallbackRefresh: nil, session: session)
    }

    public static func refreshAccessToken(
        refreshToken: String,
        clientId: String,
        session: URLSession = .shared
    ) async throws -> SpotifyTokens {
        var request = URLRequest(url: tokenEndpoint)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let body = [
            "grant_type": "refresh_token",
            "refresh_token": refreshToken,
            "client_id": clientId
        ]
        request.httpBody = formEncode(body)
        return try await performTokenRequest(request, fallbackRefresh: refreshToken, session: session)
    }

    private struct TokenResponse: Decodable {
        let access_token: String
        let expires_in: Int
        let refresh_token: String?
    }

    private static func performTokenRequest(
        _ request: URLRequest,
        fallbackRefresh: String?,
        session: URLSession
    ) async throws -> SpotifyTokens {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw SpotifyPlayerError.httpError(statusCode: code)
        }
        let decoded = try JSONDecoder().decode(TokenResponse.self, from: data)
        return SpotifyTokens(
            accessToken: decoded.access_token,
            refreshToken: decoded.refresh_token ?? fallbackRefresh,
            expiresAt: Date.now.addingTimeInterval(TimeInterval(decoded.expires_in))
        )
    }

    private static func formEncode(_ params: [String: String]) -> Data? {
        var comps = URLComponents()
        comps.queryItems = params.map { URLQueryItem(name: $0.key, value: $0.value) }
        return comps.percentEncodedQuery?.data(using: .utf8)
    }
}
