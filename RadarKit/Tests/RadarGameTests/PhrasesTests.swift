import XCTest
import RadarTypes
@testable import RadarGame

final class PhrasesTests: XCTestCase {
    func testSentences() {
        XCTAssertEqual(Phrases.sentences("Augen zu! Spieler 1 verschiebt ein Teil."), ["Augen zu!", "Spieler 1 verschiebt ein Teil."])
        XCTAssertEqual(Phrases.sentences("Zu wenig. Mindestens 5,5 Zentimeter."), ["Zu wenig.", "Mindestens 5,5 Zentimeter."])
        XCTAssertEqual(Phrases.sentences("Falsch gemerkt? Dann"), ["Falsch gemerkt?", "Dann"])
        XCTAssertEqual(Phrases.sentences(""), [])
    }

    func testClipNames() {
        XCTAssertEqual(Phrases.clip("Grün: weiter nach links."), "gruen-weiter-nach-links")
        XCTAssertEqual(Phrases.clip("Das Blatt hat eine andere Größe als vorher."), "das-blatt-hat-eine-andere-groesse-als-vorher")
        let all = Set(Phrases.all)
        XCTAssertEqual(all.count, Phrases.all.count, "a sentence stands there twice")
        XCTAssertEqual(Set(all.map(Phrases.clip)).count, all.count, "two sentences share a recording")
        for s in all { XCTAssertEqual(Phrases.sentences(s), [s]) }
    }

    func testNumbers() {
        XCTAssertEqual(Phrases.found(after: 0), "Gefunden nach einer Sekunde.")
        XCTAssertEqual(Phrases.found(after: 60), "Gefunden nach 60 Sekunden.")
        XCTAssertEqual(Phrases.found(after: 61), "Gefunden nach über einer Minute.")
        XCTAssertEqual(Phrases.found(after: 150), "Gefunden nach über zwei Minuten.")
        for s in 0...5000 { XCTAssertTrue(Phrases.all.contains(Phrases.found(after: s))) }
        for n in 0...20 { XCTAssertTrue(Phrases.all.contains(Phrases.grips(n))) }
        XCTAssertEqual(Phrases.least(4), "Mindestens 4 Zentimeter.")
    }

    func testLongListsAreCounted() {
        let six = (0..<6).map { Piece(color: $0 < 3 ? .rot : .blau, x: Double($0), y: 0) }
        XCTAssertEqual(Phrases.remembered(six), "Gemerkt: sechs Teile.")
        XCTAssertEqual(Phrases.remembered(Array(six.prefix(5))), "Gemerkt: drei rote, zwei blaue.")
    }

    /// The recordings belong to the app, so this looks into its folder
    func testEverySentenceHasARecording() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../../App/Stimme").standardized
        let there = Set(try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".m4a") })
        let wanted = Set(Phrases.all.map { Phrases.clip($0) + ".m4a" })
        XCTAssertEqual(wanted.subtracting(there).sorted(), [], "make them with werkzeug/stimme/sprechen.py")
        XCTAssertEqual(there.subtracting(wanted).sorted(), [], "nobody says these any more")
    }

    func testCoach() {
        var coach = Coach()
        let lay = coach.advice(.pattern, proving: false, heard: false)
        XCTAssertEqual(lay?.hasPrefix("Wenn das Muster liegt, sag: Merken."), true)
        coach.tell(lay!)
        XCTAssertNil(coach.advice(.pattern, proving: false, heard: true), "once in a game")
        XCTAssertNil(coach.advice(.clearing, proving: true, heard: false), "the pattern cannot be stored again")
        XCTAssertNotNil(coach.advice(.clearing, proving: false, heard: false))
        XCTAssertNotEqual(coach.advice(.rebuild, proving: false, heard: false), coach.advice(.rebuild, proving: false, heard: true))
        for phase in [Phase.corners, .empty, .colors, .theft] { XCTAssertNil(coach.advice(phase, proving: false, heard: false)) }
    }

    func testHelpNamesWhatWorks() {
        XCTAssertEqual(Coach.help(Coach.commands(.rebuild, canTap: false, heard: true)), "Du kannst sagen: Noch mal oder Neues Muster.")
        for phase in [Phase.pattern, .clearing, .rebuild] {
            for tap in [true, false] {
                for heard in [true, false] {
                    let commands = Coach.commands(phase, canTap: tap, heard: heard)
                    if !commands.isEmpty { XCTAssertTrue(Phrases.all.contains(Coach.help(commands))) }
                }
            }
        }
    }
}
