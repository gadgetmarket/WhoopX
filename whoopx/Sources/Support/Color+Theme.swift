import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    static let page = Color(hex: 0x0B1014)
    static let surface = Color(hex: 0x131B21)
    static let ink = Color(hex: 0xE6EEF2)
    static let inkDim = Color(hex: 0x8A9BA5)
    static let scopeTeal = Color(hex: 0x35E0C2)
    static let scopeAmber = Color(hex: 0xFF9F43)
}
