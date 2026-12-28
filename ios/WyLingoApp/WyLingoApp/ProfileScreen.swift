import SwiftUI

/// Perfil completo: estadísticas, habilidades, meta, reto, calendario, misiones,
/// ajustes, logros y reiniciar. Mismos textos y orden que la web.
@MainActor
struct ProfileScreen: View {
    @EnvironmentObject var course: Course
    @EnvironmentObject var progress: Progress
    @State private var confirmReset = false

    private var totalSections: Int { course.etapas.reduce(0) { $0 + $1.count } }
    private var doneSections: Int { progress.completed.count }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                head
                statgrid
                sectionTitle("Tus habilidades"); skills
                sectionTitle("Meta diaria de XP"); goalPicker
                sectionTitle("Reto del mes"); monthly
                sectionTitle("Calendario de racha"); calendar
                sectionTitle("Misiones de hoy"); missions(daily: true)
                sectionTitle("Misiones de la semana"); missions(daily: false)
                sectionTitle("Ajustes"); settings
                sectionTitle("Logros"); achievements
                resetBlock
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .background(D.bg)
    }

    private var head: some View {
        HStack(spacing: 13) {
            WylImg(name: "trofeo", size: 76)
            VStack(alignment: .leading, spacing: 0) {
                Text("Tu progreso").font(F.baloo(25.6, 700)).foregroundStyle(D.ink)
                Text("\(doneSections) de \(totalSections) secciones · racha de \(progress.streak) días")
                    .font(F.nunito(15.2, 800))
                    .foregroundStyle(D.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 3)
            }
            Spacer(minLength: 0)
        }
        .padding(.bottom, 22)
    }

    private var statgrid: some View {
        let items: [(String, String, String)] = [
            ("flame", "\(progress.streak)", "días de racha"),
            ("bolt", "\(progress.xp)", "XP total"),
            ("gem", "\(progress.gems)", "gemas"),
            ("book", "\(doneSections)/\(totalSections)", "secciones hechas"),
            ("shield", "Nº 11", "\(progress.leagueName) · \(progress.weekXp) XP/semana"),
            ("target", "\(progress.accuracy)%", "precisión · \(progress.correct) aciertos"),
            ("snow", "\(progress.freeze)", "congelaciones de racha"),
            ("clock", "\(progress.timedBest)", "récord contrarreloj"),
            ("crown", "0", "niveles legendarios"),
            ("heart", "\(progress.hearts)/5", "corazones"),
        ]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                HStack(spacing: 10) {
                    Ico(name: it.0, size: 30, color: D.amberText)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(it.1).font(F.nunito(18.88, 700)).foregroundStyle(D.ink)
                        Text(it.2)
                            .font(F.nunito(13.6, 800))
                            .foregroundStyle(D.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(D.surface)
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(D.line, lineWidth: 2))
                        .shadow(color: D.surface2, radius: 0, x: 0, y: 3)
                )
            }
        }
        .padding(.bottom, 18)
    }

    private var skills: some View {
        let defs: [(String, String, String)] = [
            ("escuchar", "Escuchar", "speaker"),
            ("hablar", "Hablar", "mic"),
            ("escribir", "Escribir", "book"),
            ("elegir", "Elegir y traducir", "target"),
            ("ordenar", "Ordenar frases", "star"),
            ("leer", "Leer e historias", "book"),
        ]
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(defs.enumerated()), id: \.offset) { _, d in
                let stat = progress.skills[d.0] ?? SkillStat()
                HStack(spacing: 10) {
                    Ico(name: d.2, size: 22, color: D.amberText)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(d.1).font(F.nunito(13.6, 900)).foregroundStyle(D.ink)
                            Spacer(minLength: 0)
                            Text(stat.total > 0 ? "\(stat.pct)% · \(stat.ok)/\(stat.total)" : "sin datos aún")
                                .font(F.nunito(12, 800))
                                .foregroundStyle(D.muted)
                        }
                        Bar(value: Double(stat.pct) / 100)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBG)
    }

    private var goalPicker: some View {
        HStack(spacing: 8) {
            ForEach([10, 20, 30, 50, 100], id: \.self) { g in
                Button {
                    progress.goal = g
                    progress.save()
                } label: {
                    Text("\(g)")
                        .font(F.nunito(14, 900))
                        .foregroundStyle(progress.goal == g ? D.ink : D.muted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(progress.goal == g ? D.yellow : D.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(progress.goal == g ? D.yellow : D.line, lineWidth: 2)
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var monthly: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Reto de \(monthName): practica 10 días")
                .font(F.nunito(16.32, 700))
                .foregroundStyle(D.ink)
            Bar(value: Double(min(progress.monthDaysPracticed, 10)) / 10)
            Text("\(progress.monthDaysPracticed) de 10 días este mes")
                .font(F.nunito(13.6, 800))
                .foregroundStyle(D.muted)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBG)
    }

    private var monthName: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.dateFormat = "MMMM"
        return f.string(from: Date()).lowercased()
    }

    private var calendar: some View {
        let days = calendarDays()
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(monthTitle).font(F.nunito(15.2, 700)).foregroundStyle(D.ink)
                Spacer(minLength: 0)
                Text("Racha: \(progress.streak) días").font(F.nunito(13.6, 800)).foregroundStyle(D.muted)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, d in
                    if d == 0 {
                        Color.clear.frame(height: 30)
                    } else {
                        let key = dayKey(d)
                        let on = progress.days[key] == true
                        Text("\(d)")
                            .font(F.nunito(12, 800))
                            .foregroundStyle(on ? .white : D.muted)
                            .frame(maxWidth: .infinity)
                            .frame(height: 30)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(on ? D.green : D.surface2)
                            )
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBG)
    }

    private var monthTitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.dateFormat = "MMMM 'de' yyyy"
        return f.string(from: Date())
    }

    private func calendarDays() -> [Int] {
        let cal = Calendar.current
        let now = Date()
        guard let range = cal.range(of: .day, in: .month, for: now),
              let first = cal.date(from: cal.dateComponents([.year, .month], from: now)) else { return [] }
        let weekday = (cal.component(.weekday, from: first) + 5) % 7
        var out = Array(repeating: 0, count: weekday)
        out += Array(1...range.count)
        return out
    }

    private func dayKey(_ day: Int) -> String {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: Date())
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, day)
    }

    private func missions(daily: Bool) -> some View {
        let rows: [(String, Int, Int, Int)] = daily
            ? [("Gana \(progress.goal) XP (tu meta)", progress.dayXp, progress.goal, 20),
               ("Completa 1 sección", progress.daySections, 1, 15),
               ("Haz 1 práctica (fallos o contrarreloj)", 0, 1, 10)]
            : [("Gana 300 XP esta semana", progress.weekXp, 300, 30),
               ("Completa 5 secciones", progress.weekSections, 5, 25),
               ("Acierta 80 ejercicios", progress.weekCorrect, 80, 25),
               ("Haz 2 secciones perfectas", progress.weekPerfect, 2, 20),
               ("Habla en voz alta 5 veces", 0, 5, 20)]
        return VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { i, r in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(r.0).font(F.nunito(15, 700)).foregroundStyle(D.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Bar(value: Double(min(r.1, r.2)) / Double(max(1, r.2)))
                        Text("\(min(r.1, r.2)) / \(r.2) · recompensa \(r.3) gemas")
                            .font(F.nunito(12.8, 800))
                            .foregroundStyle(D.muted)
                    }
                    Spacer(minLength: 0)
                    if r.1 >= r.2 {
                        Text("COBRAR")
                            .font(F.nunito(12, 900))
                            .foregroundStyle(D.ink)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 11)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(D.yellow))
                    }
                }
                .padding(.vertical, 10)
                if i < rows.count - 1 { Rectangle().fill(D.line).frame(height: 2) }
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBG)
    }

    private var settings: some View {
        VStack(spacing: 0) {
            settingRow("Sonidos", "Aciertos, fallos, cofres y celebraciones.", on: progress.sound) {
                progress.sound.toggle(); progress.save()
            }
            Rectangle().fill(D.line).frame(height: 2)
            settingRow("Ejercicios de hablar", "Usa el micrófono cuando el navegador lo permita.", on: progress.mic) {
                progress.mic.toggle(); progress.save()
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBG)
    }

    private func settingRow(_ title: String, _ sub: String, on: Bool, toggle: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(F.nunito(16, 700)).foregroundStyle(D.ink)
                Text(sub).font(F.nunito(13.6, 700)).foregroundStyle(D.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button(action: toggle) {
                Capsule()
                    .fill(on ? D.yellow : D.surface2)
                    .overlay(Capsule().strokeBorder(on ? D.yellowDark : D.line, lineWidth: 2))
                    .frame(width: 62, height: 36)
                    .overlay(alignment: on ? .trailing : .leading) {
                        Circle().fill(on ? D.ink : Color(hex: 0xAFAFAF))
                            .frame(width: 26, height: 26)
                            .padding(.horizontal, 4)
                    }
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 10)
    }

    private var achievements: some View {
        let rows: [(String, String, Int, Int)] = [
            ("Explorador", "Completa secciones del curso", doneSections, 1),
            ("Perfeccionista", "Termina secciones sin un solo fallo", progress.perfect, 1),
            ("Racha felina", "Mantén tu racha de días", progress.streak, 2),
            ("Cazador de XP", "Acumula XP en total", progress.xp, 100),
            ("Leyenda", "Supera niveles legendarios", 0, 1),
            ("Cuentacuentos", "Completa historias interactivas", 0, 1),
            ("Locutor", "Escucha radios WyLingo completas", 0, 1),
            ("Curso completo", "Completa las \(totalSections) secciones", doneSections, 100),
        ]
        return VStack(spacing: 10) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(r.2 >= r.3 ? D.yellow : D.surface2)
                        Ico(name: "medal", size: 26, color: r.2 >= r.3 ? D.amberText : Color(hex: 0xAFAFAF))
                    }
                    .frame(width: 44, height: 44)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(r.0).font(F.nunito(15.2, 700)).foregroundStyle(D.ink)
                        Text(r.1).font(F.nunito(13.6, 700)).foregroundStyle(D.muted)
                        Bar(value: Double(min(r.2, r.3)) / Double(max(1, r.3)), height: 10)
                        Text("\(min(r.2, r.3)) / \(r.3) para el siguiente nivel")
                            .font(F.nunito(12, 800))
                            .foregroundStyle(D.muted)
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(cardBG)
            }
        }
    }

    private var resetBlock: some View {
        VStack(spacing: 10) {
            Text("Tu progreso se guarda en este dispositivo.")
                .font(F.nunito(13.6, 700))
                .foregroundStyle(D.muted)
            Button {
                confirmReset = true
            } label: {
                Text("REINICIAR PROGRESO")
                    .font(F.nunito(14, 900))
                    .tracking(0.06 * 14)
                    .foregroundStyle(D.coralDark)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(D.surface)
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(D.line, lineWidth: 2))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 24)
        .alert("¿Reiniciar todo el progreso?", isPresented: $confirmReset) {
            Button("Reiniciar", role: .destructive) { progress.reset() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Se borran XP, gemas, racha, secciones hechas y fallos. No se puede deshacer.")
        }
    }

    private var cardBG: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(D.surface)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(D.line, lineWidth: 2))
            .shadow(color: D.surface2, radius: 0, x: 0, y: 3)
    }

    private func sectionTitle(_ t: String) -> some View {
        Text(t)
            .font(F.baloo(20.8, 700))
            .foregroundStyle(D.ink)
            .padding(.top, 24)
            .padding(.bottom, 12)
    }
}
