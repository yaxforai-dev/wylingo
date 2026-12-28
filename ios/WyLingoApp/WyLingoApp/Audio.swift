import Foundation
import AVFoundation

/// Reproduce un clip: primero el mp3 que va dentro de la app; si no está,
/// lo pide a la web (igual que hace la web V1.3b).
@MainActor
final class Audio: ObservableObject {
    static let shared = Audio()
    private var player: AVAudioPlayer?
    private let remote = "https://yaxforai-dev.github.io/wylingo/audio/"

    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    func play(_ item: Item?) {
        guard let item else { return }
        if playLocal(id: item.id) { return }
        fetchRemote(id: item.id, text: item.text)
    }

    func play(id: String, text: String = "") {
        if playLocal(id: id) { return }
        fetchRemote(id: id, text: text)
    }

    private func playLocal(id: String) -> Bool {
        // Los corregidos van dentro de la app en www-style: audio/<id>.mp3
        if let url = Bundle.main.url(forResource: id, withExtension: "mp3", subdirectory: "audio"), start(url) {
            return true
        }
        return false
    }

    private func fetchRemote(id: String, text: String) {
        guard let url = URL(string: remote + id + ".mp3") else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data, !data.isEmpty else {
                Task { @MainActor in self?.speak(text) }
                return
            }
            let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("\(id).mp3")
            try? data.write(to: tmp)
            Task { @MainActor in _ = self?.start(tmp) }
        }.resume()
    }

    private func start(_ url: URL) -> Bool {
        do {
            player?.stop()
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            player?.play()
            return true
        } catch {
            return false
        }
    }

    /// Último recurso: la voz del sistema en inglés británico.
    private func speak(_ text: String) {
        guard !text.isEmpty else { return }
        let utter = AVSpeechUtterance(string: text)
        utter.voice = AVSpeechSynthesisVoice(language: "en-GB")
        utter.rate = 0.46
        AVSpeechSynthesizer().speak(utter)
    }

    func stop() { player?.stop() }
}
