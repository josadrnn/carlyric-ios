import Foundation

public struct LrclibTrackResponse: Decodable, Sendable, Identifiable {
    public let id: Int
    public let trackName: String
    public let artistName: String
    public let albumName: String?
    public let duration: Double?
    public let instrumental: Bool?
    public let plainLyrics: String?
    public let syncedLyrics: String?
}

public enum LrclibError: Error, LocalizedError {
    case invalidURL
    case httpError(statusCode: Int)
    case notFound

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "Could not construct LRCLIB request URL."
        case .httpError(let code): return "LRCLIB returned HTTP \(code)."
        case .notFound: return "No lyrics found for this track."
        }
    }
}

/// Official public LRCLIB REST client (https://lrclib.net/api).
public actor LrclibClient {
    private let baseURL = URL(string: "https://lrclib.net/api")!
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func fetchExact(for track: Track) async throws -> LyricsDocument {
        var components = URLComponents(url: baseURL.appendingPathComponent("get"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "track_name", value: track.title),
            URLQueryItem(name: "artist_name", value: track.artist),
            URLQueryItem(name: "album_name", value: track.album),
            URLQueryItem(name: "duration", value: String(Int((Double(track.durationMs) / 1000.0).rounded())))
        ]
        guard let url = components?.url else { throw LrclibError.invalidURL }

        var request = URLRequest(url: url)
        request.setValue("CarLyric/1.0 (clean-room client)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw LrclibError.notFound }
        if http.statusCode == 404 { throw LrclibError.notFound }
        guard (200..<300).contains(http.statusCode) else {
            throw LrclibError.httpError(statusCode: http.statusCode)
        }

        let decoded = try JSONDecoder().decode(LrclibTrackResponse.self, from: data)
        return toDocument(decoded, trackId: track.id)
    }

    public func search(query: String) async throws -> [LrclibTrackResponse] {
        var components = URLComponents(url: baseURL.appendingPathComponent("search"), resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "q", value: query)]
        guard let url = components?.url else { throw LrclibError.invalidURL }

        var request = URLRequest(url: url)
        request.setValue("CarLyric/1.0 (clean-room client)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw LrclibError.httpError(statusCode: code)
        }
        return try JSONDecoder().decode([LrclibTrackResponse].self, from: data)
    }

    public func toDocument(_ item: LrclibTrackResponse, trackId: String) -> LyricsDocument {
        if let synced = item.syncedLyrics, !synced.isEmpty {
            return LrcParser.parse(synced, trackId: trackId, source: "lrclib")
        }
        if item.instrumental == true {
            return LyricsDocument(
                trackId: trackId,
                source: "lrclib",
                format: .syncedLine,
                lines: [LyricLine(startMs: 0, text: "♪ Instrumental ♪")]
            )
        }
        let plain = (item.plainLyrics ?? "")
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .enumerated()
            .map { idx, line in LyricLine(startMs: idx, text: line) }
        return LyricsDocument(trackId: trackId, source: "lrclib", format: .plain, lines: plain)
    }
}
