import Foundation

public struct SpotifyCurrentlyPlaying: Equatable, Sendable {
    public let track: Track
    public let progressMs: Int
    public let isPlaying: Bool
    public let requestStartedAt: Double
    public let requestFinishedAt: Double
}

public enum SpotifyPlayerError: Error, LocalizedError {
    case unauthorized
    case rateLimited(retryAfterSeconds: Int)
    case httpError(statusCode: Int)

    public var errorDescription: String? {
        switch self {
        case .unauthorized: return "Spotify session expired. Please reconnect."
        case .rateLimited(let s): return "Spotify rate limited. Retrying in \(s)s."
        case .httpError(let code): return "Spotify API returned HTTP \(code)."
        }
    }
}

/// Official Spotify Web API client for `/v1/me/player/currently-playing`.
/// Honors `Retry-After` on 429 and returns request timestamps for midpoint clock anchoring.
public actor SpotifyPlayerClient {
    private let endpoint = URL(string: "https://api.spotify.com/v1/me/player/currently-playing")!
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func fetchCurrentlyPlaying(accessToken: String) async throws -> SpotifyCurrentlyPlaying? {
        var request = URLRequest(url: endpoint)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let started = ProcessInfo.processInfo.systemUptime
        let (data, response) = try await session.data(for: request)
        let finished = ProcessInfo.processInfo.systemUptime

        guard let http = response as? HTTPURLResponse else { return nil }

        switch http.statusCode {
        case 204:
            // Nothing currently playing
            return nil
        case 401:
            throw SpotifyPlayerError.unauthorized
        case 429:
            let retryAfter = Int(http.value(forHTTPHeaderField: "Retry-After") ?? "") ?? 5
            throw SpotifyPlayerError.rateLimited(retryAfterSeconds: retryAfter)
        case 200..<300:
            let decoded = try JSONDecoder().decode(CurrentlyPlayingDTO.self, from: data)
            guard let item = decoded.item else { return nil }
            let artistNames = item.artists.map(\.name).joined(separator: ", ")
            let artwork = item.album.images.first.flatMap { URL(string: $0.url) }
            let track = Track(
                provider: .spotify,
                providerTrackId: item.id,
                title: item.name,
                artist: artistNames,
                album: item.album.name,
                durationMs: item.duration_ms,
                artworkURL: artwork
            )
            return SpotifyCurrentlyPlaying(
                track: track,
                progressMs: decoded.progress_ms ?? 0,
                isPlaying: decoded.is_playing,
                requestStartedAt: started,
                requestFinishedAt: finished
            )
        default:
            throw SpotifyPlayerError.httpError(statusCode: http.statusCode)
        }
    }

    private struct CurrentlyPlayingDTO: Decodable {
        let is_playing: Bool
        let progress_ms: Int?
        let item: TrackDTO?
    }

    private struct TrackDTO: Decodable {
        let id: String
        let name: String
        let duration_ms: Int
        let artists: [ArtistDTO]
        let album: AlbumDTO
    }

    private struct ArtistDTO: Decodable {
        let name: String
    }

    private struct AlbumDTO: Decodable {
        let name: String
        let images: [ImageDTO]
    }

    private struct ImageDTO: Decodable {
        let url: String
    }
}
