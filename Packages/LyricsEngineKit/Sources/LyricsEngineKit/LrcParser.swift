import Foundation

/// Parses standard LRC (`[mm:ss.xx] line`) and enhanced word-by-word LRC
/// (`[mm:ss.xx]<mm:ss.xx>word <mm:ss.xx>word`).
public enum LrcParser {
    private static let lineTagPattern = try! NSRegularExpression(
        pattern: #"\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]"#
    )
    private static let wordTagPattern = try! NSRegularExpression(
        pattern: #"<(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?>([^<]*)"#
    )

    public static func parse(_ raw: String, trackId: String, source: String = "lrclib") -> LyricsDocument {
        var parsedLines: [LyricLine] = []
        var hasWordTimings = false
        var globalOffsetMs = 0

        for rawLine in raw.components(separatedBy: .newlines) {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            // Metadata offset tag: [offset:+/-ms]
            if trimmed.lowercased().hasPrefix("[offset:"), trimmed.hasSuffix("]") {
                let inner = trimmed.dropFirst(8).dropLast()
                globalOffsetMs = Int(inner.trimmingCharacters(in: .whitespaces)) ?? 0
                continue
            }

            let nsLine = trimmed as NSString
            let range = NSRange(location: 0, length: nsLine.length)
            let matches = lineTagPattern.matches(in: trimmed, range: range)
            guard !matches.isEmpty else { continue }

            let lastEnd = matches.last!.range.location + matches.last!.range.length
            let bodyRaw = nsLine.substring(from: lastEnd).trimmingCharacters(in: .whitespaces)

            let words = parseWordTimings(bodyRaw, offsetMs: globalOffsetMs)
            if words != nil { hasWordTimings = true }

            let cleanText: String
            if let words {
                cleanText = words.map(\.text).joined().trimmingCharacters(in: .whitespaces)
            } else {
                cleanText = bodyRaw
            }

            for match in matches {
                let ts = parseTimestamp(in: nsLine, match: match) + globalOffsetMs
                parsedLines.append(
                    LyricLine(
                        startMs: max(0, ts),
                        endMs: nil,
                        text: cleanText.isEmpty ? "♪" : cleanText,
                        words: words
                    )
                )
            }
        }

        parsedLines.sort { $0.startMs < $1.startMs }

        // Fill endMs from next line's startMs for progress/highlight math.
        let finalized = parsedLines.enumerated().map { idx, line in
            let nextStart = idx + 1 < parsedLines.count ? parsedLines[idx + 1].startMs : nil
            return LyricLine(startMs: line.startMs, endMs: nextStart, text: line.text, words: line.words)
        }

        if finalized.isEmpty {
            let plainLines = raw
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .enumerated()
                .map { idx, text in LyricLine(startMs: idx, text: text) }
            return LyricsDocument(trackId: trackId, source: source, format: .plain, lines: plainLines)
        }

        return LyricsDocument(
            trackId: trackId,
            source: source,
            format: hasWordTimings ? .syncedWord : .syncedLine,
            lines: finalized
        )
    }

    private static func parseWordTimings(_ body: String, offsetMs: Int) -> [LyricWord]? {
        let nsBody = body as NSString
        let matches = wordTagPattern.matches(in: body, range: NSRange(location: 0, length: nsBody.length))
        guard !matches.isEmpty else { return nil }
        return matches.map { match in
            let ms = max(0, parseTimestamp(in: nsBody, match: match) + offsetMs)
            let word = nsBody.substring(with: match.range(at: 4))
            return LyricWord(startMs: ms, text: word)
        }
    }

    private static func parseTimestamp(in text: NSString, match: NSTextCheckingResult) -> Int {
        let minutes = Int(text.substring(with: match.range(at: 1))) ?? 0
        let seconds = Int(text.substring(with: match.range(at: 2))) ?? 0
        var millis = 0
        if match.range(at: 3).location != NSNotFound {
            let frac = text.substring(with: match.range(at: 3))
            switch frac.count {
            case 1: millis = (Int(frac) ?? 0) * 100
            case 2: millis = (Int(frac) ?? 0) * 10
            default: millis = Int(frac.prefix(3)) ?? 0
            }
        }
        return (minutes * 60 + seconds) * 1000 + millis
    }
}
