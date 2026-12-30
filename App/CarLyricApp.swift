import SwiftUI
import LyricsEngineKit

@main
struct CarLyricApp: App {
    @StateObject private var store = LyricsStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var store: LyricsStore

    var body: some View {
        TabView {
            NowPlayingView()
                .tabItem { Label("Lyrics", systemImage: "text.quote") }

            AppearanceView()
                .tabItem { Label("Styles", systemImage: "sparkles") }

            SetupGuideView()
                .tabItem { Label("CarPlay", systemImage: "car.fill") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .tint(DesignTokens.accent)
        .background(DesignTokens.bg)
    }
}
