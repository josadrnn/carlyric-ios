import Foundation
import Combine
import LyricsEngineKit

@MainActor
final class LyricsStore: ObservableObject {
    @Published var currentTrack: Track?
    @Published var lyrics: LyricsDocument?
    @Published var isPlaying = false
    @Published var positionMs = 0
    @Published var activeLineIndex: Int?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var liveActivityActive = false

    @Published var appearance: AppearanceConfig = .default
    @Published var trackOverride = TrackOverride(trackId: "")
    @Published var activeProvider: MusicProvider = .appleMusic
    @Published var diagnostics: [String] = []

    private var clock = PlaybackClock()
    private let lrclib = LrclibClient()
    private var fetchGeneration = 0
    private var timer: Timer?

    init() {
        loadDemoTrack()
    }

    func loadDemoTrack() {
        let track = Track(
            provider: .local,
            providerTrackId: "demo-night-cruise",
            title: "Midnight Highway (Demo)",
            artist: "CarLyric Studio",
            album: "Night Drive Sessions",
            durationMs: 42_000
        )
        let lrc = """
        [00:00.00]♪ Engines humming down the open road
        [00:05.00]City lights fade softly in the glass
        [00:10.00]Every mile feels lighter than before
        [00:15.50]Watching amber shadows drifting past
        [00:21.00]Turn the volume up and let it roll
        [00:26.50]Lyrics glowing steady on the dash
        [00:32.00]Green lights waiting right around the bend
        [00:37.50]♪ Cruise until the quiet morning comes
        """
        self.currentTrack = track
        self.lyrics = LrcParser.parse(lrc, trackId: track.id, source: "local_lrc")
        self.trackOverride = TrackOverride(trackId: track.id)
        let now = ProcessInfo.processInfo.systemUptime
        self.clock.recordSample(
            trackId: track.id,
            positionMs: 0,
            isPlaying: false,
            requestStartedAt: now,
            requestFinishedAt: now
        )
        log("Loaded built-in demo track (no API key required)")
        startTickLoop()
    }

    func togglePlayPause() {
        guard let track = currentTrack else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let currentPos = clock.currentPositionMs(nowMonotonic: now)
        isPlaying.toggle()
        clock.recordSample(
            trackId: track.id,
            positionMs: currentPos,
            isPlaying: isPlaying,
            requestStartedAt: now,
            requestFinishedAt: now
        )
        log(isPlaying ? "Playback resumed" : "Playback paused")
    }

    func seek(to ms: Int) {
        guard let track = currentTrack else { return }
        let clamped = min(max(0, ms), track.durationMs)
        let now = ProcessInfo.processInfo.systemUptime
        clock.recordSample(
            trackId: track.id,
            positionMs: clamped,
            isPlaying: isPlaying,
            requestStartedAt: now,
            requestFinishedAt: now
        )
        updatePosition()
    }

    func fetchLyricsForCurrentTrack() async {
        guard let track = currentTrack else { return }
        fetchGeneration += 1
        let gen = fetchGeneration
        isLoading = true
        errorMessage = nil

        do {
            let doc = try await lrclib.fetchExact(for: track)
            guard gen == fetchGeneration else { return } // drop stale response on rapid skip
            self.lyrics = doc
            log("Fetched synced lyrics from LRCLIB (\(doc.lines.count) lines)")
        } catch {
            guard gen == fetchGeneration else { return }
            self.errorMessage = error.localizedDescription
            log("LRCLIB error: \(error.localizedDescription)")
        }
        isLoading = false
    }

    func toggleLiveActivity() {
        liveActivityActive.toggle()
        log(liveActivityActive ? "Live Activity started (CarPlay & Lock Screen)" : "Live Activity stopped")
    }

    func snapshotForSurface() -> LyricsSnapshot {
        let lines = lyrics?.lines ?? []
        let current = activeLineIndex.flatMap { idx in lines.indices.contains(idx) ? lines[idx].text : nil } ?? "Play music to start lyrics"
        let next = activeLineIndex.flatMap { idx in lines.indices.contains(idx + 1) ? lines[idx + 1].text : nil } ?? ""
        let duration = max(1, currentTrack?.durationMs ?? 1)
        return LyricsSnapshot(
            trackTitle: currentTrack?.title ?? "CarLyric",
            artistName: currentTrack?.artist ?? "Ready",
            currentLine: current,
            nextLine: next,
            progress: Double(positionMs) / Double(duration),
            isPlaying: isPlaying
        )
    }

    private func startTickLoop() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.updatePosition() }
        }
    }

    private func updatePosition() {
        let now = ProcessInfo.processInfo.systemUptime
        let delay = trackOverride.carPlayDelayMs ?? appearance.globalCarPlayDelayMs
        let est = clock.currentPositionMs(
            nowMonotonic: now,
            syncOffsetMs: trackOverride.syncOffsetMs,
            carPlayDelayMs: delay
        )
        positionMs = est
        activeLineIndex = lyrics?.activeLineIndex(at: est)
        if let duration = currentTrack?.durationMs, isPlaying, est >= duration {
            isPlaying = false
            seek(to: 0)
        }
    }

    private func log(_ msg: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        diagnostics.insert("[\(formatter.string(from: .now))] \(msg)", at: 0)
        if diagnostics.count > 100 { diagnostics.removeLast() }
    }
}
