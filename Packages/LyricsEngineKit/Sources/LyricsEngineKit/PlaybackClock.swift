import Foundation

/// Anchors playback position samples to the midpoint of an API request on a
/// monotonic clock, then interpolates locally between polls to minimize drift.
public struct PlaybackClock: Sendable {
    public private(set) var trackId: String?
    public private(set) var isPlaying: Bool = false
    private var anchorPositionMs: Double = 0
    private var anchorMonotonicSeconds: Double = 0
    private var bestPrecisionWindowSeconds: Double = .infinity
    private var lastSampleMonotonicSeconds: Double = 0

    public init() {}

    /// Records a playback sample obtained between `requestStartedAt` and
    /// `requestFinishedAt` (in monotonic seconds).
    public mutating func recordSample(
        trackId: String,
        positionMs: Int,
        isPlaying: Bool,
        requestStartedAt: Double,
        requestFinishedAt: Double
    ) {
        let roundTrip = max(0, requestFinishedAt - requestStartedAt)
        let midpoint = requestStartedAt + roundTrip / 2.0

        // Reset precision window on track switch or pause/resume change.
        let isNewContext = (trackId != self.trackId) || (isPlaying != self.isPlaying)
        let windowExpired = (midpoint - lastSampleMonotonicSeconds) > 20.0

        if isNewContext || windowExpired || roundTrip <= bestPrecisionWindowSeconds {
            self.trackId = trackId
            self.isPlaying = isPlaying
            self.anchorPositionMs = Double(max(0, positionMs))
            self.anchorMonotonicSeconds = midpoint
            self.bestPrecisionWindowSeconds = roundTrip
            self.lastSampleMonotonicSeconds = midpoint
        }
    }

    /// Returns the estimated playback position in milliseconds at `nowMonotonic`,
    /// applying optional per-track sync offset and CarPlay Bluetooth audio delay.
    public func currentPositionMs(
        nowMonotonic: Double,
        syncOffsetMs: Int = 0,
        carPlayDelayMs: Int = 0
    ) -> Int {
        guard trackId != nil else { return 0 }
        let elapsedMs = isPlaying ? max(0, (nowMonotonic - anchorMonotonicSeconds) * 1000.0) : 0
        let adjusted = anchorPositionMs + elapsedMs + Double(syncOffsetMs) - Double(carPlayDelayMs)
        return max(0, Int(adjusted.rounded()))
    }

    public mutating func reset() {
        trackId = nil
        isPlaying = false
        anchorPositionMs = 0
        anchorMonotonicSeconds = 0
        bestPrecisionWindowSeconds = .infinity
        lastSampleMonotonicSeconds = 0
    }
}
