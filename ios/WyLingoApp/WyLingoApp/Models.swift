import Foundation

/// Un par [texto, id de Drive del audio], igual que en la web.
struct Item: Decodable, Hashable {
    let text: String
    let id: String

    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        text = try c.decode(String.self)
        id = try c.decode(String.self)
    }
}

struct Section: Decodable, Identifiable {
    let n: Int
    let t: String
    let v: [Item]
    let vb: [Item]
    let vf: [Item]
    let g: [Item]
    let d: [Item]
    let st: Item?
    let rd: Item?

    var id: Int { n }
    var title: String { t }
    var allItems: [Item] { v + vb + vf + d }
}

struct Etapa: Decodable, Identifiable {
    let n: Int
    let cefr: String
    let name: String
    let count: Int
    let items: Int
    let s: [Section]

    var id: Int { n }
}

/// Carga los temarios que viajan dentro de la app.
@MainActor
final class Course: ObservableObject {
    @Published private(set) var etapas: [Etapa] = []
    @Published private(set) var ready = false

    init() { load() }

    private func load() {
        var out: [Etapa] = []
        let decoder = JSONDecoder()
        for n in 1...8 {
            guard let url = Bundle.main.url(forResource: "etapa-\(n)", withExtension: "json", subdirectory: "data"),
                  let data = try? Data(contentsOf: url),
                  let etapa = try? decoder.decode(Etapa.self, from: data) else { continue }
            out.append(etapa)
        }
        etapas = out
        ready = !out.isEmpty
    }

    func etapa(_ n: Int) -> Etapa? { etapas.first { $0.n == n } }
}

/// Una habilidad medida: aciertos y total, como en la web.
struct SkillStat: Codable, Hashable {
    var ok = 0
    var total = 0
    var pct: Int { total > 0 ? Int((Double(ok) / Double(total) * 100).rounded()) : 0 }
}

/// El progreso se guarda en el móvil, como en la web.
@MainActor
final class Progress: ObservableObject {
    @Published var etapa = 1
    @Published var section = 1
    @Published var completed: [String] = []
    @Published var xp = 0
    @Published var gems = 20
    @Published var hearts = 5
    @Published var freeze = 0
    @Published var goal = 50
    @Published var days: [String: Bool] = [:]
    @Published var mistakes: [String] = []
    @Published var learned: [String] = []
    @Published var correct = 0
    @Published var wrong = 0
    @Published var perfect = 0
    @Published var dayXp = 0
    @Published var daySections = 0
    @Published var dayCorrect = 0
    @Published var weekXp = 0
    @Published var weekSections = 0
    @Published var weekCorrect = 0
    @Published var weekPerfect = 0
    @Published var timedBest = 0
    @Published var placementEtapa = 0
    @Published var placementScore = 0
    @Published var claimed: [String] = []
    @Published var sound = true
    @Published var mic = true
    @Published var noHearts = false
    @Published var boostUntil: Double = 0
    @Published var skills: [String: SkillStat] = [:]

    private let key = "wylingo.progress.v2"
    private var day = Progress.todayKey()
    private var week = Progress.weekKey()

    struct Snapshot: Codable {
        var etapa: Int
        var section: Int
        var completed: [String]
        var xp: Int
        var gems: Int
        var hearts: Int
        var freeze: Int
        var goal: Int
        var days: [String: Bool]
        var mistakes: [String]
        var learned: [String]
        var correct: Int
        var wrong: Int
        var perfect: Int
        var dayXp: Int
        var daySections: Int
        var dayCorrect: Int
        var weekXp: Int
        var weekSections: Int
        var weekCorrect: Int
        var weekPerfect: Int
        var timedBest: Int
        var placementEtapa: Int
        var placementScore: Int
        var claimed: [String]
        var sound: Bool
        var mic: Bool
        var noHearts: Bool
        var boostUntil: Double
        var skills: [String: SkillStat]
    }

    init() { load() }

    // MARK: - Fechas

    static func todayKey(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    static func weekKey(_ date: Date = Date()) -> String {
        var cal = Calendar(identifier: .iso8601)
        cal.firstWeekday = 2
        let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return "\(comps.yearForWeekOfYear ?? 0)-W\(comps.weekOfYear ?? 0)"
    }

    static func monthKey(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM"
        return f.string(from: date)
    }

    /// Si cambia el día o la semana, los contadores vuelven a cero.
    func rollPeriods() {
        let today = Progress.todayKey()
        if today != day {
            day = today
            dayXp = 0
            daySections = 0
            dayCorrect = 0
            save()
        }
        let thisWeek = Progress.weekKey()
        if thisWeek != week {
            week = thisWeek
            weekXp = 0
            weekSections = 0
            weekCorrect = 0
            weekPerfect = 0
            save()
        }
    }

    // MARK: - Lecturas

    func key(_ e: Int, _ s: Int) -> String { "\(e)-\(s)" }
    func isDone(_ e: Int, _ s: Int) -> Bool { completed.contains(key(e, s)) }

    var streak: Int {
        var count = 0
        var date = Date()
        if days[Progress.todayKey(date)] != true {
            guard let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: date) else { return 0 }
            date = yesterday
            if days[Progress.todayKey(date)] != true { return 0 }
        }
        while days[Progress.todayKey(date)] == true {
            count += 1
            guard let prev = Calendar.current.date(byAdding: .day, value: -1, to: date) else { break }
            date = prev
        }
        return count
    }

    var leagueName: String {
        if xp >= 4000 { return "Liga Diamante" }
        if xp >= 2000 { return "Liga Rubí" }
        if xp >= 1000 { return "Liga Oro" }
        if xp >= 400 { return "Liga Plata" }
        return "Liga Bronce"
    }

    var accuracy: Int {
        let total = correct + wrong
        return total > 0 ? Int((Double(correct) / Double(total) * 100).rounded()) : 100
    }

    var monthDaysPracticed: Int {
        let prefix = Progress.monthKey()
        return days.filter { $0.key.hasPrefix(prefix) && $0.value }.count
    }

    var boostMinutes: Int {
        let left = boostUntil - Date().timeIntervalSince1970
        return left > 0 ? Int((left / 60).rounded(.up)) : 0
    }

    func isClaimed(_ id: String) -> Bool { claimed.contains(id) }

    func claim(_ id: String) -> Bool {
        if claimed.contains(id) { return false }
        claimed.append(id)
        save()
        return true
    }

    func addGems(_ n: Int) {
        gems += n
        save()
    }

    // MARK: - Escrituras

    /// Apunta un ejercicio hecho: cuenta para la precisión y para la habilidad.
    func record(ok: Bool, skill: String) {
        rollPeriods()
        if ok {
            correct += 1
            dayCorrect += 1
            weekCorrect += 1
        } else {
            wrong += 1
        }
        var stat = skills[skill] ?? SkillStat()
        stat.total += 1
        if ok { stat.ok += 1 }
        skills[skill] = stat
        save()
    }

    func addXP(_ gained: Int) {
        rollPeriods()
        let real = boostMinutes > 0 ? gained * 2 : gained
        xp += real
        dayXp += real
        weekXp += real
        save()
    }

    func markLearned(_ ids: [String]) {
        for id in ids where !learned.contains(id) { learned.append(id) }
        save()
    }

    func markMistake(_ id: String) {
        if !mistakes.contains(id) { mistakes.append(id) }
        save()
    }

    func clearMistake(_ id: String) {
        mistakes.removeAll { $0 == id }
        save()
    }

    func markDone(_ e: Int, _ s: Int, xp gained: Int) {
        rollPeriods()
        let k = key(e, s)
        if !completed.contains(k) { completed.append(k) }
        addXP(gained)
        daySections += 1
        weekSections += 1
        days[Progress.todayKey()] = true
        save()
    }

    func markPerfect() {
        perfect += 1
        weekPerfect += 1
        save()
    }

    func useHeart() {
        if noHearts { return }
        hearts = max(0, hearts - 1)
        save()
    }

    func refillHearts() {
        hearts = 5
        save()
    }

    func reset() {
        etapa = 1
        section = 1
        completed = []
        xp = 0
        gems = 20
        hearts = 5
        freeze = 0
        goal = 50
        days = [:]
        mistakes = []
        learned = []
        correct = 0
        wrong = 0
        perfect = 0
        dayXp = 0
        daySections = 0
        dayCorrect = 0
        weekXp = 0
        weekSections = 0
        weekCorrect = 0
        weekPerfect = 0
        timedBest = 0
        placementEtapa = 0
        placementScore = 0
        claimed = []
        skills = [:]
        save()
    }

    var lessonsToday: Int { daySections }

    func save() {
        let snap = Snapshot(etapa: etapa, section: section, completed: completed, xp: xp,
                            gems: gems, hearts: hearts, freeze: freeze, goal: goal,
                            days: days, mistakes: mistakes, learned: learned,
                            correct: correct, wrong: wrong, perfect: perfect,
                            dayXp: dayXp, daySections: daySections, dayCorrect: dayCorrect,
                            weekXp: weekXp, weekSections: weekSections,
                            weekCorrect: weekCorrect, weekPerfect: weekPerfect,
                            timedBest: timedBest, placementEtapa: placementEtapa,
                            placementScore: placementScore, claimed: claimed,
                            sound: sound, mic: mic, noHearts: noHearts,
                            boostUntil: boostUntil, skills: skills)
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        etapa = snap.etapa
        section = snap.section
        completed = snap.completed
        xp = snap.xp
        gems = snap.gems
        hearts = snap.hearts
        freeze = snap.freeze
        goal = snap.goal
        days = snap.days
        mistakes = snap.mistakes
        learned = snap.learned
        correct = snap.correct
        wrong = snap.wrong
        perfect = snap.perfect
        dayXp = snap.dayXp
        daySections = snap.daySections
        dayCorrect = snap.dayCorrect
        weekXp = snap.weekXp
        weekSections = snap.weekSections
        weekCorrect = snap.weekCorrect
        weekPerfect = snap.weekPerfect
        timedBest = snap.timedBest
        placementEtapa = snap.placementEtapa
        placementScore = snap.placementScore
        claimed = snap.claimed
        sound = snap.sound
        mic = snap.mic
        noHearts = snap.noHearts
        boostUntil = snap.boostUntil
        skills = snap.skills
    }
}
