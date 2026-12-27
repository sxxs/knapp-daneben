import RadarTypes

/// Everything the app says aloud is made of whole sentences, and each of them has a recording in `App/Stimme`. The
/// recordings are made in advance (see werkzeug/stimme), so a sentence that is new or changed has to be in `all`.
public enum Phrases {
    /// The sentences of a text, each with its mark at the end
    public static func sentences(_ text: String) -> [String] {
        var all: [String] = [], one = ""
        for c in text {
            if one.isEmpty, c == " " { continue }
            // "5,5" has no point, so a point is always an end
            if c == " ", let end = one.last, ".!?".contains(end) {
                all.append(one)
                one = ""
            } else { one.append(c) }
        }
        return one.isEmpty ? all : all + [one]
    }

    /// Name of the recording, without its ending: "gruen-weiter-nach-links"
    public static func clip(_ sentence: String) -> String {
        var name = ""
        for c in sentence.lowercased() {
            switch c {
            case "ä": name += "ae"
            case "ö": name += "oe"
            case "ü": name += "ue"
            case "ß": name += "ss"
            case "a"..."z", "0"..."9": name.append(c)
            default: if !name.isEmpty, name.last != "-" { name += "-" }
            }
        }
        return name.last == "-" ? String(name.dropLast()) : name
    }

    /// "Gemerkt: zwei rote, ein gelbes." Nobody listens to a list of eight, and the screen shows it anyway.
    static func remembered(_ pieces: [Piece]) -> String {
        pieces.count > listed ? "Gemerkt: \(numberWord(pieces.count)) Teile." : rememberText(pieces)
    }

    /// "Gefunden nach 12 Sekunden." Beyond a minute nobody counts them.
    static func found(after seconds: Int) -> String {
        let minutes = seconds / 60
        return switch seconds {
        case ...1: "Gefunden nach einer Sekunde."
        case ...60: "Gefunden nach \(seconds) Sekunden."
        default: "Gefunden nach über \(minutes == 1 ? "einer Minute" : "\(minutes > 9 ? "zehn" : numberWord(minutes)) Minuten")."
        }
    }

    static func grips(_ n: Int) -> String {
        n == 0 ? "Ohne Fehlgriff." : n == 1 ? "Ein Fehlgriff." : n > 9 ? "Viele Fehlgriffe." : "\(capital(numberWord(n))) Fehlgriffe."
    }

    static func least(_ cm: Double) -> String {
        let text = decimal(cm)
        return "Mindestens \(text.hasSuffix(",0") ? String(text.dropLast(2)) : text) Zentimeter."
    }

    private static let listed = 5

    /// Every sentence with a recording. What is not in here, such as a tolerance somebody has set by hand, is said by the
    /// voice of the phone.
    public static let all: [String] = {
        let colors = PieceColor.allCases, players = (0..<4).map(Match.name)
        /// Every choice of 1 to `most` pieces, whatever their order
        func choices(_ most: Int) -> [[PieceColor]] {
            var all: [[PieceColor]] = [], last: [[PieceColor]] = [[]]
            for _ in 0..<most {
                last = last.flatMap { some in colors.filter { c in some.last.map { colors.firstIndex(of: $0)! <= colors.firstIndex(of: c)! } ?? true }.map { some + [$0] } }
                all += last
            }
            return all
        }
        func piece(_ c: PieceColor) -> Piece { Piece(color: c, x: 0, y: 0) }

        var s = choices(listed).map { rememberText($0.map(piece)) } + (listed + 1...9).map { "Gemerkt: \(numberWord($0)) Teile." }
        s += choices(4).map(missingText)
        let ways: [Direction] = [.left, .right, .away, .closer]
        for c in colors {
            let info = ColorInfo.of(c)
            s += ways.map { "\(capital(info.name)): \($0.text)." }
            for which in ["linke", "rechte", "vordere", "hintere"] { s += ways.map { "Das \(which) \(info.many) Teil: \($0.text)." } }
            s.append("Verschoben war \(info.wording(1)) Teil.")
        }
        for p in players {
            s += ["\(p) gibt auf.", "Jetzt muss \(p) das Muster selbst nachbauen.", "\(p) kann das eigene Muster nicht.", "\(p) verschiebt ein Teil.",                  "Ein Punkt für \(p).", "Zwei Punkte für \(p).", "Drei Punkte für \(p)."]
        }
        s += players.prefix(2).map { "\($0) muss jetzt wegschauen." }
        s += (1...60).map(found(after:)) + (1...10).map { found(after: $0 * 60 + 1) } + (0...10).map(grips) + [5.5, 4, 3].map(least)
        s += (2...8).map { "Ich sehe \(numberWord($0)) verschobene Teile." }
        s += ["Das Feld ist anders als vorher.", "Das Blatt liegt anders herum als vorher.", "Das Blatt hat eine andere Größe als vorher.",
              "Das alte Muster gilt nicht mehr.", "Augen zu!", "Augen auf!", "Jetzt sind wir so weit.", "Du kannst wieder herschauen.", "Weißt du noch alles?", "Ein Teil liegt falsch.", "Nicht gefunden.", "Selbst gekonnt.",
              "Alles richtig!", "Das lag richtig.", "Die lagen richtig.", "Das ist ja peinlich leicht.", "Leg mindestens zwei Teile.",
              "Alles liegt auf einem Haufen.", "Zwei Teile liegen fast aufeinander.", "Rück sie auseinander.", "Das Muster hatten wir gerade.",
              "Dafür brauche ich mindestens drei Teile.", "Das Blatt oder das iPhone ist verrutscht.", "Richte das Blatt neu aus.",
              "Die Hütchen oder das iPhone sind verrutscht.", "Richte das Feld neu aus.", "Austauschen gilt nicht.", "Das sind andere Farben.",
              "Nur eins ist erlaubt.", "Zu wenig.", "Pause."]
        return s + Coach.all.flatMap(sentences)
    }()
}
