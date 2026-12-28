import SwiftUI
import UIKit

/// La pantalla de aprender: barra de racha/gemas/corazones, cartel de la etapa
/// y el camino en zigzag. Copia la estructura de renderPath() de la web.
@MainActor
struct PathView: View {
    @EnvironmentObject var course: Course
    @EnvironmentObject var progress: Progress
    let onStart: (Int, Int) -> Void

    private let offsets: [CGFloat] = [0, -62, -92, -62, 0, 62, 92, 62]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                statsBar
                if let etapa = course.etapa(progress.etapa) {
                    banner(etapa)
                    actions(etapa)
                    path(etapa)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 110)
        }
        .background(Theme.bg)
    }

    private var statsBar: some View {
        HStack(spacing: 18) {
            stat("🔥", "\(progress.streak)", Theme.orange)
            stat("💎", "\(progress.gems)", Theme.yellowDark)
            stat("❤️", "\(progress.hearts)", Theme.coral)
            Spacer()
        }
        .padding(.vertical, 10)
    }

    private func stat(_ icon: String, _ value: String, _ tint: Color) -> some View {
        HStack(spacing: 6) {
            Text(icon).font(.system(size: 17))
            Text(value)
                .font(.system(size: 17, weight: .black, design: .rounded))
                .foregroundStyle(tint)
        }
    }

    private func banner(_ etapa: Etapa) -> some View {
        let colors = Theme.stageColors[min(etapa.n - 1, Theme.stageColors.count - 1)]
        let done = etapa.s.filter { progress.isDone(etapa.n, $0.n) }.count
        return HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Etapa \(etapa.n) · \(etapa.cefr)")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .textCase(.uppercase)
                    .opacity(0.85)
                Text(etapa.name)
                    .font(.system(size: 23, weight: .black, design: .rounded))
                Text("\(etapa.count) secciones · \(done) completadas")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .opacity(0.85)
            }
            .foregroundStyle(colors.2)
            Spacer(minLength: 0)
            if let pose = CharacterPose.forStage(etapa.n, "01-saludo") {
                Image(uiImage: pose).resizable().scaledToFit().frame(height: 92)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(colors.0, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 0, x: 0, y: 4)
        .padding(.top, 4)
    }

    private func actions(_ etapa: Etapa) -> some View {
        HStack(spacing: 10) {
            Button {
            } label: {
                Label("Guía de gramática", systemImage: "lightbulb.fill")
            }
            .buttonStyle(BigButtonStyle(fill: Theme.surface2, shadow: Theme.line, textColor: Theme.ink))

            Button {
            } label: {
                Label("Test de la etapa", systemImage: "target")
            }
            .buttonStyle(BigButtonStyle(fill: Theme.ink, shadow: .black.opacity(0.5), textColor: .white))
        }
        .padding(.vertical, 10)
    }

    private func path(_ etapa: Etapa) -> some View {
        VStack(spacing: 8) {
            ForEach(etapa.s.indices, id: \.self) { index in
                let section = etapa.s[index]
                let state = nodeState(etapa, section)
                VStack(spacing: 6) {
                    if state == .current {
                        Text(progress.completed.isEmpty ? "EMPEZAR" : "SEGUIR")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Theme.bg, in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 2))
                            .shadow(color: .black.opacity(0.12), radius: 0, x: 0, y: 3)
                    }
                    Button {
                        if state != .locked { onStart(etapa.n, section.n) }
                    } label: {
                        nodeIcon(state)
                    }
                    .buttonStyle(.plain)
                    .disabled(state == .locked)

                    Text(section.title)
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(state == .locked ? Theme.muted : Theme.ink)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .frame(maxWidth: 220)
                }
                .offset(x: offsets[index % offsets.count])
            }
        }
        .padding(.top, 12)
    }

    private func nodeIcon(_ state: NodeState) -> some View {
        ZStack {
            Ellipse()
                .fill(state.fill)
                .frame(width: 72, height: 64)
                .shadow(color: state.shadow, radius: 0, x: 0, y: 6)
            Image(systemName: state.symbol)
                .font(.system(size: 26, weight: .black))
                .foregroundStyle(state.tint)
        }
    }

    private enum NodeState {
        case done, current, locked

        var fill: Color {
            switch self {
            case .done: return Theme.yellow
            case .current: return Theme.yellow
            case .locked: return Theme.surface2
            }
        }
        var shadow: Color {
            switch self {
            case .done, .current: return Theme.yellowDark
            case .locked: return Theme.line
            }
        }
        var tint: Color {
            switch self {
            case .done, .current: return Theme.ink
            case .locked: return Theme.muted
            }
        }
        var symbol: String {
            switch self {
            case .done: return "checkmark"
            case .current: return "star.fill"
            case .locked: return "lock.fill"
            }
        }
    }

    private func nodeState(_ etapa: Etapa, _ section: Section) -> NodeState {
        if progress.isDone(etapa.n, section.n) { return .done }
        let firstOpen = etapa.s.first { !progress.isDone(etapa.n, $0.n) }
        if firstOpen?.n == section.n { return .current }
        return .locked
    }
}

/// Busca la pose de un personaje dentro de los recursos de la app.
enum CharacterPose {
    static let order = ["mujer-turquesa", "mapache", "perro", "senor-bigote", "hombre-morado",
                        "hombre-mostaza", "mujer-coral", "mujer-lavanda", "mujer-rubia", "nino-azul"]

    static func forStage(_ stage: Int, _ pose: String) -> UIImage? {
        let name = order[(stage - 1) % order.count]
        let file = "\(name)-\(pose)-finished"
        guard let path = Bundle.main.path(forResource: file, ofType: "png", inDirectory: "personajes/\(name)") else { return nil }
        return UIImage(contentsOfFile: path)
    }
}
