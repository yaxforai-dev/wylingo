import SwiftUI

/// Los colores y medidas salen tal cual del CSS de la web V1.3b (bloque :root),
/// para que la app se vea igual que la web.
enum Theme {
    static let bg = Color.white
    static let surface = Color.white
    static let surface2 = Color(hex: 0xF7F7F7)
    static let ink = Color(hex: 0x1A1A1A)
    static let muted = Color(hex: 0x777777)
    static let line = Color(hex: 0xE5E5E5)

    static let yellow = Color(hex: 0xFFC800)
    static let yellowDark = Color(hex: 0xD99A00)
    static let amberText = Color(hex: 0xA86E00)
    static let yellowSoft = Color(hex: 0xFFF3D6)
    static let orange = Color(hex: 0xFB8500)
    static let orangeDark = Color(hex: 0xC96A00)
    static let cream = Color(hex: 0xFFF8E6)

    static let coral = Color(hex: 0xFF4B4B)
    static let coralDark = Color(hex: 0xD33131)
    static let green = Color(hex: 0x58CC02)
    static let greenDark = Color(hex: 0x46A302)
    static let greenSoft = Color(hex: 0xD7FFB8)
    static let redSoft = Color(hex: 0xFFDFE0)

    static let radius: CGFloat = 16
    static let cardShadow = Color(hex: 0x1A1A1A).opacity(0.12)

    /// Los ocho colores de etapa de la web (ETAPA_COLORS).
    static let stageColors: [(Color, Color, Color)] = [
        (Color(hex: 0xFFC800), Color(hex: 0xD99A00), Color(hex: 0x3D2E00)),
        (Color(hex: 0xFB8500), Color(hex: 0xC96A00), Color.white),
        (Color(hex: 0x58CC02), Color(hex: 0x46A302), Color.white),
        (Color(hex: 0x1CB0F6), Color(hex: 0x0E86C4), Color.white),
        (Color(hex: 0xCE82FF), Color(hex: 0x9C4FD1), Color.white),
        (Color(hex: 0xFF4B4B), Color(hex: 0xD33131), Color.white),
        (Color(hex: 0xFFC800), Color(hex: 0xD99A00), Color(hex: 0x3D2E00)),
        (Color(hex: 0x2B70C9), Color(hex: 0x1D4F92), Color.white),
    ]
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

/// Botón grande de la web: borde inferior grueso que se hunde al pulsar.
struct BigButtonStyle: ButtonStyle {
    var fill: Color = Theme.yellow
    var shadow: Color = Theme.yellowDark
    var textColor: Color = Theme.ink

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .heavy, design: .rounded))
            .foregroundStyle(textColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(.black.opacity(0.06), lineWidth: 1)
            )
            .shadow(color: shadow, radius: 0, x: 0, y: configuration.isPressed ? 1 : 5)
            .offset(y: configuration.isPressed ? 4 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
