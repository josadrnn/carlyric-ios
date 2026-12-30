import SwiftUI
import LyricsEngineKit

/// S05: Manual offset adjustment & LRCLIB search sheet.
struct LyricsSearchOffsetSheet: View {
    @EnvironmentObject private var store: LyricsStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Sync Offset (Current Track)") {
                    HStack {
                        Button("-200ms") { store.trackOverride.syncOffsetMs -= 200 }
                        Spacer()
                        Text("\(store.trackOverride.syncOffsetMs) ms")
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(DesignTokens.accent)
                        Spacer()
                        Button("+200ms") { store.trackOverride.syncOffsetMs += 200 }
                    }
                    Button("Reset Offset") {
                        store.trackOverride.syncOffsetMs = 0
                    }
                    .foregroundStyle(DesignTokens.textMuted)
                }

                Section("Search LRCLIB") {
                    TextField("Song title or artist", text: $query)
                    Button("Re-fetch Exact Match") {
                        Task { await store.fetchLyricsForCurrentTrack() }
                    }
                }
            }
            .navigationTitle("Timing & Search")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// S06: Widget & CarPlay appearance customization with per-surface toggles.
struct AppearanceView: View {
    @EnvironmentObject private var store: LyricsStore

    var body: some View {
        NavigationStack {
            Form {
                Section("Preview (Glanceable CarPlay Line)") {
                    let snap = store.snapshotForSurface()
                    VStack(alignment: .leading, spacing: 6) {
                        Text(snap.currentLine)
                            .font(.system(size: 20 * store.appearance.fontScale, weight: .bold))
                            .foregroundStyle(DesignTokens.text)
                        if !snap.nextLine.isEmpty {
                            Text(snap.nextLine)
                                .font(.subheadline)
                                .foregroundStyle(DesignTokens.textLyricDim)
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("Typography") {
                    Slider(value: $store.appearance.fontScale, in: 0.85...1.35, step: 0.05) {
                        Text("Font Scale")
                    }
                    Toggle("Word-by-word highlight", isOn: $store.appearance.wordByWordEnabled)
                }

                Section("Active Surfaces") {
                    Toggle("CarPlay Dashboard", isOn: $store.appearance.showOnCarPlay)
                    Toggle("Lock Screen Live Activity", isOn: $store.appearance.showOnLockScreen)
                    Toggle("Dynamic Island", isOn: $store.appearance.showOnDynamicIsland)
                }
            }
            .navigationTitle("Styles")
        }
    }
}

/// S01-S03: CarPlay & Live Activity setup checklist.
struct SetupGuideView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Enable CarPlay Live Lyrics") {
                    Label("1. Allow Live Activities in iOS Settings → CarLyric", systemImage: "checkmark.circle.fill")
                    Label("2. Keep Background App Refresh turned ON", systemImage: "arrow.triangle.2.circlepath")
                    Label("3. Optional: Create Shortcuts Automation → CarPlay Connects → Start Live Lyrics", systemImage: "wand.and.stars")
                }
                Section("Music Sources") {
                    Label("Apple Music (MusicKit) — Native, no API key needed", systemImage: "music.note")
                    Label("Spotify Web API (Personal Tier) — Optional, owner Premium + max 5 users", systemImage: "waveform")
                    Label("Demo / Local .lrc — Works offline immediately", systemImage: "doc.text")
                }
            }
            .navigationTitle("CarPlay Setup")
        }
    }
}

/// S11: Settings & sync diagnostics log.
struct SettingsView: View {
    @EnvironmentObject private var store: LyricsStore

    var body: some View {
        NavigationStack {
            Form {
                Section("CarPlay Bluetooth Audio Delay") {
                    Stepper(
                        value: $store.appearance.globalCarPlayDelayMs,
                        in: -2000...2000,
                        step: 100
                    ) {
                        Text("\(store.appearance.globalCarPlayDelayMs) ms")
                            .font(.system(.body, design: .monospaced))
                    }
                }

                Section("Active Provider") {
                    Picker("Source", selection: $store.activeProvider) {
                        ForEach(MusicProvider.allCases, id: \.self) { provider in
                            Text(provider.displayName).tag(provider)
                        }
                    }
                }

                Section("Sync Diagnostics") {
                    if store.diagnostics.isEmpty {
                        Text("No events yet").foregroundStyle(DesignTokens.textMuted)
                    } else {
                        ForEach(store.diagnostics, id: \.self) { entry in
                            Text(entry)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(DesignTokens.textMuted)
                        }
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
