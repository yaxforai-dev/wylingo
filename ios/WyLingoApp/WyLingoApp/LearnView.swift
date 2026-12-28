import SwiftUI

/// La portada: cabecera de la web, carteles, tarjetas y camino en zigzag.
@MainActor
struct LearnView: View {
    @EnvironmentObject var course: Course
    @EnvironmentObject var progress: Progress
    let onStart: (Int, Int) -> Void

    private let offsets: [CGFloat] = [0, -62, -92, -62, 0, 62, 92, 62]
    private let scale: CGFloat = 0.45

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                placementBanner
                streakBanner
                widgets
                etapaBar
                if let etapa = course.etapa(progress.etapa) {
                    stageBanner(etapa)
                    stageActions(etapa)
                    path(etapa)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 2)
            .padding(.bottom, 24)
        }
        .background(D.bg)
    }

    // MARK: - Carteles

    private var placementBanner: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                WylImg(name: "idea", size: 50)
                VStack(alignment: .leading, spacing: 4) {
                    Text("¿Ya sabes algo de inglés?")
                        .font(F.nunito(17.28, 700))
                        .foregroundStyle(D.yellow)
                    Text("Haz el test de nivel de 12 preguntas y Wylson te coloca en tu etapa, como en Duolingo.")
                        .font(F.nunito(13.76, 700))
                        .foregroundStyle(Color(hex: 0xE8E8E8))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            BigBtn(title: "Hacer test", kind: .yellow, fontSize: 16, padV: 10, padH: 10, fillWidth: true) {}
        }
        .padding(.vertical, 11)
        .padding(.horizontal, 13)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(D.ink)
                .shadow(color: .black, radius: 0, x: 0, y: 5)
        )
        .padding(.top, 2)
        .padding(.bottom, 9)
    }

    private var streakBanner: some View {
        HStack(spacing: 14) {
            WylImg(name: "saludo", size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text("Empieza tu racha hoy")
                    .font(F.nunito(16.32, 700))
                    .foregroundStyle(D.ink)
                Text("Completa una sección y suma 50 XP para cumplir la meta.")
                    .font(F.nunito(14.4, 800))
                    .foregroundStyle(D.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(D.yellowSoft)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(D.yellow, lineWidth: 2)
                )
        )
        .padding(.top, 2)
        .padding(.bottom, 9)
    }

    // MARK: - Tarjetas

    private var widgets: some View {
        VStack(spacing: 9) {
            HStack(spacing: 9) {
                goalCard
                leagueCard
            }
            missionCard
            challengeCard
        }
        .padding(.bottom, 10)
    }

    private var goalCard: some View {
        let goal = max(1, progress.goal)
        let xp = progress.dayXp
        let left = max(0, goal - xp)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Ico(name: "target", size: 22, color: D.amberText)
                Text("Meta diaria").font(F.baloo(15.04, 700)).foregroundStyle(D.ink)
                Spacer(minLength: 0)
            }
            .padding(.bottom, 6)
            Bar(value: Double(xp) / Double(goal))
            Text("\(xp) / \(goal) XP hoy · te faltan \(left) XP")
                .font(F.nunito(12.8, 800))
                .foregroundStyle(D.muted)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.vertical, 11)
        .padding(.horizontal, 13)
        .background(widgetBG)
    }

    private var leagueCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Ico(name: "trophy", size: 22, color: D.amberText)
                Text("Liga semanal").font(F.baloo(15.04, 700)).foregroundStyle(D.ink)
                Spacer(minLength: 0)
            }
            .padding(.bottom, 6)
            Text("\(progress.leagueName) · vas el nº 11 de 11\n\(progress.weekXp) XP esta semana")
                .font(F.nunito(12.8, 800))
                .foregroundStyle(D.muted)
                .fixedSize(horizontal: false, vertical: true)
            claimButton("Ver liga", enabled: true)
                .padding(.top, 9)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.vertical, 11)
        .padding(.horizontal, 13)
        .background(widgetBG)
    }

    private var missionCard: some View {
        let goal = max(1, progress.goal)
        let xp = min(progress.dayXp, goal)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Ico(name: "star", size: 22, color: D.amberText)
                Text("Misión de hoy").font(F.baloo(15.04, 700)).foregroundStyle(D.ink)
                Spacer(minLength: 0)
            }
            .padding(.bottom, 6)
            HStack(alignment: .top, spacing: 10) {
                WylImg(name: "mujer-turquesa-01-saludo-finished", size: 46, folder: "personajes/mujer-turquesa")
                VStack(alignment: .leading, spacing: 0) {
                    Text("Gana \(goal) XP (tu meta)")
                        .font(F.nunito(16, 700))
                        .foregroundStyle(D.ink)
                    Bar(value: Double(xp) / Double(goal))
                        .padding(.top, 6)
                    Text("\(xp) / \(goal) · recompensa 20 gemas")
                        .font(F.nunito(12.8, 800))
                        .foregroundStyle(D.muted)
                        .padding(.top, 6)
                }
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 11)
        .padding(.horizontal, 13)
        .background(widgetBG)
    }

    private var challengeCard: some View {
        let goal = max(1, progress.goal)
        let done = progress.dayXp >= goal
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Ico(name: "chest", size: 22, color: D.amberText)
                Text("Desafío diario").font(F.baloo(15.04, 700)).foregroundStyle(D.ink)
                Spacer(minLength: 0)
            }
            .padding(.bottom, 6)
            HStack(alignment: .top, spacing: 10) {
                WylImg(name: "trofeo", size: 46)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Completa tu meta de \(goal) XP")
                        .font(F.nunito(16, 700))
                        .foregroundStyle(D.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Llevas \(progress.dayXp) XP. Al llegar a \(goal) XP te esperan 15 gemas.")
                        .font(F.nunito(12.8, 800))
                        .foregroundStyle(D.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 6)
                }
                Spacer(minLength: 0)
                claimButton("Cobrar 15", enabled: done)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 11)
        .padding(.horizontal, 13)
        .background(widgetBG)
    }

    private var widgetBG: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(D.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(D.line, lineWidth: 2)
            )
            .shadow(color: D.line, radius: 0, x: 0, y: 4)
    }

    private func claimButton(_ title: String, enabled: Bool) -> some View {
        Button {} label: {
            Text(title.uppercased())
                .font(F.nunito(12, 900))
                .tracking(0.06 * 12)
                .foregroundStyle(enabled ? D.ink : Color(hex: 0xAFAFAF))
                .padding(.vertical, 8)
                .padding(.horizontal, 11)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(enabled ? D.yellow : D.surface2)
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    // MARK: - Etapa

    private var etapaBar: some View {
        HStack(spacing: 8) {
            if let etapa = course.etapa(progress.etapa) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Etapa \(etapa.n) · \(etapa.cefr)")
                        .font(F.nunito(13.12, 900))
                        .tracking(0.08 * 13.12)
                        .foregroundStyle(D.muted)
                    Text(etapa.name)
                        .font(F.nunito(15.2, 700))
                        .tracking(0.08 * 15.2)
                        .foregroundStyle(D.ink)
                }
            }
            Spacer(minLength: 0)
            Button {} label: {
                Text("CAMBIAR ETAPA")
                    .font(F.nunito(12.48, 900))
                    .tracking(0.05 * 12.48)
                    .foregroundStyle(D.amberText)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(D.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(D.line, lineWidth: 2)
                            )
                            .shadow(color: D.line, radius: 0, x: 0, y: 4)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 2)
        .padding(.horizontal, 2)
        .padding(.bottom, 8)
    }

    private func stageBanner(_ etapa: Etapa) -> some View {
        let col = D.stage[min(max(etapa.n - 1, 0), D.stage.count - 1)]
        let done = etapa.s.filter { progress.isDone(etapa.n, $0.n) }.count
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Etapa \(etapa.n) · \(etapa.cefr)")
                    .font(F.nunito(12.48, 900))
                    .tracking(0.12 * 12.48)
                    .opacity(0.8)
                Text(etapa.name)
                    .font(F.baloo(20.48, 700))
                Text("\(etapa.count) secciones · \(done) completadas")
                    .font(F.nunito(15.2, 800))
                    .opacity(0.85)
                    .padding(.top, 3)
            }
            .foregroundStyle(col.2)
            .frame(maxWidth: .infinity, alignment: .leading)
            WylImg(name: "saludo", size: 54)
        }
        .padding(.vertical, 13)
        .padding(.horizontal, 15)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(col.0)
                .shadow(color: D.ink.opacity(0.18), radius: 0, x: 0, y: 4)
        )
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private func stageActions(_ etapa: Etapa) -> some View {
        HStack(spacing: 10) {
            BigBtn(title: "Guía de gramática", icon: "book", kind: .ghost, fontSize: 12.8, padV: 9, padH: 12, fillWidth: true) {}
            BigBtn(title: "Test de la etapa", icon: "target", kind: .black, fontSize: 12.8, padV: 9, padH: 12, fillWidth: true) {}
        }
        .padding(.top, 12)
        .padding(.bottom, 2)
    }

    // MARK: - Camino

    private func path(_ etapa: Etapa) -> some View {
        let secs = etapa.s
        let firstOpen = secs.firstIndex { progress.isDone(etapa.n, $0.n) == false } ?? secs.count
        let col = D.stage[min(max(etapa.n - 1, 0), D.stage.count - 1)]
        return ZStack(alignment: .top) {
            Rectangle()
                .fill(D.line.opacity(0.75))
                .frame(width: 4)
                .padding(.top, 26)
                .padding(.bottom, 26)
            VStack(spacing: 0) {
                ForEach(Array(secs.enumerated()), id: \.element.id) { i, sec in
                    let st = state(etapa.n, sec.n)
                    let off = offsets[i % offsets.count] * scale
                    if st == .current && i == firstOpen {
                        VStack(spacing: 0) {
                            Text(progress.completed.isEmpty ? "EMPEZAR" : "SEGUIR")
                                .font(F.nunito(14.08, 900))
                                .tracking(0.08 * 14.08)
                                .foregroundStyle(D.amberText)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 16)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(D.surface)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .strokeBorder(D.line, lineWidth: 2)
                                        )
                                        .shadow(color: D.ink.opacity(0.12), radius: 0, x: 0, y: 4)
                                )
                        }
                        .padding(.bottom, 4)
                    }
                    VStack(spacing: 0) {
                        Button {
                            if st != .locked { onStart(etapa.n, sec.n) }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(st == .locked ? D.nodeGrey : col.0)
                                    .frame(width: 72, height: 64)
                                    .shadow(color: st == .locked ? D.nodeGreyDark : col.1, radius: 0, x: 0, y: 6)
                                Ico(name: st == .current ? "play" : (st == .done ? "check" : (sec.n % 5 == 0 ? "trophy" : "star")),
                                    size: 34,
                                    color: st == .locked ? D.nodeGreyText : col.2)
                            }
                            .overlay(
                                Circle()
                                    .strokeBorder(D.yellow.opacity(0.7), lineWidth: 4)
                                    .frame(width: 92, height: 84)
                                    .opacity(st == .current ? 1 : 0)
                            )
                            .overlay(alignment: .trailing) {
                                if st == .current && i == firstOpen {
                                    WylImg(name: "animo", size: 42)
                                        .offset(x: 44, y: -8)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        Text("\(sec.n). \(sec.t)")
                            .font(F.nunito(13.76, 800))
                            .foregroundStyle(D.muted)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 150)
                            .padding(.top, 10)
                    }
                    .offset(x: off)
                    .padding(.vertical, 11)
                    if sec.n % 5 == 0 {
                        let coff = offsets[(i + 4) % offsets.count] * scale
                        let claimed = progress.claimed.contains("e\(etapa.n)s\(sec.n)")
                        let claimable = st == .done && !claimed
                        VStack(spacing: 0) {
                            Button {
                                if claimable {
                                    _ = progress.claim("e\(etapa.n)s\(sec.n)")
                                    progress.addGems(10)
                                }
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(claimed ? D.nodeGrey : D.yellow)
                                        .frame(width: 72, height: 64)
                                        .shadow(color: claimed ? D.nodeGreyDark : D.yellowDark, radius: 0, x: 0, y: 6)
                                    Ico(name: "chest", size: 34, color: claimed ? D.nodeGreyText : D.ink)
                                }
                            }
                            .buttonStyle(.plain)
                            Text(claimed ? "Cofre abierto" : (claimable ? "¡Abrir cofre!" : "Completa la sección \(sec.n)"))
                                .font(F.nunito(13.76, 800))
                                .foregroundStyle(D.muted)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 150)
                                .padding(.top, 10)
                        }
                        .offset(x: coff)
                        .padding(.vertical, 11)
                    }
                    if i == 3 {
                        HStack(spacing: 10) {
                            WylImg(name: "animo", size: 74)
                            SpeechBubble(text: "«Hello! Toca la primera sección y empezamos. Yo pongo los ronroneos.»")
                        }
                        .padding(.top, 12)
                        .padding(.bottom, 2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
        .padding(.top, 26)
        .padding(.bottom, 6)
    }

    private enum NodeState { case done, current, locked }

    private func state(_ e: Int, _ s: Int) -> NodeState {
        if progress.isDone(e, s) { return .done }
        if s == 1 || progress.isDone(e, s - 1) { return .current }
        return .locked
    }
}
