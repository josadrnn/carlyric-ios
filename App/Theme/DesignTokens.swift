import SwiftUI

/// Generated from replica/design/tokens.json (dark-first automotive palette).
enum DesignTokens {
    static let bg = Color(hex: "#0b0e14")
    static let surface = Color(hex: "#151a24")
    static let surfaceElevated = Color(hex: "#1e2533")
    static let border = Color(hex: "#2a3345")
    static let borderInput = Color(hex: "#64748b")
    static let text = Color(hex: "#f4f6fb")
    static let textMuted = Color(hex: "#9aa6ba")
    static let textLyricDim = Color(hex: "#7d8aa0")
    static let accent = Color(hex: "#38bdf8")
    static let onAccent = Color(hex: "#07111a")
    static let success = Color(hex: "#34d399")
    static let warning = Color(hex: "#fbbf24")
    static let danger = Color(hex: "#f87171")

    static let radiusSM: CGFloat = 8
    static let radiusMD: CGFloat = 14
    static let radiusLG: CGFloat = 20
    static let radiusXL: CGFloat = 28
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
