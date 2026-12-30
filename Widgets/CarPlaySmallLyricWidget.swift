import SwiftUI
import WidgetKit
import LyricsEngineKit

struct CarPlayLyricEntry: TimelineEntry {
    let date: Date
    let snapshot: LyricsSnapshot
}

struct CarPlayLyricTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> CarPlayLyricEntry {
        CarPlayLyricEntry(
            date: .now,
            snapshot: LyricsSnapshot(
                trackTitle: "Midnight Highway",
                artistName: "CarLyric",
                currentLine: "City lights fade softly in the glass",
                nextLine: "Every mile feels lighter than before",
                progress: 0.45,
                isPlaying: true
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (CarPlayLyricEntry) -> Void) {
        let snap = LyricsCacheStore.readSnapshot() ?? placeholder(in: context).snapshot
        completion(CarPlayLyricEntry(date: .now, snapshot: snap))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CarPlayLyricEntry>) -> Void) {
        let snap = LyricsCacheStore.readSnapshot() ?? placeholder(in: context).snapshot
        let entry = CarPlayLyricEntry(date: .now, snapshot: snap)
        // Main app triggers WidgetCenter.shared.reloadTimelines on line changes;
        // fallback refresh every 15 minutes when idle.
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: .now) ?? .now
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

/// Official iOS 26+ CarPlay dashboard compatible `.systemSmall` widget.
struct CarPlaySmallLyricWidget: Widget {
    static let kind = "CarPlaySmallLyricWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: CarPlayLyricTimelineProvider()) { entry in
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(entry.snapshot.trackTitle)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: entry.snapshot.isPlaying ? "waveform" : "pause.fill")
                        .font(.caption2)
                        .foregroundStyle(Color(red: 0.22, green: 0.74, blue: 0.97))
                }

                Spacer(minLength: 0)

                Text(entry.snapshot.currentLine)
                    .font(.headline.weight(.bold))
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)

                if !entry.snapshot.nextLine.isEmpty {
                    Text(entry.snapshot.nextLine)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                ProgressView(value: entry.snapshot.progress)
                    .tint(Color(red: 0.22, green: 0.74, blue: 0.97))
            }
            .padding(12)
            .containerBackground(for: .widget) {
                Color(red: 0.06, green: 0.08, blue: 0.12)
            }
        }
        .configurationDisplayName("CarPlay Lyric Line")
        .description("Glanceable current lyric line for CarPlay dashboard and Home Screen.")
        .supportedFamilies([.systemSmall])
    }
}
