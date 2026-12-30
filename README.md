# CarLyric (iOS + CarPlay Lyrics)

Clone clean-room aplikasi lirik dinamis real-time untuk **iPhone, Lock Screen, Dynamic Island, dan CarPlay** menggunakan:
- **Spotify Web API** (PKCE OAuth — tanpa *client secret* di app)
- **LRCLIB** (sumber lirik tersinkronisasi publik & legal)
- **ActivityKit + WidgetKit** (Live Activity & widget `.systemSmall` resmi untuk CarPlay iOS 26+)

Dibangun dengan **Cloud macOS Build (GitHub Actions)** sehingga tidak memerlukan Mac.

## Struktur Proyek
- `Packages/LyricsEngineKit/` — Engine lirik (`LrcParser`, `PlaybackClock`, `LrclibClient`, `SpotifyAuthPKCE`, `SpotifyPlayerClient`, unit tests)
- `App/` — Target aplikasi utama SwiftUI + cache offline (`LyricsCacheStore`)
- `Widgets/` — Extension `CarLyricWidgets` (Live Activity, Dynamic Island, widget `.systemSmall` CarPlay)
- `project.yml` — Konfigurasi XcodeGen untuk membuat `CarLyric.xcodeproj` otomatis
- `.github/workflows/build-ios.yml` — Pipeline GitHub Actions (`macos-latest`) yang menjalankan `swift test` & menghasilkan `CarLyric-unsigned.ipa`

## Cara Download `.ipa` & Pasang di iPhone (dari Windows)
1. Buka tab **Actions** di repositori GitHub ini.
2. Pilih run workflow **Build iOS (.ipa)** terbaru yang bertanda centang hijau.
3. Di bagian **Artifacts**, unduh **`CarLyric-unsigned-ipa`** lalu ekstrak untuk mendapatkan `CarLyric-unsigned.ipa`.
4. Di Windows, instal **[Sideloadly](https://sideloadly.io/)** (plus iTunes non-Microsoft Store / iCloud jika diminta).
5. Hubungkan iPhone dengan kabel USB, tarik file `CarLyric-unsigned.ipa` ke Sideloadly, masukkan Apple ID Anda, lalu klik **Start**.
6. Setelah terinstal, buka **Settings → General → VPN & Device Management** di iPhone dan percayai (*Trust*) profil pengembang Anda.

> **Catatan:** Apple ID gratis memerlukan *refresh* aplikasi setiap 7 hari (bisa otomatis lewat Wi-Fi dengan Sideloadly). Untuk WidgetKit / Live Activity penuh dan App Group antar target, diperlukan akun dengan *provisioning profile* yang mendukung App Groups.

## Konfigurasi Spotify API (Personal Tier)
1. Buka [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) dan buat aplikasi baru.
2. Tambahkan **Redirect URI**: `carlyric://spotify-callback`.
3. Salin **Client ID** aplikasi Anda.
