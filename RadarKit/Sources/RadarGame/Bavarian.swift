import Foundation

/// How the recordings say a sentence of `Phrases.all`. The screen, the log and the names of the recordings keep the German
/// of the books, only the voice speaks Bavarian.
///
/// Written for Qwen3-TTS: it splits "ia" into two syllables ("schi-abt"), so words with "ia" and "ea" are avoided. "zua" and
/// "zwoa" come out well, other words with "oa" and "ua" do not. Spellings that German reads the right way help: "worßt"
/// for "woaßt" (as in "Wort"), "Jetzert" for "jetzad", "Lehgs" because "Legs" comes out in English.
public enum Bavarian {
    /// What is said for a sentence, the usual wording first. Where there are several, the app picks one each time.
    public static func spoken(_ sentence: String) -> [String] {
        if let own = own[sentence] { return own }
        for (i, number) in numbers.enumerated() {
            if sentence == "\(Match.name(i)) muss jetzt wegschauen." { return ["Spieler \(number): jetz wegschaun!"] }
            if sentence == "Jetzt muss \(Match.name(i)) das Muster selbst nachbauen." {
                return ["Oiso? Spieler \(number): jetz selber nachbaun!", "Mach weida jetz! Spieler \(number): selber nachbaun!"]
            }
        }
        let plain = translate(sentence)
        // Nobody wants to hear the same sigh for every player and every round
        if sentence.hasSuffix(" gibt auf.") { return ["Oh mei! \(plain)", "Ja mei! \(plain)"] }
        if sentence.hasSuffix(" kann das eigene Muster nicht.") { return ["Ja mei! \(plain)", "Geh weida! \(plain)"] }
        if sentence.hasPrefix("Ich sehe ") { return ["Wos is des jetz? \(plain)"] }
        return [plain]
    }

    /// Name of the recording of one wording. "_" is in no name, so a second wording cannot take that of another sentence.
    public static func clip(_ sentence: String, _ wording: Int) -> String {
        Phrases.clip(sentence) + (wording == 0 ? "" : "_\(wording + 1)")
    }

    /// Every recording there has to be
    public static let recordings: [(name: String, text: String)] = Phrases.all.flatMap { s in
        spoken(s).enumerated().map { (clip(s, $0.offset), $0.element) }
    }

    /// Sentences with a wording of their own. The words after "sag" are commands and stay as the recogniser knows them.
    private static let own: [String: [String]] = [
        "Alles richtig!": ["Ois richtig!", "Ja mei, ois richtig!", "Doh schau her! Ois richtig!"],
        "Selbst gekonnt.": ["Selber gschafft!", "Doh schau her! Selber gschafft!"],
        "Nicht gefunden.": ["Oh mei! Ned gfundn.", "Ja mei! Ned gfundn."],
        "Das lag richtig.": ["Oh mei! Des is richtig gleng.", "Geh weida! Des is richtig gleng."],
        "Die lagen richtig.": ["Oh mei! De san richtig gleng.", "Geh weida! De san richtig gleng."],
        "Das ist ja peinlich leicht.": ["Des is ja peinlich leicht.", "Geh weida! Des is ja peinlich leicht."],
        "Leg mindestens zwei Teile.": ["Leg mindestens zwoa Teile hi."],
        "Alles liegt auf einem Haufen.": ["Wos is des jetz? Ois liegt auf am Haufn."],
        "Zwei Teile liegen fast aufeinander.": ["Zwoa Teile lieng fast aufananda."],
        "Rück sie auseinander.": ["Geh weida! Ruck de ausananda."],
        "Das Muster hatten wir gerade.": ["Geh weida! Des Muster hamma grad ghabt."],
        "Dafür brauche ich mindestens drei Teile.": ["Do brauch i mindestens drei Teile."],
        "Das Feld ist anders als vorher.": ["Wos is des jetz? Des Feld is anders ois vorher."],
        "Das Blatt liegt anders herum als vorher.": ["Wos is des jetz? Des Blattl liegt anders rum ois vorher."],
        "Das Blatt hat eine andere Größe als vorher.": ["Wos is des jetz? Des Blattl is anders groß ois vorher."],
        "Das alte Muster gilt nicht mehr.": ["Des oide Muster gilt nimma."],
        "Das Blatt oder das iPhone ist verrutscht.": ["Oh mei! Des Blattl oder des iPhone is verrutscht."],
        "Die Hütchen oder das iPhone sind verrutscht.": ["Oh mei! De Hütchen oder des iPhone san verrutscht."],
        "Richte das Blatt neu aus.": ["Geh weida! Richt des Blattl nei aus.", "Mach weida jetz! Richt des Blattl nei aus."],
        "Richte das Feld neu aus.": ["Geh weida! Richt des Feld nei aus.", "Mach weida jetz! Richt des Feld nei aus."],
        "Austauschen gilt nicht.": ["Wos is des jetz? Austauschn gilt ned."],
        "Das sind andere Farben.": ["Des san andere Farbn."],
        "Nur eins ist erlaubt.": ["Bloß oans is erlaubt."],
        "Zu wenig.": ["Geh weida! Des is z weng.", "Ja mei! Des is z weng."],
        "Augen zu!": ["Aung zua!"],
        "Augen auf!": ["Aung auf!", "Oiso? Aung auf!", "Jetzert! Aung auf!"],
        "Jetzt sind wir so weit.": ["Jetz samma soweit."],
        "Du kannst wieder herschauen.": ["Konnst wieda herschaung."],
        "Weißt du noch alles?": ["Und, worßt no ois?", "Jetzert! Worßt no ois?"],
        "Ein Teil liegt falsch.": ["Or Teil liegt foisch. Lehgs so hie wie davor.", "A Teil liegt foisch. Lehgs so hie wie davor."],
        "Pause.": ["Pause."],
        "Ohne Fehlgriff.": ["Ohne Fehlgriff."],
        "Ein Fehlgriff.": ["Oah Fehlgriff."],
        "Gefunden nach 2 Sekunden.": ["Gfundn nach zwoa Sekundn."],
        "Gefunden nach einer Sekunde.": ["Gfundn nach a Sekundn."],
        "Gefunden nach über einer Minute.": ["Gfundn nach über a Minutn."],
        "Wenn das Muster liegt, sag: Merken.": ["Wenn des Muster liegt, sogst: Merken."],
        "Und wenn du nicht weiterweißt, sag: Hilfe.": ["Und wennst ned weida kimmst, dann sogst: Hilfe."],
        "Falsch gemerkt?": ["Oiso? Foisch gmerkt?"],
        "Dann sag noch einmal: Merken.": ["Dann sogst no amoi: Merken."],
        "Für ein anderes Muster sag: Neues Muster.": ["Für a anders Muster sogst: Neues Muster."],
        "Willst du das noch einmal hören?": ["Wuist des no amoi hörn?"],
        "Dann sag: Noch mal.": ["Dann sogst: Noch mal."],
    ]

    private static let numbers = ["oans", "zwoa", "drei", "vier"]

    private static let words: [String: String] = [
        "Gemerkt": "Gmerkt", "Gefunden": "Gfundn", "Verschoben": "Verschobn", "verschobene": "verschobne", "verschiebt": "bewegt",
        "ein": "a", "Ein": "A", "zwei": "zwoa", "Zwei": "Zwoa", "sieben": "siebn", "Sieben": "Siebn",
        "rotes": "rots", "gelbes": "gelbs", "grünes": "grüns", // "a blaus" sounds like "Applaus"
        "fehlen": "fehln", "weiter": "weida", "vorderen": "vordern", "Kante": "Kantn", "der": "da",
        "das": "des", "Das": "Des", "nicht": "ned", "eigene": "eigne", "selbst": "selber", "nachbauen": "nachbaun", "Jetzt": "Jetz", "jetzt": "jetz", 
        "Ich": "I", "sehe": "seh", "Sekunden": "Sekundn", "Minuten": "Minutn",
    ]

    private static func translate(_ sentence: String) -> String {
        // The commands stay as they are
        if let colon = sentence.range(of: "sagen: ") { return "Du konnst sogn: \(sentence[colon.upperBound...])" }
        if sentence.hasPrefix("Ein Punkt ") { return translate("Oah Punkt \(sentence.dropFirst(10))") }
        var text = "", word = ""
        func done() {
            text += words[word] ?? word
            word = ""
        }
        for c in sentence {
            if c.isLetter || c.isNumber { word.append(c) } else {
                done()
                text.append(c)
            }
        }
        done()
        for (i, number) in numbers.enumerated() {
            text = text.replacingOccurrences(of: "für Spieler \(i + 1)", with: "fürn Spieler \(number)")
                .replacingOccurrences(of: "Spieler \(i + 1) ", with: "Da Spieler \(number) ")
        }
        return text
    }
}
