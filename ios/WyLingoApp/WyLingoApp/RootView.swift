import SwiftUI

@MainActor
struct RootView: View {
    @StateObject private var course = Course()
    @StateObject private var progress = Progress()
    @State private var tab = 0
    @State private var sheet: SectionRoute?

    init() {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-tour"), i + 1 < args.count {
            let s = args[i + 1]
            let map = ["review": 1, "league": 2, "shop": 3, "profile": 4]
            _tab = State(initialValue: map[s] ?? 0)
            if s == "sheet" {
                _sheet = State(initialValue: SectionRoute(etapa: 1, section: 1))
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            topChrome
            Group {
                switch tab {
                case 0: LearnView { e, s in sheet = SectionRoute(etapa: e, section: s) }
                case 1: PracticeScreen()
                case 2: LeagueScreen()
                case 3: ShopScreen()
                default: ProfileScreen()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(D.bg.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomNav }
        .environmentObject(course)
        .environmentObject(progress)
        .fullScreenCover(item: $sheet) { route in
            SectionSheetView(etapa: route.etapa, section: route.section)
                .environmentObject(course)
                .environmentObject(progress)
        }
        .tint(D.ink)
    }

    // MARK: - Cabecera (topchrome de la web)

    private var topChrome: some View {
        VStack(spacing: 0) {
            HStack(spacing: 7) {
                WylImg(name: "saludo", size: 38)
                HStack(spacing: 0) {
                    Text("Wy").foregroundStyle(D.yellow)
                        .shadow(color: D.yellowDark, radius: 0, x: 0, y: 2)
                    Text("Lingo").foregroundStyle(D.ink)
                }
                .font(F.baloo(23.2, 700))
                BrandBadge(text: "V1.3b")
                Spacer(minLength: 0)
            }
            .padding(.top, 2)
            .padding(.bottom, 4)

            HStack(spacing: 2) {
                stat(icon: "flame", value: "\(progress.streak)", tint: D.flame)
                stat(icon: "bolt", value: "\(progress.xp)", tint: D.amberText)
                stat(icon: "gem", value: "\(progress.gems)", tint: D.ink)
                stat(icon: "heart", value: "\(progress.hearts)", tint: D.coral)
            }
            .padding(.top, 4)
            .padding(.bottom, 10)
        }
        .padding(.top, 6)
        .padding(.horizontal, 14)
        .background(D.bg)
        .overlay(alignment: .bottom) { Rectangle().fill(D.line).frame(height: 2) }
    }

    private func stat(icon: String, value: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Ico(name: icon, size: 24, color: tint)
            Text(value)
                .font(F.nunito(15.68, 900))
                .foregroundStyle(D.ink)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 3)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Barra de abajo (bottomnav de la web)

    private var bottomNav: some View {
        HStack(spacing: 0) {
            navBtn(0, "home", "Aprender")
            navBtn(1, "dumbbell", "Práctica", badge: progress.mistakes.count)
            navBtn(2, "shield", "Liga")
            navBtn(3, "chest", "Tienda")
            navBtn(4, "user", "Perfil")
        }
        .padding(.top, 7)
        .padding(.horizontal, 4)
        .padding(.bottom, 7)
        .background(D.bg)
        .overlay(alignment: .top) { Rectangle().fill(D.line).frame(height: 2) }
    }

    private func navBtn(_ index: Int, _ icon: String, _ label: String, badge: Int = 0) -> some View {
        let on = tab == index
        return Button {
            tab = index
        } label: {
            VStack(spacing: 1) {
                Ico(name: icon, size: 29, color: on ? D.amberText : Color(hex: 0xAFAFAF))
                Text(label.uppercased())
                    .font(F.nunito(9.92, 900))
                    .tracking(0.04 * 9.92)
                    .foregroundStyle(on ? D.amberText : Color(hex: 0xAFAFAF))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(width: 62, height: 54)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(on ? D.yellowSoft : .clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(on ? D.yellow : .clear, lineWidth: 2)
                    )
                    .shadow(color: on ? D.yellowDark : .clear, radius: 0, x: 0, y: 4)
            )
            .offset(y: on ? -4 : 0)
            .scaleEffect(on ? 1.06 : 1)
            .overlay(alignment: .topTrailing) {
                if badge > 0 {
                    Text("\(badge)")
                        .font(F.nunito(11.5, 900))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .frame(minWidth: 20, minHeight: 20)
                        .background(Capsule().fill(D.coral))
                        .offset(x: 2, y: 2)
                }
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Imágenes de Wylson y de los personajes

struct WylImg: View {
    let name: String
    var size: CGFloat
    var folder: String = "wylson"

    var body: some View {
        Group {
            if let img = WylImg.load(name, folder) {
                Image(uiImage: img).resizable().scaledToFit()
            } else {
                Color.clear
            }
        }
        .frame(width: size, height: size)
    }

    static func load(_ name: String, _ folder: String) -> UIImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: folder) else { return nil }
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
}

struct SectionRoute: Identifiable {
    let etapa: Int
    let section: Int
    var id: String { "\(etapa)-\(section)" }
}
