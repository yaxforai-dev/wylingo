import SwiftUI
import UIKit
import AVFoundation
import Speech
import Combine

// MARK: - Piezas comunes

func artImage(_ folder: String, _ file: String) -> UIImage? {
    guard let path = Bundle.main.path(forResource: file, ofType: "png", inDirectory: folder) else { return nil }
    return UIImage(contentsOfFile: path)
}

struct Art: View {
    let folder: String
    let file: String
    var size: CGFloat = 44

    var body: some View {
        if let img = artImage(folder, file) {
            Image(uiImage: img)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
        } else {
            Color.clear.frame(width: size, height: size)
        }
    }
}

struct Folk {
    let id: String
    let name: String
}

let CHARS: [Folk] = [
    Folk(id: "mujer-rubia", name: "La rubia"),
    Folk(id: "mujer-lavanda", name: "La lavanda"),
    Folk(id: "mujer-coral", name: "La coral"),
    Folk(id: "mujer-turquesa", name: "La turquesa"),
    Folk(id: "hombre-morado", name: "El morado"),
    Folk(id: "hombre-mostaza", name: "El mostaza"),
    Folk(id: "senor-bigote", name: "Señor Bigote"),
    Folk(id: "nino-azul", name: "El niño azul"),
    Folk(id: "perro", name: "El perro"),
    Folk(id: "mapache", name: "El mapache")
]

func poseFile(_ ch: Folk, _ kind: String = "saludo") -> String {
    let names = ["saludo": "01-saludo", "celebracion": "02-celebracion", "triste": "05-triste", "escucha": "08-escucha"]
    let file = names[kind] ?? "01-saludo"
    return "\(ch.id)-\(file)-finished"
}

func charAt(_ i: Int) -> Folk {
    let n = CHARS.count
    return CHARS[((i % n) + n) % n]
}

/// Todas las palabras del curso, sin repetir, para las prácticas.
@MainActor
enum WordCache {
    static var words: [Item] = []
    static var sentences: [Item] = []
    static var loaded = false

    static func load(_ course: Course) {
        guard !loaded else { return }
        loaded = true
        var seen = Set<String>()
        for etapa in course.etapas {
            for section in etapa.s {
                for item in section.allItems where !seen.contains(item.id) {
                    seen.insert(item.id)
                    words.append(item)
                }
                if let st = section.st { sentences.append(st) }
            }
        }
    }
}

struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 18, weight: .black, design: .rounded))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct OptionRow: View {
    let text: String
    let state: Int   // 0 = nada, 1 = bien, 2 = mal

    var body: some View {
        Text(text)
            .font(.system(size: 16, weight: .heavy, design: .rounded))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(state == 1 ? Theme.greenSoft : (state == 2 ? Theme.redSoft : Theme.surface2),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(state == 0 ? Theme.line : (state == 1 ? Theme.green : Theme.coral), lineWidth: 2))
    }
}

// MARK: - Práctica

@MainActor
struct PracticeView: View {
    @EnvironmentObject var course: Course
    @EnvironmentObject var progress: Progress

    @State private var showMistakes = false
    @State private var showTimed = false
    @State private var showSpeak = false
    @State private var showPlacement = false
    @State private var showDictation = false
    @State private var showTrueFalse = false
    @State private var showFlash = false
    @State private var showSounds = false
    @State private var tutorWord = ""
    @State private var tutorAnswer: [String] = []

    private var cards: [(String, String, String, String, Int)] {
        [
            ("Repaso de fallos", progress.mistakes.isEmpty ? "Sin fallos pendientes" : "\(progress.mistakes.count) palabras te esperan", "mujer-rubia", "01-saludo", 0),
            ("Contrarreloj · 60 s", progress.timedBest > 0 ? "Tu récord: \(progress.timedBest)" : "Acierta todo lo que puedas", "mujer-lavanda", "01-saludo", 1),
            ("Hablar en voz alta", "Con micrófono, como en Duolingo", "mujer-coral", "01-saludo", 2),
            ("Test de nivel", progress.placementEtapa > 0 ? "Tu nivel: Etapa \(progress.placementEtapa) · \(progress.placementScore)%" : "Descubre tu etapa ideal", "mujer-turquesa", "01-saludo", 3),
            ("Dictado", "Escucha la frase y escríbela", "hombre-morado", "01-saludo", 4),
            ("¿Verdadero o falso?", "¿Esa palabra es la que suena?", "hombre-mostaza", "01-saludo", 5),
            ("Tarjetas de memoria", "Repetición espaciada, como Anki", "senor-bigote", "01-saludo", 6),
            ("Pronunciación por sonidos", "TH, SH, CH, -ED y más, en voz alta", "nino-azul", "01-saludo", 7)
        ]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Práctica")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .padding(.top, 12)
                Text("Repasa tus fallos, corre contrarreloj y escucha las palabras que ya son tuyas.")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.muted)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(cards.indices, id: \.self) { cardIndex in
                        let card = cards[cardIndex]
                        Button {
                            open(card.4)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Art(folder: "personajes", file: poseFile(Folk(id: card.2, name: ""), card.3), size: 54)
                                Text(card.0)
                                    .font(.system(size: 15, weight: .black, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                                    .multilineTextAlignment(.leading)
                                Text(card.1)
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.muted)
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
                            .padding(12)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                tutorCard

                noHeartsCard

                SectionTitle(text: "Tarjetas de hoy")
                Button {
                    showFlash = true
                } label: {
                    HStack(spacing: 12) {
                        Art(folder: "wylson", file: "lectura", size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(max(1, progress.learned.count)) tarjetas en tu mazo")
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                            Text("Repaso espaciado de las palabras que ya has visto")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                    }
                    .padding(14)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)

                SectionTitle(text: "Tus fallos")
                if progress.mistakes.isEmpty {
                    Text("Ninguno. Cuando falles algo, aparecerá aquí para repasarlo.")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.muted)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else {
                    ForEach(Array(progress.mistakes.prefix(8)), id: \.self) { id in
                        Button {
                            Audio.shared.play(id: id)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "speaker.wave.2.fill").foregroundStyle(Theme.amberText)
                                Text(WordCache.words.first { $0.id == id }?.text ?? id)
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                                Spacer()
                            }
                            .padding(12)
                            .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                SectionTitle(text: "Palabras aprendidas")
                Text("\(progress.learned.count) palabras guardadas de tus lecciones.")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.muted)
                    .padding(.bottom, 20)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 110)
        }
        .background(Theme.bg)
        .onAppear { WordCache.load(course) }
        .sheet(isPresented: $showMistakes) { MistakeReviewView().environmentObject(progress) }
        .sheet(isPresented: $showTimed) { TimedQuizView().environmentObject(progress) }
        .sheet(isPresented: $showSpeak) { SpeakView().environmentObject(progress) }
        .sheet(isPresented: $showPlacement) { PlacementView().environmentObject(progress).environmentObject(course) }
        .sheet(isPresented: $showDictation) { DictationView().environmentObject(progress) }
        .sheet(isPresented: $showTrueFalse) { TrueFalseView().environmentObject(progress) }
        .sheet(isPresented: $showFlash) { FlashcardsView().environmentObject(progress) }
        .sheet(isPresented: $showSounds) { SoundsView().environmentObject(progress) }
    }

    private func open(_ i: Int) {
        switch i {
        case 0: showMistakes = true
        case 1: showTimed = true
        case 2: showSpeak = true
        case 3: showPlacement = true
        case 4: showDictation = true
        case 5: showTrueFalse = true
        case 6: showFlash = true
        default: showSounds = true
        }
    }

    private var tutorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Art(folder: "wylson", file: "idea", size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pregúntale a Wylson IA")
                        .font(.system(size: 16, weight: .black, design: .rounded))
                    Text("Escribe una palabra o frase en inglés y te la busco en el curso, con su audio.")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }
            }
            HStack(spacing: 8) {
                TextField("Ej.: break the ice, actually…", text: $tutorWord)
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(12)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Button("Explicar") { askTutor() }
                    .buttonStyle(BigButtonStyle())
                    .frame(width: 110)
            }
            ForEach(tutorAnswer, id: \.self) { line in
                Text(line)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Theme.yellowSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }

    private func askTutor() {
        let query = tutorWord.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return }
        WordCache.load(course)
        var found: [String] = []
        var firstItem: Item? = nil
        for item in WordCache.words where item.text.lowercased().contains(query) {
            found.append(item.text)
            if firstItem == nil { firstItem = item }
            if found.count >= 4 { break }
        }
        if found.isEmpty {
            tutorAnswer = ["No está en el curso todavía: «\(query)». Prueba con una palabra de tus secciones."]
        } else {
            tutorAnswer = found.map { "«\($0)» está en el curso. Toca su audio para oírla con la voz del curso." }
            Audio.shared.play(firstItem)
        }
    }

    private var noHeartsCard: some View {
        HStack(spacing: 12) {
            Art(folder: "wylson", file: "animo", size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Práctica sin corazones\(progress.noHearts ? " · activada" : "")")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                Text("Como el Duolingo Super: fallar no te quita vidas. Ideal para practicar sin miedo.")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Toggle("", isOn: Binding(get: { progress.noHearts }, set: { v in progress.noHearts = v; progress.save() }))
                .labelsHidden()
                .tint(Theme.green)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }
}

// MARK: - El oído (micrófono + reconocimiento)

final class Ear: ObservableObject {
    @Published var heard = ""
    @Published var status = "Toca el micrófono y di la frase."
    @Published var listening = false

    private var recorder: AVAudioRecorder?
    private var fileURL: URL?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

    func start() {
        heard = ""
        status = "Pidiendo permiso…"
        SFSpeechRecognizer.requestAuthorization { auth in
            DispatchQueue.main.async {
                guard auth == .authorized else {
                    self.status = "Sin permiso para reconocer voz. Actívalo en Ajustes."
                    return
                }
                AVAudioSession.sharedInstance().requestRecordPermission { ok in
                    DispatchQueue.main.async {
                        guard ok else {
                            self.status = "Sin permiso de micrófono. Actívalo en Ajustes."
                            return
                        }
                        self.record()
                    }
                }
            }
        }
    }

    private func record() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.record, mode: .measurement, options: [.duckOthers])
        try? session.setActive(true)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("wylingo-speak.m4a")
        fileURL = url
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        recorder = try? AVAudioRecorder(url: url, settings: settings)
        recorder?.record()
        listening = true
        status = "Escuchando… habla ahora."
    }

    func stop() {
        recorder?.stop()
        recorder = nil
        listening = false
        guard let fileURL = self.fileURL else {
            status = "No se grabó nada."
            return
        }
        status = "Escuchando lo que has dicho…"
        let request = SFSpeechURLRecognitionRequest(url: fileURL)
        request.shouldReportPartialResults = false
        recognizer?.recognitionTask(with: request) { result, _ in
            DispatchQueue.main.async {
                if let result = result {
                    self.heard = result.bestTranscription.formattedString
                    self.status = "Has dicho: «\(self.heard)»"
                } else {
                    self.status = "No te he entendido. Prueba otra vez."
                }
            }
        }
    }
}

func cleanWords(_ text: String) -> [String] {
    let lower = text.lowercased()
    let allowed = lower.map { ch -> Character in
        if ch.isLetter || ch == " " || ch == "'" { return ch }
        return " "
    }
    let joined = String(allowed)
    return joined.split(separator: " ").map { String($0) }
}

func similarity(_ said: String, _ target: String) -> Int {
    let a = Set(cleanWords(said))
    let b = Set(cleanWords(target))
    guard !b.isEmpty else { return 0 }
    return Int((Double(a.intersection(b).count) / Double(b.count) * 100).rounded())
}

// MARK: - Cabecera de las prácticas

struct PracticeHeader: View {
    let title: String
    let subtitle: String
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                Text(subtitle)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Button {
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(Theme.ink)
                    .padding(10)
                    .background(Theme.surface2, in: Circle())
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Repaso de fallos

@MainActor
struct MistakeReviewView: View {
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    @State private var pool: [Item] = []
    @State private var current: Item?
    @State private var options: [Item] = []
    @State private var chosen: String?
    @State private var right = 0
    @State private var done = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PracticeHeader(title: "Repaso de fallos", subtitle: "\(right) bien de \(pool.count)") { dismiss() }

                if pool.isEmpty {
                    Text("No tienes fallos guardados. Cuando falles una palabra en una lección, la traigo aquí.")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.muted)
                } else if done {
                    Text("Repaso terminado: \(right) de \(pool.count).")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                    Button("Volver") { dismiss() }
                        .buttonStyle(BigButtonStyle())
                } else if let current = current {
                    Button {
                        Audio.shared.play(current)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 84, height: 70)
                            .background(Theme.yellow, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    ForEach(options, id: \.id) { option in
                        Button {
                            pick(option)
                        } label: {
                            OptionRow(text: option.text, state: state(option))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
        }
        .background(Theme.bg)
        .onAppear(perform: start)
    }

    private func state(_ option: Item) -> Int {
        guard let chosen = chosen else { return 0 }
        if option.text == chosen { return option.id == current?.id ? 1 : 2 }
        if option.id == current?.id { return 1 }
        return 0
    }

    private func start() {
        let items = progress.mistakes.compactMap { id in WordCache.words.first { $0.id == id } }
        pool = items.isEmpty ? Array(WordCache.words.shuffled().prefix(6)) : items
        next()
    }

    private func next() {
        guard let item = pool.first(where: { $0.id != current?.id }) ?? pool.first else {
            done = true
            return
        }
        current = item
        chosen = nil
        var opts = WordCache.words.filter { $0.text != item.text }.shuffled().prefix(3).map { $0 }
        opts.append(item)
        options = opts.shuffled()
        Audio.shared.play(item)
    }

    private func pick(_ option: Item) {
        guard chosen == nil, let current = current else { return }
        chosen = option.text
        let ok = option.id == current.id
        progress.record(ok: ok, skill: "escuchar")
        if ok {
            right += 1
            progress.clearMistake(current.id)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { next() }
        } else {
            progress.markMistake(current.id)
        }
    }
}

// MARK: - Contrarreloj

@MainActor
struct TimedQuizView: View {
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    @State private var pool: [Item] = []
    @State private var current: Item?
    @State private var options: [Item] = []
    @State private var chosen: String?
    @State private var score = 0
    @State private var left = 60
    @State private var over = false

    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PracticeHeader(title: "Contrarreloj · 60 s", subtitle: "\(score) aciertos · \(left) s") { dismiss() }

                if over {
                    Text("Se acabó. \(score) aciertos. Tu récord: \(progress.timedBest).")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                    Button("Volver") { dismiss() }
                        .buttonStyle(BigButtonStyle())
                } else if let current = current {
                    Button {
                        Audio.shared.play(current)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 84, height: 70)
                            .background(Theme.yellow, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    ForEach(options, id: \.id) { option in
                        Button {
                            pick(option)
                        } label: {
                            OptionRow(text: option.text, state: state(option))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
        }
        .background(Theme.bg)
        .onAppear(perform: start)
        .onReceive(tick) { _ in
            guard !over else { return }
            if left > 0 { left -= 1 }
            if left <= 0 {
                over = true
                if score > progress.timedBest {
                    progress.timedBest = score
                    progress.save()
                }
            }
        }
    }

    private func state(_ option: Item) -> Int {
        guard let chosen = chosen else { return 0 }
        if option.text == chosen { return option.id == current?.id ? 1 : 2 }
        if option.id == current?.id { return 1 }
        return 0
    }

    private func start() {
        pool = Array(WordCache.words.shuffled().prefix(40))
        next()
    }

    private func next() {
        guard !pool.isEmpty else {
            over = true
            return
        }
        let item = pool.removeFirst()
        current = item
        chosen = nil
        var opts = WordCache.words.filter { $0.text != item.text }.shuffled().prefix(3).map { $0 }
        opts.append(item)
        options = opts.shuffled()
        Audio.shared.play(item)
    }

    private func pick(_ option: Item) {
        guard chosen == nil, let current = current else { return }
        chosen = option.text
        let ok = option.id == current.id
        progress.record(ok: ok, skill: "escuchar")
        if ok { score += 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { next() }
    }
}

// MARK: - Dictado

@MainActor
struct DictationView: View {
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    @State private var pool: [Item] = []
    @State private var current: Item?
    @State private var typed = ""
    @State private var feedback: Bool?
    @State private var right = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PracticeHeader(title: "Dictado", subtitle: "\(right) bien") { dismiss() }

                if let current = current {
                    Button {
                        Audio.shared.play(current)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "speaker.wave.2.fill")
                            Text("Escuchar la frase")
                                .font(.system(size: 16, weight: .heavy, design: .rounded))
                        }
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Theme.yellow, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    TextField("Escribe lo que oyes", text: $typed, axis: .vertical)
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .padding(14)
                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    if let feedback = feedback {
                        Text(feedback ? "¡Perfecto!" : "Era: \(current.text)")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(feedback ? Theme.greenDark : Theme.coralDark)
                    }

                    Button(feedback == nil ? "Comprobar" : "Siguiente") {
                        check(current)
                    }
                    .buttonStyle(BigButtonStyle())
                    .disabled(typed.trimmingCharacters(in: .whitespaces).isEmpty)
                } else {
                    Text("No hay frases para dictar todavía.")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }
            }
            .padding(18)
        }
        .background(Theme.bg)
        .onAppear(perform: start)
    }

    private func start() {
        let sentences = WordCache.sentences
        pool = Array((sentences.isEmpty ? WordCache.words : sentences).shuffled().prefix(10))
        current = pool.first
        if let current = current { Audio.shared.play(current) }
    }

    private func check(_ item: Item) {
        if let feedback = feedback {
            if feedback { right += 1 }
            pool.removeAll { $0.id == item.id }
            current = pool.first
            typed = ""
            self.feedback = nil
            if let current = current { Audio.shared.play(current) }
            return
        }
        let ok = typed.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            == item.text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        feedback = ok
        progress.record(ok: ok, skill: "escribir")
        if ok { progress.markLearned([item.id]) } else { progress.markMistake(item.id) }
    }
}

// MARK: - Verdadero o falso

@MainActor
struct TrueFalseView: View {
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    @State private var pool: [Item] = []
    @State private var said: Item?
    @State private var shown: Item?
    @State private var answer: Bool?
    @State private var right = 0
    @State private var count = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PracticeHeader(title: "¿Verdadero o falso?", subtitle: "\(right) de \(count)") { dismiss() }

                if let said = said, let shown = shown {
                    Button {
                        Audio.shared.play(said)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 84, height: 70)
                            .background(Theme.yellow, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Text("¿Se ha dicho «\(shown.text)»?")
                        .font(.system(size: 18, weight: .black, design: .rounded))

                    HStack(spacing: 12) {
                        Button("Sí") { judge(true) }
                            .buttonStyle(BigButtonStyle(fill: Theme.green, shadow: Theme.greenDark, textColor: .white))
                        Button("No") { judge(false) }
                            .buttonStyle(BigButtonStyle(fill: Theme.coral, shadow: Theme.coralDark, textColor: .white))
                    }

                    if let answer = answer {
                        Text(answer ? "¡Correcto!" : "Era \(said.text == shown.text ? "verdadero" : "falso").")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(answer ? Theme.greenDark : Theme.coralDark)
                        Button("Siguiente") { next() }
                            .buttonStyle(BigButtonStyle())
                    }
                }
            }
            .padding(18)
        }
        .background(Theme.bg)
        .onAppear(perform: start)
    }

    private func start() {
        pool = Array(WordCache.words.shuffled().prefix(12))
        next()
    }

    private func next() {
        guard !pool.isEmpty else {
            dismiss()
            return
        }
        let item = pool.removeFirst()
        said = item
        if Bool.random() {
            shown = item
        } else {
            shown = WordCache.words.filter { $0.text != item.text }.randomElement()
        }
        answer = nil
        Audio.shared.play(item)
    }

    private func judge(_ yes: Bool) {
        guard answer == nil, let said = said, let shown = shown else { return }
        let truth = said.text == shown.text
        let ok = yes == truth
        answer = ok
        count += 1
        if ok { right += 1 }
        progress.record(ok: ok, skill: "escuchar")
    }
}

// MARK: - Tarjetas de memoria

@MainActor
struct FlashcardsView: View {
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    @State private var deck: [Item] = []
    @State private var index = 0
    @State private var revealed = false
    @State private var known = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PracticeHeader(title: "Tarjetas de memoria", subtitle: "\(known) sabidas de \(deck.count)") { dismiss() }

                if deck.isEmpty {
                    Text("Completa una sección y sus palabras se convertirán en tarjetas.")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.muted)
                } else if index >= deck.count {
                    Text("¡Mazo terminado! Las que fallaste vuelven hoy; las que sabes, en unos días.")
                        .font(.system(size: 16, weight: .black, design: .rounded))
                    Button("Volver") { dismiss() }
                        .buttonStyle(BigButtonStyle())
                } else {
                    let card = deck[index]
                    VStack(spacing: 14) {
                        Text(revealed ? card.text : "¿Qué palabra es?")
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: 120)
                            .padding(18)
                            .background(Theme.yellowSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        Button {
                            Audio.shared.play(card)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "speaker.wave.2.fill")
                                Text("Oírla")
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                            }
                            .foregroundStyle(Theme.ink)
                        }
                        .buttonStyle(.plain)

                        if revealed {
                            HStack(spacing: 12) {
                                Button("No la sabía") { grade(card, ok: false) }
                                    .buttonStyle(BigButtonStyle(fill: Theme.coral, shadow: Theme.coralDark, textColor: .white))
                                Button("La sabía") { grade(card, ok: true) }
                                    .buttonStyle(BigButtonStyle(fill: Theme.green, shadow: Theme.greenDark, textColor: .white))
                            }
                        } else {
                            Button("Ver la palabra") {
                                revealed = true
                                Audio.shared.play(card)
                            }
                            .buttonStyle(BigButtonStyle())
                        }
                    }
                }
            }
            .padding(18)
        }
        .background(Theme.bg)
        .onAppear(perform: start)
    }

    private func start() {
        let learned = progress.learned.compactMap { id in WordCache.words.first { $0.id == id } }
        deck = Array((learned.isEmpty ? WordCache.words : learned).shuffled().prefix(12))
    }

    private func grade(_ item: Item, ok: Bool) {
        progress.record(ok: ok, skill: "leer")
        if ok {
            known += 1
            progress.markLearned([item.id])
        } else {
            progress.markMistake(item.id)
        }
        index += 1
        revealed = false
    }
}

// MARK: - Pronunciación por sonidos

@MainActor
struct SoundsView: View {
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    @StateObject private var ear = Ear()
    @State private var group = "th"
    @State private var words: [Item] = []
    @State private var current: Item?

    private let groups = ["th", "sh", "ch", "ed"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                PracticeHeader(title: "Pronunciación por sonidos", subtitle: "TH, SH, CH y -ED en voz alta") { dismiss() }

                HStack(spacing: 8) {
                    ForEach(groups, id: \.self) { g in
                        Button {
                            group = g
                            load()
                        } label: {
                            Text(g.uppercased())
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .padding(.vertical, 9)
                                .frame(maxWidth: .infinity)
                                .background(group == g ? Theme.yellow : Theme.surface2,
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let current = current {
                    VStack(spacing: 12) {
                        Text(current.text)
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(Theme.yellowSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        HStack(spacing: 12) {
                            Button {
                                Audio.shared.play(current)
                            } label: {
                                Label("Oírla", systemImage: "speaker.wave.2.fill")
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                            }
                            .buttonStyle(.plain)
                            Button {
                                if ear.listening { ear.stop() } else { ear.start() }
                            } label: {
                                Label(ear.listening ? "Parar" : "Decirla", systemImage: ear.listening ? "stop.circle.fill" : "mic.fill")
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                            }
                            .buttonStyle(.plain)
                        }
                        Text(ear.status)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.center)
                        if !ear.heard.isEmpty {
                            Text("Parecido: \(similarity(ear.heard, current.text))%")
                                .font(.system(size: 16, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.greenDark)
                        }
                    }
                    .padding(16)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
                }

                ForEach(words, id: \.id) { item in
                    Button {
                        current = item
                        Audio.shared.play(item)
                    } label: {
                        HStack {
                            Text(item.text)
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                            Spacer()
                            Image(systemName: "speaker.wave.2.fill").foregroundStyle(Theme.amberText)
                        }
                        .padding(12)
                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(18)
        }
        .background(Theme.bg)
        .onAppear(perform: load)
    }

    private func load() {
        let needle = group
        words = WordCache.words.filter { item in
            let text = item.text.lowercased()
            if needle == "ed" {
                return text.split(separator: " ").contains { $0.hasSuffix("ed") }
            }
            return text.contains(needle)
        }.prefix(14).map { $0 }
        current = words.first
    }
}

// MARK: - Hablar en voz alta

@MainActor
struct SpeakView: View {
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    @StateObject private var ear = Ear()
    @State private var pool: [Item] = []
    @State private var current: Item?
    @State private var done = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PracticeHeader(title: "Hablar en voz alta", subtitle: "\(done) frases dichas") { dismiss() }

                if let current = current {
                    Text(current.text)
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(18)
                        .background(Theme.yellowSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    HStack(spacing: 12) {
                        Button {
                            Audio.shared.play(current)
                        } label: {
                            Label("Oírla", systemImage: "speaker.wave.2.fill")
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .foregroundStyle(Theme.ink)
                        }
                        .buttonStyle(.plain)
                        Button {
                            if ear.listening { ear.stop() } else { ear.start() }
                        } label: {
                            Label(ear.listening ? "Parar" : "Hablar", systemImage: ear.listening ? "stop.circle.fill" : "mic.fill")
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .foregroundStyle(Theme.ink)
                        }
                        .buttonStyle(.plain)
                    }

                    Text(ear.status)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.muted)

                    if !ear.heard.isEmpty {
                        Text("Parecido: \(similarity(ear.heard, current.text))%")
                            .font(.system(size: 18, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.greenDark)
                    }

                    Button("Siguiente frase") { next() }
                        .buttonStyle(BigButtonStyle())
                }
            }
            .padding(18)
        }
        .background(Theme.bg)
        .onAppear(perform: start)
    }

    private func start() {
        let sentences = WordCache.sentences
        pool = Array((sentences.isEmpty ? WordCache.words : sentences).shuffled().prefix(8))
        current = pool.first
        if let current = current { Audio.shared.play(current) }
    }

    private func next() {
        if let current = current {
            progress.record(ok: similarity(ear.heard, current.text) >= 50, skill: "hablar")
        }
        done += 1
        pool.removeAll { $0.id == current?.id }
        current = pool.first
        ear.heard = ""
        ear.status = "Toca el micrófono y di la frase."
        if let current = current { Audio.shared.play(current) }
    }
}

// MARK: - Test de nivel

@MainActor
struct PlacementView: View {
    @EnvironmentObject var progress: Progress
    @EnvironmentObject var course: Course
    @Environment(\.dismiss) private var dismiss

    @State private var questions: [Item] = []
    @State private var options: [Item] = []
    @State private var index = 0
    @State private var right = 0
    @State private var chosen: String?
    @State private var finished = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PracticeHeader(title: "Test de nivel", subtitle: "Pregunta \(min(index + 1, questions.count)) de \(questions.count)") { dismiss() }

                if finished {
                    let score = questions.isEmpty ? 0 : Int((Double(right) / Double(questions.count) * 100).rounded())
                    let etapa = max(1, min(8, Int((Double(score) / 100 * 8).rounded(.up))))
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Tu nivel: Etapa \(etapa)")
                            .font(.system(size: 22, weight: .black, design: .rounded))
                        Text("\(right) de \(questions.count) bien (\(score)%). Te recomiendo empezar en la etapa \(etapa).")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.muted)
                        Button("Guardar y volver") {
                            progress.placementEtapa = etapa
                            progress.placementScore = score
                            progress.save()
                            dismiss()
                        }
                        .buttonStyle(BigButtonStyle())
                    }
                } else if index < questions.count {
                    let item = questions[index]
                    Button {
                        Audio.shared.play(item)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 84, height: 70)
                            .background(Theme.yellow, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    ForEach(options, id: \.id) { option in
                        Button {
                            pick(option, right: item)
                        } label: {
                            OptionRow(text: option.text, state: state(option, right: item))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
        }
        .background(Theme.bg)
        .onAppear(perform: start)
    }

    private func state(_ option: Item, right item: Item) -> Int {
        guard let chosen = chosen else { return 0 }
        if option.text == chosen { return option.id == item.id ? 1 : 2 }
        if option.id == item.id { return 1 }
        return 0
    }

    private func start() {
        var picked: [Item] = []
        for etapa in course.etapas {
            guard let section = etapa.s.randomElement() else { continue }
            if let item = section.allItems.randomElement() { picked.append(item) }
        }
        questions = picked
        load()
    }

    private func load() {
        guard index < questions.count else {
            finished = true
            return
        }
        let item = questions[index]
        chosen = nil
        var opts = WordCache.words.filter { $0.text != item.text }.shuffled().prefix(3).map { $0 }
        opts.append(item)
        options = opts.shuffled()
        Audio.shared.play(item)
    }

    private func pick(_ option: Item, right item: Item) {
        guard chosen == nil else { return }
        chosen = option.text
        let ok = option.id == item.id
        progress.record(ok: ok, skill: "elegir")
        if ok { right += 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            index += 1
            load()
        }
    }
}

// MARK: - Liga

func hashSeed(_ text: String) -> UInt32 {
    var h: UInt32 = 0
    for scalar in text.unicodeScalars {
        h = (h &* 31 &+ scalar.value) & 0xFFFF_FFFF
    }
    return h
}

struct LeagueRow {
    let name: String
    let folk: String
    let xp: Int
    let me: Bool
}

@MainActor
func leagueRows(_ progress: Progress) -> [LeagueRow] {
    let week = Progress.weekKey()
    let weekday = Calendar.current.component(.weekday, from: Date())
    let dow = (weekday + 5) % 7
    var rows: [LeagueRow] = CHARS.map { ch in
        let seed = Int(hashSeed("\(week)-\(ch.id)"))
        let pace = 14 + seed % 34
        let xp = Int((Double(pace) * (Double(dow) + 0.4)).rounded()) + seed % 40
        return LeagueRow(name: ch.name, folk: ch.id, xp: xp, me: false)
    }
    rows.append(LeagueRow(name: "Tú (con Wylson)", folk: "wylson", xp: progress.weekXp, me: true))
    rows.sort { $0.xp > $1.xp }
    return rows
}

@MainActor
struct LeagueView: View {
    @EnvironmentObject var progress: Progress

    var body: some View {
        let rows = leagueRows(progress)
        let myRank = (rows.firstIndex { $0.me } ?? 0) + 1
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Art(folder: "wylson", file: "trofeo", size: 64)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(progress.leagueName)
                            .font(.system(size: 24, weight: .black, design: .rounded))
                        Text("Vas el nº \(myRank) de \(rows.count) esta semana. Los 3 primeros ascienden de liga.")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.muted)
                    }
                }
                .padding(.top, 12)

                Text("Clasificación local con los personajes de WyLingo en este móvil: suma XP en tus lecciones para subir puestos hasta el domingo.")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.muted)

                VStack(spacing: 0) {
                    ForEach(rows.indices, id: \.self) { rowIndex in
                        let pair = (offset: rowIndex, element: rows[rowIndex])
                        if pair.offset == 3 || pair.offset == rows.count - 3 {
                            Divider().padding(.vertical, 4)
                        }
                        HStack(spacing: 12) {
                            Text("\(pair.offset + 1)")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .frame(width: 22)
                            if pair.element.folk == "wylson" {
                                Art(folder: "wylson", file: "saludo", size: 34)
                            } else {
                                Art(folder: "personajes", file: poseFile(Folk(id: pair.element.folk, name: pair.element.name)), size: 34)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pair.element.name)
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                                if pair.offset < 3 {
                                    Text("Ascenso")
                                        .font(.system(size: 10, weight: .black, design: .rounded))
                                        .foregroundStyle(Theme.greenDark)
                                } else if pair.offset >= rows.count - 3 {
                                    Text("Descenso")
                                        .font(.system(size: 10, weight: .black, design: .rounded))
                                        .foregroundStyle(Theme.coralDark)
                                }
                            }
                            Spacer()
                            Text("\(pair.element.xp) XP")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundStyle(pair.element.me ? Theme.amberText : Theme.muted)
                        }
                        .padding(.vertical, 9)
                        .padding(.horizontal, 10)
                        .background(pair.element.me ? Theme.yellowSoft : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .padding(8)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 110)
        }
        .background(Theme.bg)
        .onAppear { progress.rollPeriods() }
    }
}

// MARK: - Tienda

struct ShopItem {
    let title: String
    let desc: String
    let price: Int
    let free: Bool
    let action: String
    let art: String
    let disabled: Bool
}

@MainActor
struct ShopView: View {
    @EnvironmentObject var progress: Progress

    @State private var message: String?
    @State private var reward: String?
    @State private var chestGems = 0

    private var items: [ShopItem] {
        let chestReady = progress.isClaimed("chest-\(Progress.todayKey())") == false
        return [
            ShopItem(title: "Cofre diario",
                     desc: chestReady ? "Gratis hoy: gemas, corazones o una congelación de racha." : "Ya lo abriste hoy. Mañana hay otro.",
                     price: 0, free: true, action: "chest", art: "mapache", disabled: !chestReady),
            ShopItem(title: "Recargar corazones",
                     desc: "Vuelve a 5 corazones al instante. Ahora tienes \(progress.hearts).",
                     price: 10, free: false, action: "hearts", art: "", disabled: progress.hearts >= 5 || progress.gems < 10),
            ShopItem(title: "Congelar racha",
                     desc: "Si un día no practicas, tu racha no se rompe. Tienes \(progress.freeze) de 2.",
                     price: 20, free: false, action: "freeze", art: "", disabled: progress.freeze >= 2 || progress.gems < 20),
            ShopItem(title: "Doble XP · 30 min",
                     desc: progress.boostMinutes > 0 ? "Activo: te quedan \(progress.boostMinutes) min de XP doble." : "Todo el XP que ganes vale el doble durante 30 minutos.",
                     price: 25, free: false, action: "boost", art: "", disabled: progress.boostMinutes > 0 || progress.gems < 25),
            ShopItem(title: "Cofre sorpresa del perro",
                     desc: "El perro esconde algo: gemas, corazones o una congelación. Tú verás.",
                     price: 15, free: false, action: "surprise", art: "perro", disabled: progress.gems < 15)
        ]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Art(folder: "personajes", file: poseFile(charAt(9)), size: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Tienda")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                        Text("«Gasta tus gemas, que brillan más en tu racha que en mi bolsillo.»")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.muted)
                        HStack(spacing: 6) {
                            Image(systemName: "diamond.fill").foregroundStyle(Theme.ink)
                            Text("\(progress.gems) gemas")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Theme.yellowSoft, in: Capsule())
                    }
                    Spacer()
                }
                .padding(.top, 12)

                if let message = message {
                    Text(message)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.amberText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(Theme.yellowSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                ForEach(items.indices, id: \.self) { itemIndex in
                    let pair = (offset: itemIndex, element: items[itemIndex])
                    HStack(spacing: 12) {
                        if pair.element.art.isEmpty {
                            Image(systemName: pair.element.action == "hearts" ? "heart.fill" : (pair.element.action == "freeze" ? "snowflake" : "bolt.fill"))
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(pair.element.action == "hearts" ? Theme.coral : Theme.ink)
                                .frame(width: 44, height: 44)
                                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        } else {
                            Art(folder: "personajes", file: poseFile(Folk(id: pair.element.art, name: ""), "celebracion"), size: 44)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(pair.element.title)
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                            Text(pair.element.desc)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.muted)
                        }
                        Spacer(minLength: 6)
                        Button {
                            buy(pair.element)
                        } label: {
                            Text(pair.element.free ? "Abrir gratis" : "\(pair.element.price) gemas")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(pair.element.disabled ? Theme.surface2 : Theme.yellow,
                                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(pair.element.disabled)
                    }
                    .padding(12)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 110)
        }
        .background(Theme.bg)
        .sheet(isPresented: Binding(get: { reward != nil }, set: { if !$0 { reward = nil } })) {
            VStack(spacing: 14) {
                Art(folder: "personajes", file: poseFile(charAt(9), "celebracion"), size: 96)
                Text("¡Cofre abierto!")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                if chestGems > 0 {
                    Text("+\(chestGems) gemas")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.amberText)
                }
                Text(reward ?? "")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.muted)
                Button("¡Genial!") { reward = nil }
                    .buttonStyle(BigButtonStyle())
            }
            .padding(24)
            .presentationDetents([.medium])
        }
    }

    private func buy(_ item: ShopItem) {
        if item.action == "chest" {
            openChest()
            return
        }
        guard progress.gems >= item.price else {
            message = "Te faltan gemas. Completa secciones y misiones para ganar más."
            return
        }
        progress.gems -= item.price
        switch item.action {
        case "hearts":
            progress.refillHearts()
            message = "Corazones llenos. A por la siguiente sección."
        case "freeze":
            progress.freeze = min(2, progress.freeze + 1)
            message = "Congelación guardada: tu racha está protegida un día."
        case "boost":
            progress.boostUntil = Date().timeIntervalSince1970 + 30 * 60
            message = "¡Doble XP durante 30 minutos! Aprovecha, gato veloz."
        default:
            surprise()
        }
        progress.save()
    }

    private func openChest() {
        guard progress.isClaimed("chest-\(Progress.todayKey())") == false else {
            message = "El cofre de hoy ya está abierto. Mañana hay otro."
            return
        }
        _ = progress.claim("chest-\(Progress.todayKey())")
        let roll = Double.random(in: 0...1)
        chestGems = 0
        if roll < 0.15 && progress.freeze < 2 {
            progress.freeze += 1
            reward = "¡Congelación de racha! El mapache te la guarda."
        } else if roll < 0.30 {
            progress.refillHearts()
            reward = "¡Corazones llenos! A seguir sin miedo."
        } else {
            let g = Int.random(in: 5...20)
            chestGems = g
            progress.gems += g
            reward = "El mapache aprueba tu suerte. Vuelve mañana por otro cofre."
        }
        progress.save()
    }

    private func surprise() {
        let roll = Double.random(in: 0...1)
        chestGems = 0
        if roll < 0.20 && progress.freeze < 2 {
            progress.freeze += 1
            reward = "El perro escondía una congelación de racha. Buen olfato."
        } else if roll < 0.45 {
            progress.refillHearts()
            reward = "El perro escondía corazones. Llenos otra vez."
        } else {
            let g = Int.random(in: 10...30)
            chestGems = g
            progress.gems += g
            reward = "El perro escondía gemas bajo la alfombra. Buen olfato."
        }
    }
}

// MARK: - Perfil

struct StatCard: View {
    let icon: String
    let color: Color
    let value: String
    let label: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                Text(label)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct MissionRow: View {
    let text: String
    let current: Int
    let target: Int
    let reward: Int
    let folk: String
    let claimed: Bool
    let onClaim: () -> Void

    private var done: Bool { current >= target }

    var body: some View {
        HStack(spacing: 10) {
            Art(folder: "personajes", file: poseFile(charAt(Int(folk) ?? 0), done ? "celebracion" : "saludo"), size: 36)
            VStack(alignment: .leading, spacing: 4) {
                Text(text)
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                ProgressView(value: Double(min(current, target)), total: Double(max(target, 1)))
                    .tint(Theme.yellow)
                Text("\(min(current, target)) / \(target) · recompensa \(reward) gemas")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
            Button(claimed ? "Hecha" : "Cobrar") { onClaim() }
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .background(done && !claimed ? Theme.yellow : Theme.surface2,
                            in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .buttonStyle(.plain)
                .disabled(!done || claimed)
        }
        .padding(.vertical, 6)
    }
}

@MainActor
struct ProfileView: View {
    @EnvironmentObject var course: Course
    @EnvironmentObject var progress: Progress

    @State private var note: String?

    private var totalSections: Int {
        course.etapas.reduce(0) { $0 + $1.s.count }
    }

    private var rows: [LeagueRow] { leagueRows(progress) }
    private var myRank: Int { (rows.firstIndex { $0.me } ?? 0) + 1 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Art(folder: "wylson", file: "saludo", size: 64)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tu progreso")
                            .font(.system(size: 24, weight: .black, design: .rounded))
                        Text("\(progress.completed.count) de \(totalSections) secciones · racha de \(progress.streak) \(progress.streak == 1 ? "día" : "días")")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                }
                .padding(.top, 12)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    StatCard(icon: "flame.fill", color: Theme.orange, value: "\(progress.streak)", label: "días de racha")
                    StatCard(icon: "bolt.fill", color: Theme.yellowDark, value: "\(progress.xp)", label: "XP total")
                    StatCard(icon: "diamond.fill", color: Theme.ink, value: "\(progress.gems)", label: "gemas")
                    StatCard(icon: "checkmark.seal.fill", color: Theme.greenDark, value: "\(progress.completed.count)/\(totalSections)", label: "secciones hechas")
                    StatCard(icon: "shield.fill", color: Theme.amberText, value: "Nº \(myRank)", label: "\(progress.leagueName) · \(progress.weekXp) XP/semana")
                    StatCard(icon: "target", color: Theme.amberText, value: "\(progress.accuracy)%", label: "precisión · \(progress.correct) aciertos")
                    StatCard(icon: "snowflake", color: Theme.ink, value: "\(progress.freeze)", label: "congelaciones de racha")
                    StatCard(icon: "clock.fill", color: Theme.amberText, value: "\(progress.timedBest)", label: "récord contrarreloj")
                    StatCard(icon: "heart.fill", color: Theme.coral, value: "\(progress.hearts)/5", label: "corazones")
                    StatCard(icon: "star.fill", color: Theme.orangeDark, value: "\(progress.perfect)", label: "secciones perfectas")
                }

                SectionTitle(text: "Tus habilidades")
                skillsCard

                SectionTitle(text: "Meta diaria de XP")
                HStack(spacing: 8) {
                    ForEach([10, 20, 30, 50, 100], id: \.self) { g in
                        Button {
                            progress.goal = g
                            progress.save()
                            note = "Meta diaria: \(g) XP. Wylson toma nota."
                        } label: {
                            Text("\(g) XP")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(progress.goal == g ? .white : Theme.ink)
                                .padding(.vertical, 9)
                                .frame(maxWidth: .infinity)
                                .background(progress.goal == g ? Theme.ink : Theme.surface2,
                                            in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let note = note {
                    Text(note)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.amberText)
                }

                SectionTitle(text: "Reto del mes")
                monthlyCard

                SectionTitle(text: "Calendario de racha")
                calendarCard

                SectionTitle(text: "Misiones de hoy")
                dailyMissionsCard

                SectionTitle(text: "Misiones de la semana")
                weeklyMissionsCard

                SectionTitle(text: "Ajustes")
                settingsCard

                SectionTitle(text: "Logros")
                achievementsCard

                Text("Tu progreso se guarda en este móvil: cierras, vuelves mañana y sigue aquí.")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.muted)

                Button("Reiniciar progreso") {
                    progress.reset()
                    note = "Progreso reiniciado."
                }
                .buttonStyle(BigButtonStyle(fill: Theme.surface2, shadow: Theme.line))
                .padding(.bottom, 20)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 110)
        }
        .background(Theme.bg)
        .onAppear { progress.rollPeriods() }
    }

    private var skillsCard: some View {
        let defs: [(String, String, String)] = [
            ("escuchar", "Escuchar", "speaker.wave.2.fill"),
            ("hablar", "Hablar", "mic.fill"),
            ("escribir", "Escribir", "square.and.pencil"),
            ("elegir", "Elegir y traducir", "target"),
            ("ordenar", "Ordenar frases", "star.fill"),
            ("leer", "Leer e historias", "book.fill")
        ]
        let any = defs.contains { (progress.skills[$0.0]?.total ?? 0) > 0 }
        return VStack(alignment: .leading, spacing: 10) {
            if !any {
                Text("Completa tu primera lección y aquí verás qué se te da mejor: escuchar, hablar, escribir…")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.muted)
            } else {
                ForEach(defs.indices, id: \.self) { defIndex in
                    let d = defs[defIndex]
                    let stat = progress.skills[d.0] ?? SkillStat()
                    HStack(spacing: 10) {
                        Image(systemName: d.2)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.amberText)
                            .frame(width: 22)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(d.1)
                                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                                Spacer()
                                Text(stat.total > 0 ? "\(stat.pct)% · \(stat.ok)/\(stat.total)" : "sin datos aún")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.muted)
                            }
                            ProgressView(value: Double(stat.pct), total: 100)
                                .tint(Theme.green)
                        }
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }

    private var monthlyCard: some View {
        let target = 10
        let cur = min(progress.monthDaysPracticed, target)
        let done = cur >= target
        let claimed = progress.isClaimed("month-\(Progress.monthKey())")
        return HStack(spacing: 10) {
            Art(folder: "personajes", file: poseFile(charAt(6), done ? "celebracion" : "saludo"), size: 48)
            VStack(alignment: .leading, spacing: 5) {
                Text("Reto del mes: practica \(target) días")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                ProgressView(value: Double(cur), total: Double(target))
                    .tint(Theme.yellow)
                Text("\(cur) / \(target) días · recompensa 60 gemas")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
            Button(claimed ? "Hecho" : "Cobrar") {
                if !claimed && done {
                    _ = progress.claim("month-\(Progress.monthKey())")
                    progress.addGems(60)
                    note = "¡Reto del mes superado! 60 gemas para ti."
                }
            }
            .font(.system(size: 11, weight: .black, design: .rounded))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(done && !claimed ? Theme.yellow : Theme.surface2,
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .buttonStyle(.plain)
            .disabled(!done || claimed)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }

    private var calendarCard: some View {
        let cal = Calendar.current
        let now = Date()
        let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: now)) ?? now
        let range = cal.range(of: .day, in: .month, for: monthStart) ?? 1..<31
        let weekdayOfFirst = cal.component(.weekday, from: monthStart)
        let leading = (weekdayOfFirst + 5) % 7
        let names = ["L", "M", "X", "J", "V", "S", "D"]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateFormat = "LLLL yyyy"
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill").foregroundStyle(Theme.orange)
                Text(formatter.string(from: monthStart).capitalized)
                    .font(.system(size: 14, weight: .black, design: .rounded))
                Spacer()
                Text("Racha: \(progress.streak)")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.muted)
            }
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(names, id: \.self) { d in
                    Text(d)
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }
                ForEach(0..<leading, id: \.self) { _ in
                    Text(" ").font(.system(size: 11))
                }
                ForEach(Array(range), id: \.self) { d in
                    let date = cal.date(byAdding: .day, value: d - 1, to: monthStart) ?? monthStart
                    let key = Progress.todayKey(date)
                    let practised = progress.days[key] == true
                    let today = key == Progress.todayKey()
                    Text("\(d)")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .frame(width: 26, height: 26)
                        .background(practised ? Theme.yellow : Theme.surface2, in: Circle())
                        .overlay(Circle().strokeBorder(today ? Theme.ink : Color.clear, lineWidth: 1.5))
                }
            }
            Text("Amarillo: practicaste. Hoy va con borde negro.")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.muted)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }

    private var dailyMissions: [(String, String, Int, Int, Int, String)] {
        let half = max(20, Int((Double(progress.goal) / 2).rounded()))
        let pool: [(String, String, Int, Int, Int, String)] = [
            ("xp", "Gana \(half) XP", half, progress.dayXp, 10, "8"),
            ("sec", "Completa 1 sección", 1, progress.daySections, 10, "0"),
            ("ok", "Acierta 15 ejercicios", 15, progress.dayCorrect, 15, "9"),
            ("sec2", "Completa 2 secciones", 2, progress.daySections, 20, "5"),
            ("xp2", "Gana \(progress.goal) XP (tu meta)", progress.goal, progress.dayXp, 20, "3")
        ]
        let seed = Int(hashSeed(Progress.todayKey()))
        var out: [(String, String, Int, Int, Int, String)] = []
        var used = Set<String>()
        var i = 0
        while out.count < 3 && i < 30 {
            let m = pool[(seed + i * 2) % pool.count]
            if !used.contains(m.0) {
                used.insert(m.0)
                out.append(m)
            }
            i += 1
        }
        return out
    }

    private var dailyMissionsCard: some View {
        VStack(spacing: 0) {
            ForEach(dailyMissions.indices, id: \.self) { missionIndex in
                let m = dailyMissions[missionIndex]
                MissionRow(text: m.1, current: m.3, target: m.2, reward: m.4, folk: m.5,
                           claimed: progress.isClaimed("d-\(Progress.todayKey())-\(m.0)")) {
                    if progress.claim("d-\(Progress.todayKey())-\(m.0)") {
                        progress.addGems(m.4)
                        note = "Misión cobrada: +\(m.4) gemas."
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }

    private var weeklyMissionsCard: some View {
        let week = Progress.weekKey()
        let list: [(String, String, Int, Int, Int, String)] = [
            ("wxp", "Gana 300 XP esta semana", 300, progress.weekXp, 40, "0"),
            ("wsec", "Completa 5 secciones", 5, progress.weekSections, 40, "2"),
            ("wok", "Acierta 80 ejercicios", 80, progress.weekCorrect, 50, "9"),
            ("wperf", "Haz 2 secciones perfectas", 2, progress.weekPerfect, 50, "8")
        ]
        return VStack(spacing: 0) {
            ForEach(list.indices, id: \.self) { missionIndex in
                let m = list[missionIndex]
                MissionRow(text: m.1, current: m.3, target: m.2, reward: m.4, folk: m.5,
                           claimed: progress.isClaimed("w-\(week)-\(m.0)")) {
                    if progress.claim("w-\(week)-\(m.0)") {
                        progress.addGems(m.4)
                        note = "Misión semanal cobrada: +\(m.4) gemas."
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }

    private var settingsCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sonidos").font(.system(size: 14, weight: .heavy, design: .rounded))
                    Text("Aciertos, fallos, cofres y celebraciones.")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Toggle("", isOn: Binding(get: { progress.sound }, set: { v in progress.sound = v; progress.save() }))
                    .labelsHidden()
                    .tint(Theme.green)
            }
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ejercicios de hablar").font(.system(size: 14, weight: .heavy, design: .rounded))
                    Text("Usa el micrófono para corregir tu pronunciación.")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Toggle("", isOn: Binding(get: { progress.mic }, set: { v in progress.mic = v; progress.save() }))
                    .labelsHidden()
                    .tint(Theme.green)
            }
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }

    private var achievementsCard: some View {
        let list: [(String, String, [Int], Int, String)] = [
            ("Explorador", "Completa secciones del curso", [1, 10, 50, 200], progress.completed.count, "secciones"),
            ("Perfeccionista", "Termina secciones sin un solo fallo", [1, 5, 20, 60], progress.perfect, "perfectas"),
            ("Racha felina", "Mantén tu racha de días", [2, 7, 30, 100], progress.streak, "días"),
            ("Cazador de XP", "Acumula XP en total", [100, 500, 2000, 8000], progress.xp, "XP"),
            ("Curso completo", "Completa las 1.005 secciones", [100, 300, 600, 1005], progress.completed.count, "secciones")
        ]
        let labels = ["Sin nivel", "Bronce", "Plata", "Oro", "¡Máximo!"]
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(list.indices, id: \.self) { achIndex in
                let a = list[achIndex]
                let level = a.2.filter { a.3 >= $0 }.count
                let next = level < a.2.count ? a.2[level] : nil
                let pct = next.map { min(100, Int((Double(a.3) / Double($0) * 100).rounded())) } ?? 100
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: level >= 3 ? "crown.fill" : "medal.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(level > 0 ? Theme.yellowDark : Theme.line)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(a.0)
                                .font(.system(size: 13, weight: .heavy, design: .rounded))
                            Text(labels[min(level, 4)])
                                .font(.system(size: 10, weight: .black, design: .rounded))
                                .foregroundStyle(level > 0 ? Theme.amberText : Theme.muted)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(level > 0 ? Theme.yellowSoft : Theme.surface2, in: Capsule())
                        }
                        Text(a.1)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.muted)
                        ProgressView(value: Double(pct), total: 100)
                            .tint(Theme.yellow)
                        Text(next == nil ? "\(a.3) \(a.4) · nivel máximo" : "\(a.3) / \(next ?? 0) \(a.4) para el siguiente nivel")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }
}
