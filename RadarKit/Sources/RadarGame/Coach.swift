/// Tells the players what they can say. They look at the table and not at the screen, so it has to be said aloud, each
/// piece of advice once in a game and at the moment when the words begin to work. "Hilfe" brings it back.
public struct Coach: Sendable {
    private var told: Set<String> = []

    public init() {}

    /// The commands that make sense now, the most important one first. `heard`: there is a judgement that can be repeated.
    public static func commands(_ phase: Phase, canTap: Bool, heard: Bool) -> [VoiceCommand] {
        switch phase {
        case .pattern: canTap ? [.remember] : []
        case .clearing: canTap ? [.remember, .newPattern] : [.newPattern]
        case .rebuild: heard ? [.again, .newPattern] : [.newPattern]
        default: []
        }
    }

    /// What has not been said yet in this game and helps now, nil if there is nothing. It counts as said after `tell`.
    public func advice(_ phase: Phase, proving: Bool, heard: Bool) -> String? {
        let text: String? = switch phase {
        case .pattern: Self.lay
        case .clearing: proving ? nil : Self.correct
        case .rebuild: heard ? Self.repeats : Self.anew
        default: nil
        }
        return text.flatMap { told.contains($0) ? nil : $0 }
    }

    public mutating func tell(_ advice: String) { told.insert(advice) }

    /// The answer to "Hilfe"
    public static func help(_ commands: [VoiceCommand]) -> String {
        "Du kannst sagen: \(commands.filter { $0 != .help }.map(\.name).joined(separator: " oder "))."
    }

    private static let lay = "Wenn das Muster liegt, sag: Merken. Und wenn du nicht weiterweißt, sag: Hilfe."
    private static let correct = "Falsch gemerkt? Dann sag noch einmal: Merken."
    private static let anew = "Für ein anderes Muster sag: Neues Muster."
    private static let repeats = "Willst du das noch einmal hören? Dann sag: Noch mal."

    static let all = [lay, correct, anew, repeats] + [[.remember], [.newPattern], [.remember, .newPattern], [.again, .newPattern]].map(help)
}
