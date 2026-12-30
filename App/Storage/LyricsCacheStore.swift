import Foundation
import LyricsEngineKit

/// Persists fetched lyrics locally for offline/tunnel playback and mirrors
/// the latest `LyricsSnapshot` into the App Group container for WidgetKit / CarPlay.
final class LyricsCacheStore {
    static let appGroupId = "group.com.carlyric.shared"
    private static let snapshotKey = "latest_lyrics_snapshot"

    private let cacheDirectory: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init() {
        let base = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupId)
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        self.cacheDirectory = base.appendingPathComponent("LyricsCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    func save(_ document: LyricsDocument) {
        let url = fileURL(for: document.trackId)
        guard let data = try? encoder.encode(document) else { return }
        try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    func load(trackId: String) -> LyricsDocument? {
        let url = fileURL(for: trackId)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(LyricsDocument.self, from: data)
    }

    func clearAll() {
        try? FileManager.default.removeItem(at: cacheDirectory)
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    /// Writes lightweight snapshot for WidgetKit `.systemSmall` CarPlay widget.
    func writeSnapshot(_ snapshot: LyricsSnapshot) {
        guard let defaults = UserDefaults(suiteName: Self.appGroupId),
              let data = try? encoder.encode(snapshot) else { return }
        defaults.set(data, forKey: Self.snapshotKey)
    }

    static func readSnapshot() -> LyricsSnapshot? {
        guard let defaults = UserDefaults(suiteName: appGroupId),
              let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(LyricsSnapshot.self, from: data)
    }

    private func fileURL(for trackId: String) -> URL {
        let safeName = trackId
            .replacingOccurrences(of: ":", with: "_")
            .replacingOccurrences(of: "/", with: "_")
        return cacheDirectory.appendingPathComponent("\(safeName).json")
    }
}
