import XCTest
@testable import LyricsEngineKit

final class LyricsEngineTests: XCTestCase {
    func testStandardLrcParsing() {
        let sample = """
        [00:05.00] First line
        [00:12.50] Second line
        [00:20.00] Third line
        """
        let doc = LrcParser.parse(sample, trackId: "local:1")
        XCTAssertEqual(doc.format, .syncedLine)
        XCTAssertEqual(doc.lines.count, 3)
        XCTAssertEqual(doc.lines[0].startMs, 5000)
        XCTAssertEqual(doc.lines[0].endMs, 12500)
        XCTAssertEqual(doc.activeLineIndex(at: 4999), nil)
        XCTAssertEqual(doc.activeLineIndex(at: 5000), 0)
        XCTAssertEqual(doc.activeLineIndex(at: 15000), 1)
    }

    func testEnhancedWordByWordParsing() {
        let sample = "[00:01.00]<00:01.00>Night <00:01.45>drive <00:01.90>lights"
        let doc = LrcParser.parse(sample, trackId: "local:2")
        XCTAssertEqual(doc.format, .syncedWord)
        XCTAssertEqual(doc.lines.first?.words?.count, 3)
        XCTAssertEqual(doc.lines.first?.words?[1].startMs, 1450)
    }

    func testPlaybackClockMidpointAndCarPlayDelay() {
        var clock = PlaybackClock()
        clock.recordSample(
            trackId: "spotify:abc",
            positionMs: 10_000,
            isPlaying: true,
            requestStartedAt: 100.0,
            requestFinishedAt: 100.4 // midpoint = 100.2
        )
        // At 101.2s, elapsed is 1000ms -> 11000ms
        XCTAssertEqual(clock.currentPositionMs(nowMonotonic: 101.2), 11_000)
        // With 300ms CarPlay Bluetooth lag delay subtracted -> 10700ms
        XCTAssertEqual(clock.currentPositionMs(nowMonotonic: 101.2, carPlayDelayMs: 300), 10_700)
    }
}
