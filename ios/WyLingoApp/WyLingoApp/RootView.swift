import SwiftUI

@MainActor
struct RootView: View {
    @StateObject private var course = Course()
    @StateObject private var progress = Progress()
    @State private var tab = 0
    @State private var sheet: SectionRoute?

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case 0:
                    PathView { etapa, section in sheet = SectionRoute(etapa: etapa, section: section) }
                case 1:
                    PracticeView()
                case 2:
                    LeagueView()
                case 3:
                    ShopView()
                default:
                    ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            tabBar
        }
        .environmentObject(course)
        .environmentObject(progress)
        .background(Theme.bg)
        .fullScreenCover(item: $sheet) { route in
            SectionSheetView(etapa: route.etapa, section: route.section)
                .environmentObject(course)
                .environmentObject(progress)
        }
        .tint(Theme.ink)
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            tabButton(0, "house.fill", "Aprender")
            tabButton(1, "dumbbell.fill", "Práctica")
            tabButton(2, "shield.fill", "Liga")
            tabButton(3, "shippingbox.fill", "Tienda")
            tabButton(4, "person.fill", "Perfil")
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 6)
        .background(.regularMaterial)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    private func tabButton(_ index: Int, _ symbol: String, _ label: String) -> some View {
        Button {
            tab = index
        } label: {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: .bold))
                Text(label)
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
            }
            .foregroundStyle(tab == index ? Theme.ink : Theme.muted)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(tab == index ? Theme.yellowSoft : .clear)
            )
        }
        .buttonStyle(.plain)
    }
}

struct SectionRoute: Identifiable {
    let etapa: Int
    let section: Int
    var id: String { "\(etapa)-\(section)" }
}
