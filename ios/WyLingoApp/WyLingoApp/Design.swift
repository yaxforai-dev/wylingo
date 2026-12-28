import SwiftUI
import UIKit
import CoreText

// MARK: - Tokens (valores exactos del CSS de la web V1.3b)

enum D {
    static let bg = Color(hex: 0xFFFFFF)
    static let surface = Color(hex: 0xFFFFFF)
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
    static let flame = Color(hex: 0xFF9600)
    static let nodeGrey = Color(hex: 0xE5E5E5)
    static let nodeGreyText = Color(hex: 0xAFAFAF)
    static let nodeGreyDark = Color(hex: 0xCFCFCF)

    /// ETAPA_COLORS de la web: (color, color oscuro de la sombra, color del texto)
    static let stage: [(Color, Color, Color)] = [
        (Color(hex: 0xFFC800), Color(hex: 0xD99A00), Color(hex: 0x1A1A1A)),
        (Color(hex: 0xFB8500), Color(hex: 0xC96A00), Color(hex: 0x1A1A1A)),
        (Color(hex: 0x232323), Color(hex: 0x000000), Color(hex: 0xFFC800)),
        (Color(hex: 0xFFB703), Color(hex: 0xD18D00), Color(hex: 0x1A1A1A)),
        (Color(hex: 0xFF9E00), Color(hex: 0xCC7A00), Color(hex: 0x1A1A1A)),
        (Color(hex: 0x3A3A3A), Color(hex: 0x1A1A1A), Color(hex: 0xFFFFFF)),
        (Color(hex: 0xFFD60A), Color(hex: 0xD9B400), Color(hex: 0x1A1A1A)),
        (Color(hex: 0x1A1A1A), Color(hex: 0x000000), Color(hex: 0xFFD60A)),
    ]
}

// MARK: - Fuentes de la web (Baloo 2 + Nunito, dentro de la app)

enum F {
    static func register() {
        let names = ["Nunito-Regular", "Nunito-Bold", "Nunito-ExtraBold", "Nunito-Black",
                     "Baloo2-Bold", "Baloo2-ExtraBold"]
        for n in names {
            guard let url = Bundle.main.url(forResource: n, withExtension: "ttf", subdirectory: "fonts") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func nunito(_ size: CGFloat, _ weight: Int = 800) -> Font {
        let name: String
        switch weight {
        case 400: name = "Nunito-Regular"
        case 700: name = "Nunito-Bold"
        case 800: name = "Nunito-ExtraBold"
        default: name = "Nunito-Black"
        }
        return Font.custom(name, fixedSize: size)
    }

    static func baloo(_ size: CGFloat, _ weight: Int = 700) -> Font {
        Font.custom(weight >= 800 ? "Baloo2-ExtraBold" : "Baloo2-Bold", fixedSize: size)
    }
}

// MARK: - Iconos: los SVG de la web, dentro de la app

struct Ico: View {
    let name: String
    var size: CGFloat = 24
    var color: Color = D.ink

    var body: some View {
        ZStack {
            if let base = Ico.image(name) {
                Image(uiImage: base)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(color)
            }
            if let over = Ico.image(name + "_over") {
                Image(uiImage: over)
                    .resizable()
                    .scaledToFit()
            }
        }
        .frame(width: size, height: size)
    }

    static func image(_ n: String) -> UIImage? {
        guard let url = Bundle.main.url(forResource: n, withExtension: "png", subdirectory: "icons") else { return nil }
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
}

// MARK: - Botones de la web

struct BigBtn: View {
    enum Kind { case yellow, green, black, ghost }
    var title: String
    var icon: String? = nil
    var kind: Kind = .yellow
    var fontSize: CGFloat = 16
    var padV: CGFloat = 15
    var padH: CGFloat = 26
    var fillWidth: Bool = false
    var action: () -> Void

    var bg: Color {
        switch kind {
        case .yellow: return D.yellow
        case .green: return D.green
        case .black: return D.ink
        case .ghost: return D.surface
        }
    }
    var fg: Color {
        switch kind {
        case .yellow: return D.ink
        case .green: return .white
        case .black: return D.yellow
        case .ghost: return D.amberText
        }
    }
    var shadowColor: Color {
        switch kind {
        case .yellow: return D.yellowDark
        case .green: return D.greenDark
        case .black: return .black
        case .ghost: return D.line
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let icon { Ico(name: icon, size: 22, color: fg) }
                Text(title.uppercased())
                    .font(F.nunito(fontSize, 900))
                    .tracking(0.06 * fontSize)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(fg)
            .frame(maxWidth: fillWidth ? .infinity : nil)
            .padding(.vertical, padV)
            .padding(.horizontal, padH)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(bg)
                    .shadow(color: shadowColor, radius: 0, x: 0, y: 4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(kind == .ghost ? D.line : .clear, lineWidth: 2)
                    )
            )
        }
        .buttonStyle(PressDown())
    }
}

struct PressDown: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed ? 3 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

// MARK: - Piezas

struct CardBox<Content: View>: View {
    var radius: CGFloat = 18
    var padV: CGFloat = 11
    var padH: CGFloat = 13
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(.vertical, padV)
            .padding(.horizontal, padH)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(D.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .strokeBorder(D.line, lineWidth: 2)
                    )
                    .shadow(color: D.line, radius: 0, x: 0, y: 4)
            )
    }
}

struct Bar: View {
    var value: Double
    var height: CGFloat = 14
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(D.surface2)
                Capsule()
                    .fill(LinearGradient(colors: [D.yellow, D.orange], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(0, min(1, value)) * geo.size.width)
            }
        }
        .frame(height: height)
    }
}

struct SpeechBubble: View {
    var text: String
    var body: some View {
        Text(text)
            .font(F.nunito(16.8, 800))
            .foregroundStyle(D.ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 11)
            .padding(.horizontal, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(D.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(D.line, lineWidth: 2)
                    )
            )
    }
}

struct BrandBadge: View {
    var text: String
    var body: some View {
        Text(text)
            .font(F.nunito(10.56, 900))
            .tracking(0.06 * 10.56)
            .foregroundStyle(D.yellow)
            .padding(.vertical, 3)
            .padding(.horizontal, 8)
            .background(Capsule().fill(D.ink))
            .rotationEffect(.degrees(-3))
            .shadow(color: D.ink.opacity(0.35), radius: 0, x: 0, y: 3)
    }
}
