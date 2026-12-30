import Foundation

public enum MusicProvider: String, Codable, Sendable, CaseIterable {
    case appleMusic = "apple_music"
    case spotify = "spotify"
    case local = "local"

    public var displayName: String {
        switch self {
        case .appleMusic: return "Apple Music"
        case .spotify: return "Spotify (Personal Tier)"
        case .local: return "Demo / Local LRC"
        }
    }
}

public struct Track: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let provider: MusicProvider
    public let providerTrackId: String
    public let title: String
    public let artist: String
    public let album: String
    public let durationMs: Int
    public let artworkURL: URL?

    public init(
        provider: MusicProvider,
        providerTrackId: String,
        title: String,
        artist: String,
        album: String = "",
        durationMs: Int,
        artworkURL: URL? = nil
    ) {
        self.id = "\(provider.rawValue):\(providerTrackId)"
        self.provider = provider
        self.providerTrackId = providerTrackId
        self.title = title
        self.artist = artist
        self.album = album
        self.durationMs = max(0, durationMs)
        self.artworkURL = artworkURL
    }
}

public struct LyricWord: Codable, Equatable, Sendable {
    public let startMs: Int
    public let text: String

    public init(startMs: Int, text: String) {
        self.startMs = startMs
        self.text = text
    }
}

public struct LyricLine: Codable, Equatable, Sendable, Identifiable {
    public var id: Int { startMs }
    public let startMs: Int
    public let endMs: Int?
    public let text: String
    public let words: [LyricWord]?

    public init(startMs: Int, endMs: Int? = nil, text: String, words: [LyricWord]? = nil) {
        self.startMs = startMs
        self.endMs = endMs
        self.text = text
        self.words = words
    }
}

public enum LyricsFormat: String, Codable, Sendable {
    case syncedWord = "synced_word"
    case syncedLine = "synced_line"
    case plain = "plain"
}

public struct LyricsDocument: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let trackId: String
    public let source: String
    public let format: LyricsFormat
    public let lines: [LyricLine]
    public let fetchedAt: Date

    public init(
        id: String = UUID().uuidString,
        trackId: String,
        source: String,
        format: LyricsFormat,
        lines: [LyricLine],
        fetchedAt: Date = .now
    ) {
        self.id = id
        self.trackId = trackId
        self.source = source
        self.format = format
        self.lines = lines
        self.fetchedAt = fetchedAt
    }

    public func activeLineIndex(at positionMs: Int) -> Int? {
        guard format != .plain, !lines.isEmpty else { return nil }
        var low = 0
        var high = lines.count - 1
        var match: Int? = nil
        while low <= high {
            let mid = (low + high) / 2
            if lines[mid].startMs <= positionMs {
                match = mid
                low = mid + 1
            } else {
                high = mid - 1
            }
        }
        return match
    }
}

public struct TrackOverride: Codable, Equatable, Sendable {
    public var trackId: String
    public var preferredLyricsId: String?
    public var syncOffsetMs: Int
    public var carPlayDelayMs: Int?

    public init(
        trackId: String,
        preferredLyricsId: String? = nil,
        syncOffsetMs: Int = 0,
        carPlayDelayMs: Int? = nil
    ) {
        self.trackId = trackId
        self.preferredLyricsId = preferredLyricsId
        self.syncOffsetMs = min(max(syncOffsetMs, -15_000), 15_000)
        self.carPlayDelayMs = carPlayDelayMs.map { min(max($0, -5_000), 5_000) }
    }
}

public struct AppearanceConfig: Codable, Equatable, Sendable {
    public var themeId: String
    public var accentColorHex: String
    public var fontScale: Double
    public var wordByWordEnabled: Bool
    public var showOnLockScreen: Bool
    public var showOnDynamicIsland: Bool
    public var showOnCarPlay: Bool
    public var globalCarPlayDelayMs: Int

    public static let `default` = AppearanceConfig(
        themeId: "midnight",
        accentColorHex: "#38bdf8",
        fontScale: 1.0,
        wordByWordEnabled: true,
        showOnLockScreen: true,
        showOnDynamicIsland: true,
        showOnCarPlay: true,
        globalCarPlayDelayMs: 0
    )

    public init(
        themeId: String,
        accentColorHex: String,
        fontScale: Double,
        wordByWordEnabled: Bool,
        showOnLockScreen: Bool,
        showOnDynamicIsland: Bool,
        showOnCarPlay: Bool,
        globalCarPlayDelayMs: Int
    ) {
        self.themeId = themeId
        self.accentColorHex = accentColorHex
        self.fontScale = fontScale
        self.wordByWordEnabled = wordByWordEnabled
        self.showOnLockScreen = showOnLockScreen
        self.showOnDynamicIsland = showOnDynamicIsland
        self.showOnCarPlay = showOnCarPlay
        self.globalCarPlayDelayMs = globalCarPlayDelayMs
    }
}

/// Shared snapshot written to the App Group container for WidgetKit & Live Activities.
public struct LyricsSnapshot: Codable, Equatable, Sendable {
    public let trackTitle: String
    public let artistName: String
    public let currentLine: String
    public let nextLine: String
    public let progress: Double
    public let isPlaying: Bool
    public let updatedAt: Date

    public init(
        trackTitle: String,
        artistName: String,
        currentLine: String,
        nextLine: String,
        progress: Double,
        isPlaying: Bool,
        updatedAt: Date = .now
    ) {
        self.trackTitle = trackTitle
        self.artistName = artistName
        self.currentLine = currentLine
        self.nextLine = nextLine
        self.progress = min(max(progress, 0), 1)
        self.isPlaying = isPlaying
        self.updatedAt = updatedAt
    }
}
