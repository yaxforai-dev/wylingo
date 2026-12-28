import SwiftUI
import UIKit

// MARK: - Historia

/// La historia de la sección: se lee por frases (se van descubriendo al pulsar),
/// con su audio, y al final una pregunta de comprensión.
@MainActor
struct StoryView: View {
    @EnvironmentObject var course: Course
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    let etapa: Int
    let section: Int

    @State private var revealed = 1
    @State private var answered = false
    @State private var picked: String?

    private var data: (story: Item, sentences: [String], quiz: (String, [String]))? {
        guard let etapaData = course.etapa(etapa),
              let sectionData = etapaData.s.first(where: { $0.n == section }),
              let story = sectionData.st else { return nil }
        let sentences = splitSentences(story.text)
        let words = sectionData.v.filter { story.text.lowercased().contains($0.text.lowercased()) }
        let quizWord = words.first?.text ?? sectionData.v.first?.text ?? ""
        var options = [quizWord]
        for item in sectionData.v where options.count < 3 && item.text != quizWord {
            options.append(item.text)
        }
        return (story, sentences, (quizWord, options))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                head
                if let data {
                    ForEach(data.sentences.indices, id: \.self) { index in
                        let sentence = data.sentences[index]
                        if index < revealed {
                            HStack(alignment: .top, spacing: 10) {
                                Button {
                                    Audio.shared.play(id: data.story.id, text: sentence)
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(Theme.amberText)
                                        .padding(8)
                                        .background(Theme.yellowSoft, in: Circle())
                                }
                                .buttonStyle(.plain)
                                Text(sentence)
                                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                            }
                        }
                    }
                    if revealed < data.sentences.count {
                        Button("Seguir leyendo") { revealed += 1 }
                            .buttonStyle(BigButtonStyle(fill: Theme.surface2, shadow: Theme.line))
                    } else {
                        quiz(data)
                    }
                } else {
                    Text("Esta sección no trae historia en tu curso.")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }
                Button("Volver") { dismiss() }
                    .buttonStyle(BigButtonStyle(fill: Theme.surface2, shadow: Theme.line))
                    .padding(.top, 6)
            }
            .padding(18)
        }
        .background(Theme.bg)
    }

    private var head: some View {
        HStack(spacing: 12) {
            wylson("lectura")
            VStack(alignment: .leading, spacing: 3) {
                Text("Historia interactiva · Sección \(section)")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.muted)
                Text("Lee, escucha y responde")
                    .font(.system(size: 22, weight: .black, design: .rounded))
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func quiz(_ data: (story: Item, sentences: [String], quiz: (String, [String]))) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("¿Qué palabra aparece en la historia?")
                .font(.system(size: 17, weight: .black, design: .rounded))
            ForEach(data.quiz.1, id: \.self) { option in
                Button {
                    guard !answered else { return }
                    picked = option
                    answered = true
                    if option == data.quiz.0 {
                        progress.markDone(etapa, section, xp: 5)
                    }
                } label: {
                    HStack {
                        Text(option)
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                        Spacer()
                        if answered, option == data.quiz.0 {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.green)
                        } else if answered, option == picked {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.coral)
                        }
                    }
                    .padding(14)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.line, lineWidth: 2))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 6)
    }

    private func wylson(_ pose: String) -> some View {
        Group {
            if let path = Bundle.main.path(forResource: pose, ofType: "png", inDirectory: "wylson"),
               let image = UIImage(contentsOfFile: path) {
                Image(uiImage: image).resizable().scaledToFit().frame(width: 56, height: 56)
            }
        }
    }
}

// MARK: - Radio

@MainActor
struct RadioView: View {
    @EnvironmentObject var course: Course
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    let etapa: Int
    let section: Int

    @State private var showText = false
    @State private var answered = false
    @State private var picked: String?

    private var item: Item? {
        course.etapa(etapa)?.s.first { $0.n == section }?.rd
    }

    private var options: [String] {
        guard let sectionData = course.etapa(etapa)?.s.first(where: { $0.n == section }) else { return [] }
        return Array(sectionData.v.prefix(3)).map(\.text)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    if let path = Bundle.main.path(forResource: "auriculares", ofType: "png", inDirectory: "wylson"),
                       let image = UIImage(contentsOfFile: path) {
                        Image(uiImage: image).resizable().scaledToFit().frame(width: 56, height: 56)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Radio · Sección \(section)")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .textCase(.uppercase)
                            .foregroundStyle(Theme.muted)
                        Text("Escucha el programa")
                            .font(.system(size: 22, weight: .black, design: .rounded))
                    }
                    Spacer(minLength: 0)
                }

                if let item {
                    Button {
                        Audio.shared.play(item)
                    } label: {
                        Label("Reproducir", systemImage: "play.fill")
                    }
                    .buttonStyle(BigButtonStyle())

                    Button(showText ? "Ocultar el texto" : "Ver el texto") { showText = true }
                        .buttonStyle(BigButtonStyle(fill: Theme.surface2, shadow: Theme.line))

                    if showText {
                        Text(item.text)
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    Text("¿Qué palabra has oído?")
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .padding(.top, 6)

                    ForEach(options, id: \.self) { option in
                        Button {
                            guard !answered else { return }
                            picked = option
                            answered = true
                            progress.markDone(etapa, section, xp: 5)
                        } label: {
                            HStack {
                                Text(option)
                                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                                Spacer()
                                if answered, option == picked {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.green)
                                }
                            }
                            .padding(14)
                            .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Theme.line, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Text("Esta sección no trae radio en tu curso.")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }

                Button("Volver") { dismiss() }
                    .buttonStyle(BigButtonStyle(fill: Theme.surface2, shadow: Theme.line))
            }
            .padding(18)
        }
        .background(Theme.bg)
    }
}

// MARK: - Gramática

@MainActor
struct GrammarView: View {
    @EnvironmentObject var course: Course
    @Environment(\.dismiss) private var dismiss

    let etapa: Int
    let section: Int

    private var items: [Item] {
        course.etapa(etapa)?.s.first { $0.n == section }?.g ?? []
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    if let path = Bundle.main.path(forResource: "idea", ofType: "png", inDirectory: "wylson"),
                       let image = UIImage(contentsOfFile: path) {
                        Image(uiImage: image).resizable().scaledToFit().frame(width: 56, height: 56)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Etapa \(etapa) · Sección \(section)")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .textCase(.uppercase)
                            .foregroundStyle(Theme.muted)
                        Text("Guía de gramática")
                            .font(.system(size: 22, weight: .black, design: .rounded))
                    }
                    Spacer(minLength: 0)
                }

                if items.isEmpty {
                    Text("Esta sección no trae ejemplos de gramática.")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.muted)
                } else {
                    ForEach(items, id: \.id) { item in
                        Button {
                            Audio.shared.play(item)
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Theme.amberText)
                                Text(item.text)
                                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                            }
                            .padding(14)
                            .background(Theme.yellowSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button("Volver a la sección") { dismiss() }
                    .buttonStyle(BigButtonStyle(fill: Theme.surface2, shadow: Theme.line))
                    .padding(.top, 8)
            }
            .padding(18)
        }
        .background(Theme.bg)
    }
}

/// Parte el texto de una historia en frases, como hace la web.
func splitSentences(_ text: String) -> [String] {
    var out: [String] = []
    var current = ""
    for character in text {
        current.append(character)
        if character == "." || character == "!" || character == "?" {
            let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { out.append(trimmed) }
            current = ""
        }
    }
    let rest = current.trimmingCharacters(in: .whitespacesAndNewlines)
    if !rest.isEmpty { out.append(rest) }
    return out.isEmpty ? [text] : out
}

// MARK: - Texto

/// La hoja de texto: el texto de la sección entero, frase a frase con su audio,
/// y las palabras del texto para tocarlas.
@MainActor
struct TextSheetView: View {
    @EnvironmentObject var course: Course
    @Environment(\.dismiss) private var dismiss

    let etapa: Int
    let section: Int

    private var sectionData: Section? {
        course.etapa(etapa)?.s.first { $0.n == section }
    }

    private var text: Item? {
        sectionData?.st ?? sectionData?.rd
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    if let path = Bundle.main.path(forResource: "lectura", ofType: "png", inDirectory: "wylson"),
                       let image = UIImage(contentsOfFile: path) {
                        Image(uiImage: image).resizable().scaledToFit().frame(width: 56, height: 56)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Etapa \(etapa) · Sección \(section)")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .textCase(.uppercase)
                            .foregroundStyle(Theme.muted)
                        Text("El texto de la sección")
                            .font(.system(size: 22, weight: .black, design: .rounded))
                    }
                    Spacer(minLength: 0)
                }

                if let text {
                    let sentences = splitSentences(text.text)
                    ForEach(sentences.indices, id: \.self) { sentenceIndex in
                        let sentence = sentences[sentenceIndex]
                        HStack(alignment: .top, spacing: 10) {
                            Button {
                                Audio.shared.play(id: text.id, text: sentence)
                            } label: {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Theme.amberText)
                                    .padding(8)
                                    .background(Theme.yellowSoft, in: Circle())
                            }
                            .buttonStyle(.plain)
                            Text(sentence)
                                .font(.system(size: 17, weight: .heavy, design: .rounded))
                        }
                    }
                } else {
                    Text("Esta sección no trae texto largo.")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }

                if let items = sectionData?.allItems, !items.isEmpty {
                    Text("Palabras del texto")
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .padding(.top, 6)
                    ForEach(items.prefix(12), id: \.id) { item in
                        Button {
                            Audio.shared.play(item)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Theme.yellowDark)
                                Text(item.text)
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                                Spacer()
                            }
                            .padding(10)
                            .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button("Volver") { dismiss() }
                    .buttonStyle(BigButtonStyle(fill: Theme.surface2, shadow: Theme.line))
            }
            .padding(18)
        }
        .background(Theme.bg)
    }
}
