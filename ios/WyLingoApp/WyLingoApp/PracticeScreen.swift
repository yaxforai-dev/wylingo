import SwiftUI

/// La pantalla de Práctica, con las mismas tarjetas, textos y medidas que la web.
@MainActor
struct PracticeScreen: View {
    @EnvironmentObject var course: Course
    @EnvironmentObject var progress: Progress
    @State private var aiText = ""
    @State private var aiAnswer = ""
    @State private var flipped = false
    @State private var cardIndex = 0

    private var words: [Item] {
        guard let etapa = course.etapa(progress.etapa),
              let sec = etapa.s.first(where: { $0.n == progress.section }) ?? etapa.s.first else { return [] }
        return sec.v
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Práctica")
                    .font(F.baloo(27.2, 700))
                    .foregroundStyle(D.ink)
                    .padding(.top, 6)
                    .padding(.bottom, 4)
                Text("Repasa tus fallos, corre contrarreloj y escucha las palabras que ya son tuyas.")
                    .font(F.nunito(16, 700))
                    .foregroundStyle(D.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 20)

                VStack(spacing: 12) {
                    practiceCard("Repaso de fallos", progress.mistakes.isEmpty ? "Sin fallos pendientes" : "\(progress.mistakes.count) palabras esperando", "perro-08-escucha-finished", "personajes/perro")
                    practiceCard("Contrarreloj · 60 s", "Acierta todo lo que puedas", "mapache-02-celebracion-finished", "personajes/mapache")
                    practiceCard("Hablar en voz alta", "Con micrófono, como en Duolingo", "escucha", "wylson")
                    practiceCard("Test de nivel", "Descubre tu etapa ideal", "idea", "wylson")
                    practiceCard("Dictado", "Escucha la frase y escríbela", "auriculares", "wylson")
                    practiceCard("¿Verdadero o falso?", "¿Esa traducción es correcta?", "nino-azul-02-celebracion-finished", "personajes/nino-azul")
                    practiceCard("Tarjetas de memoria", "\(words.count) tarjetas te esperan hoy", "mujer-coral-01-saludo-finished", "personajes/mujer-coral")
                    practiceCard("Pronunciación por sonidos", "TH, SH, CH, -ED y más, en voz alta", "hombre-mostaza-08-escucha-finished", "personajes/hombre-mostaza")
                }
                .padding(.bottom, 22)

                aiTutor
                noHearts
                flashCards
                emptySection("Tus fallos", title: "Nada que repasar",
                             text: "Todavía no has fallado ninguna palabra. Cuando falles en una sección, aparecerá aquí para que la repases.",
                             img: "aplauso")
                emptySection("Palabras aprendidas", title: "Aún no hay palabras",
                             text: "Completa tu primera sección y su vocabulario aparecerá aquí para escucharlo y repasarlo.",
                             img: "saludo")
            }
            .padding(.horizontal, 14)
            .padding(.top, 2)
            .padding(.bottom, 28)
        }
        .background(D.bg)
    }

    private func practiceCard(_ title: String, _ sub: String, _ img: String, _ folder: String) -> some View {
        Button {} label: {
            HStack(spacing: 12) {
                WylImg(name: img, size: 58, folder: folder)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(F.nunito(16, 700)).foregroundStyle(D.ink)
                    Text(sub).font(F.nunito(13.6, 700)).foregroundStyle(D.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(D.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(D.line, lineWidth: 2)
                    )
                    .shadow(color: D.line, radius: 0, x: 0, y: 4)
            )
        }
        .buttonStyle(.plain)
    }

    private var aiTutor: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                WylImg(name: "idea", size: 58)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pregúntale a Wylson IA")
                        .font(F.baloo(20.8, 700))
                        .foregroundStyle(D.yellow)
                    Text("Escribe una palabra o frase en inglés y te la explica en español, con ejemplos y su audio.")
                        .font(F.nunito(14.72, 700))
                        .foregroundStyle(Color(hex: 0xE8E8E8))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            VStack(spacing: 10) {
                TextField("", text: $aiText, prompt: Text("Escribe en inglés…").foregroundStyle(Color(hex: 0xBDBDBD)))
                    .font(F.nunito(16, 800))
                    .foregroundStyle(.white)
                    .padding(.vertical, 13)
                    .padding(.horizontal, 15)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(hex: 0x2A2A2A))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Color(hex: 0x444444), lineWidth: 2)
                            )
                    )
                BigBtn(title: "Explicar", kind: .yellow, fontSize: 16, padV: 13, padH: 20, fillWidth: true) {
                    aiAnswer = lookUp(aiText)
                }
            }
            .padding(.top, 14)
            if !aiAnswer.isEmpty {
                Text(aiAnswer)
                    .font(F.nunito(15, 700))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 14)
            }
        }
        .padding(15)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(D.ink)
                .shadow(color: .black, radius: 0, x: 0, y: 5)
        )
        .padding(.bottom, 22)
    }

    /// Wylson IA sin clave: busca la palabra en el curso y te la lee.
    private func lookUp(_ text: String) -> String {
        let q = text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return "" }
        for etapa in course.etapas {
            for sec in etapa.s {
                for item in sec.v where item.text.lowercased() == q {
                    return "«\(item.text)» sale en la etapa \(etapa.n), sección \(sec.n) (\(sec.t)). Toca la tarjeta para oírlo."
                }
            }
        }
        return "«\(text)» no está en tu curso. Prueba con una palabra de las secciones que ya tienes."
    }

    private var noHearts: some View {
        HStack(spacing: 14) {
            WylImg(name: "animo", size: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text("Práctica sin corazones").font(F.nunito(16.32, 700)).foregroundStyle(D.ink)
                Text("Como el Duolingo Super: fallar no te quita vidas. Ideal para practicar tranquilo.")
                    .font(F.nunito(14.4, 800))
                    .foregroundStyle(D.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button {
                progress.noHearts.toggle()
                progress.save()
            } label: {
                Capsule()
                    .fill(progress.noHearts ? D.yellow : D.surface2)
                    .overlay(Capsule().strokeBorder(progress.noHearts ? D.yellowDark : D.line, lineWidth: 2))
                    .frame(width: 62, height: 36)
                    .overlay(alignment: progress.noHearts ? .trailing : .leading) {
                        Circle()
                            .fill(progress.noHearts ? D.ink : Color(hex: 0xAFAFAF))
                            .frame(width: 26, height: 26)
                            .padding(.horizontal, 4)
                    }
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(D.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(D.line, lineWidth: 2)
                )
                .shadow(color: D.line, radius: 0, x: 0, y: 4)
        )
        .padding(.bottom, 6)
    }

    private var flashCards: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionTitle("Tarjetas de hoy")
            if words.isEmpty {
                emptyCard(title: "Aún no hay tarjetas", text: "Abre una sección y sus palabras aparecerán aquí.", img: "saludo")
            } else {
                let item = words[min(cardIndex, words.count - 1)]
                HStack(spacing: 10) {
                    Text("Tarjeta \(min(cardIndex + 1, words.count)) de \(words.count)")
                        .font(F.nunito(16, 900)).foregroundStyle(D.ink)
                    Text("Nivel 1/6")
                        .font(F.nunito(13.12, 900))
                        .foregroundStyle(D.amberText)
                        .padding(.vertical, 2)
                        .padding(.horizontal, 11)
                        .background(Capsule().fill(D.yellowSoft))
                    Spacer(minLength: 0)
                }
                .padding(.bottom, 10)
                Button {
                    flipped.toggle()
                } label: {
                    VStack(spacing: 8) {
                        WylImg(name: "saludo", size: 92)
                        Text(flipped ? item.text : "bye")
                            .font(F.baloo(26.4, 700))
                            .foregroundStyle(D.ink)
                        Text(flipped ? "toca para volver" : "Toca para ver el significado")
                            .font(F.nunito(11.11, 800))
                            .foregroundStyle(D.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(22)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(D.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(D.line, lineWidth: 2)
                            )
                            .shadow(color: D.line, radius: 0, x: 0, y: 4)
                    )
                }
                .buttonStyle(.plain)
                HStack(spacing: 10) {
                    Button {
                        Audio.shared.play(item)
                    } label: {
                        HStack(spacing: 7) {
                            Ico(name: "speaker", size: 20, color: D.amberText)
                            Text("Escuchar").font(F.nunito(13.6, 900)).foregroundStyle(D.amberText)
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(D.surface)
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(D.line, lineWidth: 2))
                        )
                    }
                    .buttonStyle(.plain)
                    BigBtn(title: "Ver significado", kind: .yellow, fontSize: 16, padV: 15, padH: 26, fillWidth: true) {
                        flipped.toggle()
                        if flipped { cardIndex = (cardIndex + 1) % max(1, words.count) }
                    }
                }
                .padding(.top, 16)
            }
        }
    }

    private func emptySection(_ heading: String, title: String, text: String, img: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionTitle(heading)
            emptyCard(title: title, text: text, img: img)
        }
    }

    private func emptyCard(title: String, text: String, img: String) -> some View {
        VStack(spacing: 0) {
            WylImg(name: img, size: 150)
            Text(title)
                .font(F.baloo(20.8, 700))
                .foregroundStyle(D.ink)
                .padding(.top, 16)
                .padding(.bottom, 6)
            Text(text)
                .font(F.nunito(14.4, 700))
                .foregroundStyle(D.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
        .padding(.horizontal, 20)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(D.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(D.line, lineWidth: 2)
                )
                .shadow(color: D.line, radius: 0, x: 0, y: 4)
        )
    }

    private func sectionTitle(_ t: String) -> some View {
        Text(t)
            .font(F.baloo(20.8, 700))
            .foregroundStyle(D.ink)
            .padding(.top, 24)
            .padding(.bottom, 12)
    }
}
