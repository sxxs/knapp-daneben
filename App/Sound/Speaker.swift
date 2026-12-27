import AVFoundation
import RadarGame
import RadarLog

/// Says "Gemerkt: zwei rote, ein gelbes." with the recordings in `Stimme`. When one of the sentences has none, the voice of
/// the phone says the whole text. Speech may fail or come late, nothing waits for it.
@MainActor
final class Speaker {
    private let synthesizer = AVSpeechSynthesizer()
    private let ends = Ends()
    /// The recordings of the present text, one after the other
    private var clips: [AVAudioPlayer] = []
    private var voice: AVSpeechSynthesisVoice?
    private var observer: NSObjectProtocol?
    private var timeout: Task<Void, Never>?
    var silent = false
    /// 0 to 1, as the ear counts
    var volume = 1.0
    var isBusy: Bool { ends.current != nil }
    /// The app begins or stops to speak
    var onBusy: ((Bool) -> Void)?

    init() {
        synthesizer.delegate = ends
        ends.then = { [weak self] in self?.finished($0) }
        // Somebody may load a better voice while the app is running
        observer = NotificationCenter.default.addObserver(forName: AVSpeechSynthesizer.availableVoicesDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.prepare() }
        }
    }

    /// The first look at the list of voices takes a moment, so it happens before the game starts
    func prepare() {
        Task.detached(priority: .utility) {
            let best = Self.best(AVSpeechSynthesisVoice.speechVoices())?.identifier
            await MainActor.run { self.voice = best.flatMap(AVSpeechSynthesisVoice.init(identifier:)) ?? AVSpeechSynthesisVoice(language: "de-DE") }
        }
    }

    /// Premium, then enhanced, as far as somebody has loaded them. Among the simple ones Eloquence sounds most like a robot.
    nonisolated static func best(_ voices: [AVSpeechSynthesisVoice]) -> AVSpeechSynthesisVoice? {
        func rank(_ v: AVSpeechSynthesisVoice) -> Int {
            4 * v.quality.rawValue + (v.identifier.contains("eloquence") ? 0 : 2) + (v.language == "de-DE" ? 1 : 0)
        }
        return voices.filter { $0.language.hasPrefix("de") && $0.voiceTraits.isDisjoint(with: [.isNoveltyVoice, .isPersonalVoice]) }.max { rank($0) < rank($1) }
    }

    /// nil if a sentence is missing: two voices in one text would sound like two people
    private static func recordings(_ text: String) -> [AVAudioPlayer]? {
        let sentences = Phrases.sentences(text)
        let players = sentences.compactMap { sentence in
            // Any of its wordings will do
            Bavarian.spoken(sentence).indices.shuffled().lazy.compactMap {
                Bundle.main.url(forResource: Bavarian.clip(sentence, $0), withExtension: "m4a").flatMap { try? AVAudioPlayer(contentsOf: $0) }
            }.first
        }
        return players.isEmpty || players.count < sentences.count ? nil : players
    }

    func say(_ text: String) {
        synthesizer.stopSpeaking(at: .immediate)
        clips.forEach { $0.stop() }
        clips = Self.recordings(text) ?? []
        guard let first = clips.first else { return synthesize(text) }
        for clip in clips {
            clip.delegate = ends
            clip.volume = silent ? 0 : Float(volume * volume)
            clip.prepareToPlay()
        }
        begin(ObjectIdentifier(first), atMost: 2 + clips.map(\.duration).reduce(0, +))
        first.play()
        Recorder.shared.note(.sound, "Ansage: \(text)", ["voice": .text("Aufnahme"), "silent": .flag(silent)])
    }

    private func begin(_ words: ObjectIdentifier, atMost seconds: Double) {
        ends.current = words
        onBusy?(true)
        timeout?.cancel()
        timeout = Task { [weak self] in
            // Speech that never comes is not reported either
            try? await Task.sleep(for: .seconds(seconds))
            guard let self, !Task.isCancelled, let current = ends.current else { return }
            clips = []
            finished(current)
        }
    }

    private func synthesize(_ text: String) {
        let words = AVSpeechUtterance(string: text)
        words.voice = voice ?? AVSpeechSynthesisVoice(language: "de-DE")
        words.volume = silent ? 0 : Float(volume * volume)
        begin(ObjectIdentifier(words), atMost: 4 + 0.15 * Double(text.count))
        synthesizer.speak(words)
        Recorder.shared.note(.sound, "Ansage: \(text)", ["voice": .text(words.voice?.identifier ?? "keine"), "silent": .flag(silent)])
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        clips.forEach { $0.stop() }
        clips = []
        if let current = ends.current { finished(current) }
    }

    /// Only the end of the last utterance is silence. The one before it may report its end later.
    private func finished(_ words: ObjectIdentifier) {
        guard ends.current == words else { return }
        clips = Array(clips.dropFirst())
        if let next = clips.first {
            ends.current = ObjectIdentifier(next)
            next.play()
            return
        }
        ends.current = nil
        timeout?.cancel()
        onBusy?(false)
    }

    @MainActor private final class Ends: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
        var current: ObjectIdentifier?
        var then: ((ObjectIdentifier) -> Void)?

        private nonisolated func tell(_ words: AnyObject) {
            let id = ObjectIdentifier(words)
            DispatchQueue.main.async { MainActor.assumeIsolated { self.then?(id) } }
        }
        nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish words: AVSpeechUtterance) { tell(words) }
        nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel words: AVSpeechUtterance) { tell(words) }
        nonisolated func audioPlayerDidFinishPlaying(_ clip: AVAudioPlayer, successfully: Bool) { tell(clip) }
    }
}
