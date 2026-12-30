import SwiftUI
import LyricsEngineKit

/// S04: Full-screen Now Playing synced lyrics view.
struct NowPlayingView: View {
    @EnvironmentObject private var store: LyricsStore
    @State private var showSearchSheet = false

    var body: some View {
        NavigationStack {
            ZStack {
                DesignTokens.bg.ignoresSafeArea()

                VStack(spacing: 16) {
                    // Header track card
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: DesignTokens.radiusSM)
                            .fill(DesignTokens.surfaceElevated)
                            .frame(width: 52, height: 52)
                            .overlay(
                                Image(systemName: "music.note")
                                    .foregroundStyle(DesignTokens.accent)
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.currentTrack?.title ?? "Nothing playing")
                                .font(.headline)
                                .foregroundStyle(DesignTokens.text)
                                .lineLimit(1)
                            Text(store.currentTrack?.artist ?? "Open Apple Music or Spotify")
                                .font(.subheadline)
                                .foregroundStyle(DesignTokens.textMuted)
                                .lineLimit(1)
                        }
                        Spacer()

                        Button {
                            showSearchSheet = true
                        } label: {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(DesignTokens.text)
                                .padding(10)
                                .background(DesignTokens.surface, in: Circle())
                        }
                        .accessibilityLabel("Search lyrics or adjust timing")
                    }
                    .padding(.horizontal)

                    // Synced lyrics scroll list
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 18) {
                                ForEach(Array((store.lyrics?.lines ?? []).enumerated()), id: \.offset) { idx, line in
                                    let isActive = (idx == store.activeLineIndex)
                                    Text(line.text)
                                        .font(.system(
                                            size: (isActive ? 28 : 21) * store.appearance.fontScale,
                                            weight: isActive ? .bold : .medium
                                        ))
                                        .foregroundStyle(isActive ? DesignTokens.text : DesignTokens.textLyricDim)
                                        .opacity(isActive ? 1.0 : 0.65)
                                        .id(idx)
                                        .animation(.easeOut(duration: 0.25), value: store.activeLineIndex)
                                }
                            }
                            .padding(.horizontal)
                            .padding(.vertical, 24)
                        }
                        .onChange(of: store.activeLineIndex) { _, newIndex in
                            if let newIndex {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    proxy.scrollTo(newIndex, anchor: .center)
                                }
                            }
                        }
                    }

                    // Bottom transport + Live Activity CTA
                    VStack(spacing: 12) {
                        ProgressView(
                            value: Double(store.positionMs),
                            total: Double(max(1, store.currentTrack?.durationMs ?? 1))
                        )
                        .tint(DesignTokens.accent)

                        HStack(spacing: 24) {
                            Button { store.seek(to: 0) } label: {
                                Image(systemName: "backward.fill")
                                    .font(.title3)
                                    .foregroundStyle(DesignTokens.text)
                            }
                            Button { store.togglePlayPause() } label: {
                                Image(systemName: store.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                    .font(.system(size: 52))
                                    .foregroundStyle(DesignTokens.accent)
                            }
                            Button {
                                store.toggleLiveActivity()
                            } label: {
                                Label(
                                    store.liveActivityActive ? "Live on CarPlay" : "Start Live Lyrics",
                                    systemImage: store.liveActivityActive ? "car.circle.fill" : "car.fill"
                                )
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(
                                    store.liveActivityActive ? DesignTokens.success : DesignTokens.accent,
                                    in: Capsule()
                                )
                                .foregroundStyle(DesignTokens.onAccent)
                            }
                        }
                    }
                    .padding()
                    .background(DesignTokens.surface, in: RoundedRectangle(cornerRadius: DesignTokens.radiusLG))
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
            }
            .navigationTitle("Now Playing")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showSearchSheet) {
                LyricsSearchOffsetSheet()
            }
        }
    }
}
