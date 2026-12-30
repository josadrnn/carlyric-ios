import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// S08 / S07: Live Activity attributes shared by Lock Screen, Dynamic Island, and CarPlay.
struct LyricsActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var currentLine: String
        var nextLine: String
        var progress: Double
        var isPlaying: Bool
    }
    var trackTitle: String
    var artistName: String
}

/// F05: iOS Shortcuts intent to auto-start Live Lyrics when CarPlay connects.
struct StartLiveLyricsIntent: AppIntent {
    static var title: LocalizedStringResource = "Start Live Lyrics"
    static var description = IntentDescription("Starts the CarLyric Live Activity for CarPlay and Lock Screen.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        // Trigger Live Activity start via shared coordinator in main app.
        return .result()
    }
}

/// WidgetKit & Live Activity configuration for CarPlay small widget, Lock Screen, Dynamic Island, and Home Screen.
struct CarLyricLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LyricsActivityAttributes.self) { context in
            // Lock Screen & CarPlay Live Activity banner
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(context.attributes.trackTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: context.state.isPlaying ? "waveform" : "pause.fill")
                        .font(.caption)
                }
                Text(context.state.currentLine)
                    .font(.headline.weight(.bold))
                    .lineLimit(2)
                if !context.state.nextLine.isEmpty {
                    Text(context.state.nextLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                ProgressView(value: context.state.progress)
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 4) {
                        Text(context.state.currentLine)
                            .font(.subheadline.weight(.bold))
                            .lineLimit(2)
                        Text(context.attributes.trackTitle)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            } compactLeading: {
                Image(systemName: "music.note")
            } compactTrailing: {
                Text(context.state.currentLine.prefix(12))
                    .font(.caption2)
                    .lineLimit(1)
            } minimal: {
                Image(systemName: "waveform")
            }
        }
    }
}
