import AVFoundation
import CoreMedia
import RadarGame
import Speech

/// The recogniser of iOS 26. It listens to one endless stream, where SFSpeechRecognizer needs a new request for every
/// call: on an iPhone 17 Pro beside ARKit that one answered seconds late or never. It uses only the German that is on the
/// device already and never fetches any.
@available(iOS 26, *)
@MainActor
final class Transcript {
    enum News: Sendable {
        case text(String), final([HeardWord]), failed(String)
    }

    private let feeder: Feeder
    private let analyzer: SpeechAnalyzer
    private var reader: Task<Void, Never>?
    /// s of sound; what was said before belongs to the past
    private var from = 0.0

    static func german() async -> Locale? {
        guard SpeechTranscriber.isAvailable else { return nil }
        return await SpeechTranscriber.installedLocales.first { $0.identifier(.bcp47) == "de-DE" }
    }

    init(_ german: Locale, _ then: @escaping @MainActor (News) -> Void) async throws {
        let ears = SpeechTranscriber(locale: german, transcriptionOptions: [], reportingOptions: [.volatileResults, .fastResults],
                                     attributeOptions: [.audioTimeRange, .transcriptionConfidence])
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [ears]) else { throw Trouble.format }
        let (stream, feed) = AsyncStream<AnalyzerInput>.makeStream()
        feeder = Feeder(format, feed)
        analyzer = SpeechAnalyzer(modules: [ears], options: .init(priority: .userInitiated, modelRetention: .lingering))
        let hints = AnalysisContext()
        hints.contextualStrings[.general] = Listener.hints
        try await analyzer.setContext(hints)
        try await analyzer.start(inputSequence: stream)
        reader = Task { [weak self] in
            do {
                for try await result in ears.results {
                    guard let self, !Task.isCancelled else { return }
                    guard result.range.end.seconds > from else { continue }
                    then(result.isFinal ? .final(words(result.text)) : .text(String(result.text.characters)))
                }
            } catch { if !Task.isCancelled { then(.failed("\((error as NSError).code)")) } }
        }
    }

    private enum Trouble: Error { case format }

    /// For the thread of the microphone
    var take: @Sendable (AVAudioPCMBuffer) -> Void { { [feeder] in feeder.take($0) } }

    /// Asks for the final text of all that was said. It comes with the confidence, which an unfinished one lacks.
    func finalize() {
        Task { [analyzer] in try? await analyzer.finalize(through: nil) }
    }

    /// Forgets what was said until now
    func cut() {
        guard feeder.seconds > from else { return }
        from = feeder.seconds
        finalize()
    }

    func close() {
        reader?.cancel()
        feeder.end()
        Task { [analyzer] in await analyzer.cancelAndFinishNow() }
    }

    private func words(_ text: AttributedString) -> [HeardWord] {
        text.runs.compactMap { run in
            guard let range = run.audioTimeRange, range.end.seconds > from else { return nil }
            return HeardWord(String(text[run.range].characters), confidence: run.transcriptionConfidence ?? 0, at: range.start.seconds, duration: range.duration.seconds)
        }
    }

    /// Turns the sound of the microphone into what the recogniser takes
    private final class Feeder: @unchecked Sendable {
        private let format: AVAudioFormat, feed: AsyncStream<AnalyzerInput>.Continuation
        private let lock = NSLock()
        private var converter: AVAudioConverter?, frames = 0

        init(_ format: AVAudioFormat, _ feed: AsyncStream<AnalyzerInput>.Continuation) { self.format = format; self.feed = feed }

        /// s of sound that have gone in
        var seconds: Double { lock.withLock { Double(frames) / format.sampleRate } }

        func take(_ buffer: AVAudioPCMBuffer) {
            lock.withLock {
                if converter?.inputFormat != buffer.format {
                    converter = AVAudioConverter(from: buffer.format, to: format)
                    converter?.primeMethod = .none
                }
                let room = AVAudioFrameCount(Double(buffer.frameLength) * format.sampleRate / buffer.format.sampleRate) + 16
                guard let converter, let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: room) else { return }
                nonisolated(unsafe) var given = false
                nonisolated(unsafe) let sound = buffer
                converter.convert(to: out, error: nil) { _, status in
                    status.pointee = given ? .noDataNow : .haveData
                    defer { given = true }
                    return given ? nil : sound
                }
                guard out.frameLength > 0 else { return }
                frames += Int(out.frameLength)
                feed.yield(AnalyzerInput(buffer: out))
            }
        }

        func end() { feed.finish() }
    }
}
