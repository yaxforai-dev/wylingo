import SwiftUI

/// La lección de una sección. Los tipos de ejercicio salen de los datos que trae
/// la web: escuchar, escribir, verdadero/falso, emparejar, ordenar la frase,
/// completar el hueco y elegir la respuesta del diálogo.
@MainActor
struct LessonView: View {
    @EnvironmentObject var course: Course
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    let etapa: Int
    let section: Int

    @State private var exercises: [Exercise] = []
    @State private var index = 0
    @State private var typed = ""
    @State private var picked: String?
    @State private var built: [String] = []
    @State private var pool: [String] = []
    @State private var matched: Set<String> = []
    @State private var feedback: Bool?
    @State private var correct = 0
    @State private var finished = false

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if finished { result } else if let ex = current { exerciseView(ex) }
                }
                .padding(20)
            }
            footer
        }
        .background(Theme.bg)
        .onAppear(perform: build)
    }

    private var current: Exercise? {
        exercises.indices.contains(index) ? exercises[index] : nil
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button { dismiss() } label: {
                Ico(name: "cross", size: 28, color: Color(hex: 0xAFAFAF))
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
            GeometryReader { geo in
                let pct = Double(index) / Double(max(exercises.count, 1))
                ZStack(alignment: .leading) {
                    Capsule().fill(D.line)
                    Capsule().fill(D.yellow).frame(width: max(0, geo.size.width * pct))
                    WylImg(name: "saludo", size: 38)
                        .offset(x: max(0, geo.size.width * pct) - 19, y: -10)
                }
                .frame(height: 18)
                .frame(maxHeight: .infinity)
            }
            .frame(height: 44)
            HStack(spacing: 5) {
                Ico(name: "heart", size: 28, color: D.coral)
                Text("\(progress.hearts)")
                    .font(F.nunito(17.6, 900))
                    .foregroundStyle(D.coral)
            }
            .frame(minWidth: 46, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.top, 14)
        .padding(.bottom, 6)
        .background(D.bg)
    }

    @ViewBuilder
    private func exerciseView(_ ex: Exercise) -> some View {
        Text(ex.title)
            .font(.system(size: 21, weight: .black, design: .rounded))
            .foregroundStyle(Theme.ink)

        switch ex {
        case .listen(let item, let options):
            speaker(item)
            ForEach(options, id: \.text) { option in
                optionButton(option.text, isRight: option.text == item.text)
            }

        case .type(let item):
            speaker(item)
            TextField("Escribe lo que oyes…", text: $typed)
                .textFieldStyle(.plain)
                .font(.system(size: 19, weight: .heavy, design: .rounded))
                .padding(14)
                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .disabled(feedback != nil)

        case .trueFalse(let said, let shown):
            speaker(said)
            Text(shown.text)
                .font(.system(size: 20, weight: .heavy, design: .rounded))
            HStack(spacing: 14) {
                checkButton("checkmark", right: said.text == shown.text)
                checkButton("xmark", right: said.text != shown.text)
            }

        case .match(let pairs):
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(pairs, id: \.id) { pair in
                    Button {
                        Audio.shared.play(pair)
                        if matched.contains(pair.id) {
                            matched.remove(pair.id)
                        } else {
                            matched.insert(pair.id)
                        }
                        if matched.count == pairs.count { finish(true) }
                    } label: {
                        Text(pair.text)
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .background(matched.contains(pair.id) ? Theme.greenSoft : Theme.surface2,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(matched.contains(pair.id) ? Theme.green : Theme.line, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                }
            }

        case .bank(let item, _):
            speaker(item)
            builtRow
            poolRow

        case .gap(_, let before, let after, _, let options):
            Text("\(before) ___ \(after)")
                .font(.system(size: 20, weight: .heavy, design: .rounded))
            ForEach(options, id: \.self) { option in
                optionButton(option, isRight: isGapRight(option))
            }

        case .dialog(let said, _, let options):
            speaker(said)
            ForEach(options, id: \.id) { option in
                optionButton(option.text, isRight: isDialogRight(option))
            }

        case .picture(let word, let options):
            speaker(word)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(options.indices, id: \.self) { optionIndex in
                    let option = options[optionIndex]
                    Button {
                        guard feedback == nil else { return }
                        picked = option.text
                        let ok = option.id == word.id
                        feedback = ok
                        if ok { correct += 1 }
                        progress.record(ok: ok, skill: "elegir")
                        if !ok { progress.markMistake(word.id) }
                    } label: {
                        VStack(spacing: 6) {
                            Art(folder: "personajes", file: poseFile(charAt(optionIndex + 2), "saludo"), size: 64)
                            Text(option.text)
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                                .multilineTextAlignment(.center)
                                .foregroundStyle(Theme.ink)
                        }
                        .frame(maxWidth: .infinity, minHeight: 120)
                        .padding(10)
                        .background(pictureBackground(option, word), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(pictureBorder(option, word), lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                }
            }

        case .conversation(let said, _, let options):
            speaker(said)
            ForEach(options, id: \.id) { option in
                optionButton(option.text, isRight: isConversationRight(option))
            }
        }
    }

    private func speaker(_ item: Item) -> some View {
        Button {
            Audio.shared.play(item)
        } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Theme.ink)
                .frame(width: 84, height: 70)
                .background(Theme.yellow, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: Theme.yellowDark, radius: 0, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    private var builtRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(built.isEmpty ? "Toca las palabras en orden" : built.joined(separator: " "))
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(built.isEmpty ? Theme.muted : Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .padding(.horizontal, 12)
                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 2))
        }
    }

    private var poolRow: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 78), spacing: 8)], spacing: 8) {
            ForEach(pool.indices, id: \.self) { poolIndex in
                let word = pool[poolIndex]
                Button {
                    guard feedback == nil else { return }
                    built.append(word)
                    pool.removeAll { $0 == word }
                } label: {
                    Text(word)
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Theme.line, lineWidth: 2))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func optionButton(_ text: String, isRight: Bool) -> some View {
        Button {
            guard feedback == nil else { return }
            picked = text
            feedback = isRight
            if isRight { correct += 1 }
            progress.record(ok: isRight, skill: skillFor(current))
            if !isRight, let item = currentItem { progress.markMistake(item.id) }
        } label: {
            Text(text)
                .font(F.nunito(16.32, 800))
                .foregroundStyle(border(text, isRight))
                .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
                .padding(.vertical, 14)
                .padding(.horizontal, 14)
                .background(background(text, isRight), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(border(text, isRight), lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private func background(_ text: String, _ isRight: Bool) -> Color {
        guard feedback != nil else { return picked == text ? D.yellowSoft : D.surface }
        if isRight { return D.greenSoft }
        return picked == text ? D.redSoft : D.surface
    }

    private func border(_ text: String, _ isRight: Bool) -> Color {
        guard feedback != nil else { return picked == text ? D.yellow : D.line }
        if isRight { return D.greenDark }
        return picked == text ? D.coralDark : D.line
    }

    private func checkButton(_ symbol: String, right: Bool) -> some View {
        Button {
            guard feedback == nil else { return }
            feedback = right
            if right { correct += 1 }
            progress.record(ok: right, skill: skillFor(current))
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .black))
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 74)
                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        VStack(spacing: 10) {
            if let ok = feedback {
                HStack(spacing: 14) {
                    ZStack {
                        Circle().fill(D.surface)
                        Ico(name: ok ? "check" : "cross", size: 26, color: ok ? D.green : D.coral)
                    }
                    .frame(width: 42, height: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ok ? "¡Correcto!" : "Solución: \(solution)")
                            .font(F.nunito(17.92, 900))
                            .foregroundStyle(ok ? D.greenDark : D.coralDark)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(ok ? "Bien hecho, sigue así." : "Tranquilo, así se aprende.")
                            .font(F.nunito(14.4, 800))
                            .foregroundStyle(D.muted)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.bottom, 2)
            }
            Button {
                advance()
            } label: {
                Text(finished ? "TERMINAR" : (feedback == nil ? "COMPROBAR" : "CONTINUAR"))
                    .font(F.nunito(16, 900))
                    .tracking(0.07 * 16)
                    .foregroundStyle(canCheck ? (feedback == nil ? .white : D.ink) : Color(hex: 0xAFAFAF))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(canCheck ? (feedback == nil ? D.green : D.yellow) : D.line)
                            .shadow(color: canCheck ? (feedback == nil ? D.greenDark : D.yellowDark) : Color(hex: 0xCFCFCF),
                                    radius: 0, x: 0, y: 4)
                    )
            }
            .buttonStyle(.plain)
            .disabled(!canCheck)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(feedback == nil ? D.bg : (feedback == true ? D.greenSoft : D.redSoft))
        .overlay(alignment: .top) {
            Rectangle().fill(feedback == nil ? D.line : .clear).frame(height: 2)
        }
    }

    private var solution: String {
        guard let ex = current else { return "" }
        switch ex {
        case .listen(let item, _): return item.text
        case .type(let item): return item.text
        case .trueFalse(let said, _): return said.text
        case .match: return ""
        case .bank(let item, _): return item.text
        case .gap(_, _, _, let answer, _): return answer
        case .dialog(_, let reply, _): return reply.text
        case .picture(let word, _): return word.text
        case .conversation(_, let reply, _): return reply.text
        }
    }

    private var canCheck: Bool {
        if finished { return true }
        if feedback != nil { return true }
        guard let ex = current else { return false }
        switch ex {
        case .listen: return picked != nil
        case .type: return !typed.trimmingCharacters(in: .whitespaces).isEmpty
        case .bank: return !built.isEmpty
        case .trueFalse, .match, .gap, .dialog, .picture, .conversation: return false
        }
    }

    private func advance() {
        if finished { dismiss(); return }
        if feedback == nil {
            guard let ex = current else { return }
            switch ex {
            case .type(let item):
                let ok = typed.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                    == item.text.lowercased()
                feedback = ok
                if ok { correct += 1 }
                progress.record(ok: ok, skill: "escribir")
                if !ok { progress.markMistake(item.id) }
            case .bank(let item, _):
                let ok = built.joined(separator: " ").lowercased() == item.text.lowercased()
                feedback = ok
                if ok { correct += 1 }
                progress.record(ok: ok, skill: "ordenar")
                if !ok { progress.markMistake(item.id) }
            default:
                break
            }
            return
        }
        if index + 1 >= exercises.count {
            finish(feedback == true)
        } else {
            index += 1
            typed = ""
            picked = nil
            built = []
            feedback = nil
        }
    }

    private func finish(_ ok: Bool) {
        finished = true
        progress.markDone(etapa, section, xp: 10 + correct * 2)
        if correct == exercises.count && !exercises.isEmpty { progress.markPerfect() }
        progress.markLearned(exercises.compactMap { currentItemID($0) })
    }

    /// El id del audio del ejercicio, para guardarlo como palabra vista.
    private func currentItemID(_ ex: Exercise) -> String? {
        switch ex {
        case .listen(let item, _): return item.id
        case .type(let item): return item.id
        case .trueFalse(let said, _): return said.id
        case .bank(let item, _): return item.id
        case .gap(let item, _, _, _, _): return item.id
        case .dialog(let said, _, _): return said.id
        case .picture(let word, _): return word.id
        case .conversation(let said, _, _): return said.id
        case .match(let pairs): return pairs.first?.id
        }
    }

    /// La habilidad que mide cada tipo de ejercicio, como en la web.
    private func skillFor(_ ex: Exercise?) -> String {
        guard let ex else { return "elegir" }
        switch ex {
        case .listen, .trueFalse: return "escuchar"
        case .type: return "escribir"
        case .bank, .dialog, .gap, .conversation: return "ordenar"
        case .picture: return "elegir"
        case .match: return "leer"
        }
    }

    private var currentItem: Item? {
        guard let ex = current else { return nil }
        switch ex {
        case .listen(let item, _): return item
        case .type(let item): return item
        case .trueFalse(let said, _): return said
        case .bank(let item, _): return item
        case .gap(let item, _, _, _, _): return item
        case .dialog(let said, _, _): return said
        case .picture(let word, _): return word
        case .conversation(let said, _, _): return said
        case .match(let pairs): return pairs.first
        }
    }

    private var result: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64))
                .foregroundStyle(Theme.yellow)
            Text("¡Lección terminada!")
                .font(.system(size: 26, weight: .black, design: .rounded))
            Text("\(correct) de \(exercises.count) bien")
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.muted)
            Button("Volver") { dismiss() }
                .buttonStyle(BigButtonStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    // MARK: - Respuestas correctas

    private func isGapRight(_ option: String) -> Bool {
        guard let ex = current, case .gap(_, _, _, let answer, _) = ex else { return false }
        return option.lowercased() == answer.lowercased()
    }

    private func pictureBackground(_ option: Item, _ word: Item) -> Color {
        guard feedback != nil else { return picked == option.text ? Theme.yellowSoft : Theme.surface2 }
        if option.id == word.id { return Theme.greenSoft }
        return picked == option.text ? Theme.redSoft : Theme.surface2
    }

    private func pictureBorder(_ option: Item, _ word: Item) -> Color {
        guard feedback != nil else { return picked == option.text ? Theme.yellow : Theme.line }
        if option.id == word.id { return Theme.green }
        return picked == option.text ? Theme.coral : Theme.line
    }

    private func isConversationRight(_ option: Item) -> Bool {
        guard let ex = current, case .conversation(_, let reply, _) = ex else { return false }
        return option.id == reply.id
    }

    private func isDialogRight(_ option: Item) -> Bool {
        guard let ex = current, case .dialog(_, let reply, _) = ex else { return false }
        return option.id == reply.id
    }

    // MARK: - Construcción de la lección

    private func build() {
        guard exercises.isEmpty, let etapaData = course.etapa(etapa),
              let sectionData = etapaData.s.first(where: { $0.n == section }) else { return }
        let items = sectionData.allItems
        guard items.count >= 4 else { return }

        var out: [Exercise] = []

        for item in items.shuffled().prefix(2) {
            let others = items.filter { $0.text != item.text }.shuffled().prefix(3)
            out.append(.listen(item, [item] + others))
        }

        if let first = items.shuffled().first {
            out.append(.type(first))
        }

        if let said = items.shuffled().first {
            let other = items.filter { $0.text != said.text }.shuffled().first ?? said
            out.append(.trueFalse(said, other))
        }

        out.append(.match(Array(items.shuffled().prefix(4))))

        // Ordenar la frase: frases de la sección, con dos palabras de más.
        if let phrase = sectionData.d.filter({ $0.text.split(separator: " ").count >= 3 }).shuffled().first {
            let words = phrase.text.replacingOccurrences(of: ".", with: "").split(separator: " ").map(String.init)
            let extras = words.filter { $0.count > 3 }.shuffled().prefix(2)
            out.append(.bank(phrase, (words + extras).shuffled()))
        }

        // Hueco en blanco: quita una palabra y ofrece tres.
        if let phrase = sectionData.d.filter({ $0.text.split(separator: " ").count >= 4 }).shuffled().first {
            let words = phrase.text.split(separator: " ").map(String.init)
            if let idx = words.firstIndex(where: { $0.count > 2 }) {
                let answer = words[idx].trimmingCharacters(in: CharacterSet(charactersIn: ".,!?"))
                let before = words[..<idx].joined(separator: " ")
                let after = words[(idx + 1)...].joined(separator: " ")
                var options = [answer]
                for item in items.shuffled() where options.count < 3 {
                    let candidate = item.text.split(separator: " ").first.map(String.init) ?? item.text
                    if !options.contains(where: { $0.lowercased() == candidate.lowercased() }) {
                        options.append(candidate)
                    }
                }
                out.append(.gap(phrase, before, after, answer, options.shuffled()))
            }
        }

        // Diálogo: la frase y la respuesta que le sigue en la sección.
        let dialogItems = sectionData.d
        if dialogItems.count >= 2 {
            let first = dialogItems[0]
            let reply = dialogItems[1]
            var options = [reply]
            for item in dialogItems.dropFirst(2) where options.count < 3 {
                options.append(item)
            }
            if options.count >= 2 {
                out.append(.dialog(first, reply, options.shuffled()))
            }
        }

        // Imagen: escucha la palabra y toca la tarjeta con esa palabra.
        if let word = items.shuffled().first {
            var options = [word]
            for item in items.shuffled() where options.count < 4 {
                if !options.contains(where: { $0.text == item.text }) { options.append(item) }
            }
            if options.count >= 3 {
                out.append(.picture(word, options.shuffled()))
            }
        }

        // Conversación: te dicen una frase y eliges la respuesta que toca.
        if dialogItems.count >= 3 {
            let prompt = dialogItems[0]
            let reply = dialogItems[1]
            var options = [reply]
            for item in dialogItems.dropFirst(2) where options.count < 3 { options.append(item) }
            if let other = items.first(where: { item in
                item.text != reply.text && !options.contains(where: { $0.text == item.text })
            }) {
                options.append(other)
            }
            if options.count >= 2 {
                out.append(.conversation(prompt, reply, options.shuffled()))
            }
        }

        exercises = out
        if let bankIndex = out.firstIndex(where: { if case .bank = $0 { return true } else { return false } }),
           case .bank(_, let words) = out[bankIndex] {
            pool = words
        }
    }
}

enum Exercise {
    case listen(Item, [Item])
    case type(Item)
    case trueFalse(Item, Item)
    case match([Item])
    case bank(Item, [String])
    case gap(Item, String, String, String, [String])
    case dialog(Item, Item, [Item])
    case picture(Item, [Item])
    case conversation(Item, Item, [Item])

    var title: String {
        switch self {
        case .listen: return "Escucha y elige"
        case .type: return "Escribe lo que oyes"
        case .trueFalse: return "¿Es lo que suena?"
        case .match: return "Toca cada palabra para oírla"
        case .bank: return "Ordena la frase"
        case .gap: return "Completa el espacio en blanco"
        case .dialog: return "Escucha y elige la respuesta"
        case .picture: return "Escucha y elige la palabra"
        case .conversation: return "Conversación · ¿qué respondes?"
        }
    }
}
