#if os(iOS)
import SwiftUI

enum GyeolTheme {
    static let background = Color(hex: 0x090909)
    static let surface = Color(hex: 0x171717)
    static let textPrimary = Color(hex: 0xF2F2F2)
    static let textSecondary = Color(hex: 0x9A9A9A)
    static let accent = Color(hex: 0x5E5E5E)
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
#endif
