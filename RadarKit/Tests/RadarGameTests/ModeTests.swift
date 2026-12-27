import XCTest
import RadarTypes
@testable import RadarGame

/// The rules among several players, without any camera.
final class ModeTests: GameTable {
    private let far = [P(.rot, 5, 5), P(.gelb, 15, 15), P(.blau, 25, 6)]
    private let crowd = [P(.rot, 5, 5), P(.rot, 15, 5), P(.gelb, 8, 15), P(.blau, 25, 14)]

    private func begin(_ mode: Mode, _ players: Int) {
        _ = game.play(mode, players: players, now: now)
        reachPattern()
    }

    /// Lays pieces and taps
    @discardableResult private func store(_ pieces: [Piece]) -> [Effect] {
        change(pieces)
        run(0.5)
        XCTAssertTrue(game.canTap)
        _ = game.tap(now: now)
        return run(1.5)
    }

    private func clear() {
        change([])
        run(1.5)
        XCTAssertEqual(game.phase, .rebuild)
    }

    private func put(_ pieces: [Piece], _ i: Int, _ x: Double, _ y: Double) -> [Piece] {
        var p = pieces
        (p[i].x, p[i].y) = (x, y)
        return p
    }

    // MARK: Colours

    func testFewerColoursAreLearnedAfterATap() {
        _ = game.sheetPlaced(now: now, size: .landscape)
        run(1.5)
        XCTAssertFalse(game.canTap, "nothing lies there")
        change([four[0], four[3]])
        run(1.5)
        XCTAssertEqual(game.phase, .colors, "more may follow")
        XCTAssertEqual(game.note, "Ich sehe zwei Teile in zwei Farben.")
        XCTAssertTrue(game.canTap)
        _ = game.tap(now: now)
        XCTAssertEqual(game.title, "Moment …")
        run(1.5)
        XCTAssertEqual(game.phase, .pattern)
        XCTAssertEqual(game.learned?.map(\.color), [.rot, .blau])
    }

    /// The marks have taught the four paints. White dice are played all the same.
    func testWhiteAndBlackAfterTheMarks() {
        _ = game.sheetPlaced(now: now, size: .landscape, learned: PieceColor.paints.map { LearnedColor(color: $0, hue: ColorInfo.of($0).hue, saturation: 0.7) })
        run(1.5)
        XCTAssertEqual(game.phase, .pattern)
        let pattern = [P(.weiss, 5, 5), P(.weiss, 20, 5), P(.schwarz, 12, 15)]
        XCTAssertEqual(spoken(store(pattern)), ["Gemerkt: zwei weiße, ein schwarzes."])
        clear()
        change(put(pattern, 2, 25, 6))
        run(3)
        XCTAssertEqual(game.verdict?.items.filter { !$0.hit }.map(\.color), [.schwarz])
        change(pattern)
        XCTAssertTrue(spoken(run(3)).contains { $0.contains("richtig") } || game.phase == .pattern)
    }

    /// A light on the lacquer looks like something white
    func testAWhiteSpotDoesNotDisturbARoundWithoutWhite() {
        begin(.rebuild, 1)
        store(far)
        change([P(.weiss, 10, 10)])
        run(1.5)
        XCTAssertEqual(game.phase, .rebuild)
        change(far + [P(.weiss, 10, 10)])
        run(3)
        XCTAssertEqual(game.phase, .pattern, "won")
    }

    func testOneColourIsEnoughForARound() {
        _ = game.sheetPlaced(now: now, size: .landscape)
        run(1.5)
        change([four[2]])
        run(1.5)
        _ = game.tap(now: now)
        run(1.5)
        XCTAssertTrue(game.note.hasPrefix("Eine Farbe gelernt: grün."))
        XCTAssertEqual(spoken(store([P(.gruen, 5, 5), P(.gruen, 20, 5), P(.gruen, 12, 15)])), ["Gemerkt: drei grüne."])
        clear()
        change([P(.gruen, 12, 15), P(.gruen, 5, 6), P(.gruen, 20, 5)])
        run(2.5)
        XCTAssertEqual(game.verdict?.won, true)
    }

    // MARK: Whoever lays must be able to build

    func testEasyPatternsAreRefused() {
        begin(.rebuild, 2)
        XCTAssertTrue(game.task.hasPrefix("Spieler 1 legt."))
        var e = store([P(.rot, 5, 5)])
        XCTAssertEqual(spoken(e), ["Das ist ja peinlich leicht. Leg mindestens zwei Teile."])
        XCTAssertEqual(game.phase, .pattern)
        XCTAssertEqual(game.round, 0)
        e = store([P(.rot, 5, 5), P(.gelb, 9, 5), P(.blau, 6, 9)])
        XCTAssertEqual(spoken(e), ["Das ist ja peinlich leicht. Alles liegt auf einem Haufen."])
        e = store([P(.rot, 5, 5), P(.gelb, 7, 5), P(.blau, 25, 9)])
        XCTAssertEqual(spoken(e), ["Zwei Teile liegen fast aufeinander. Rück sie auseinander."])
        XCTAssertEqual(spoken(store(far)), ["Gemerkt: ein rotes, ein gelbes, ein blaues."])
        // The same pattern once more is a correction as long as the round is open
        run(0.5)
        _ = game.tap(now: now)
        XCTAssertEqual(spoken(run(1.5)), ["Gemerkt: ein rotes, ein gelbes, ein blaues."])
    }

    func testTurnsAndPoints() {
        begin(.rebuild, 3)
        _ = store(far)
        clear()
        XCTAssertTrue(game.task.hasPrefix("Spieler 2 baut."))
        change(far)
        let e = run(2.5)
        XCTAssertEqual(spoken(e), ["Alles richtig! Ein Punkt für Spieler 2."])
        XCTAssertEqual(scores(e).count, 1)
        XCTAssertEqual(game.verdict?.won, true, "the app shows and plays it")
        XCTAssertEqual(game.match.points, [0, 1, 0])
        XCTAssertEqual(game.phase, .pattern)
        XCTAssertTrue(game.task.hasPrefix("Spieler 2 legt."))
        run(4) // until the notes are over
        XCTAssertEqual(spoken(store(far)), ["Das ist ja peinlich leicht. Das Muster hatten wir gerade."])
    }

    func testWhoeverHasLaidItMustBuildIt() {
        begin(.rebuild, 2)
        XCTAssertFalse(game.canGiveUp)
        _ = store(far)
        clear()
        change(put(far, 0, 20, 15))
        run(2.5)
        XCTAssertTrue(game.canGiveUp)
        XCTAssertEqual(spoken(game.giveUp(now: now)), ["Spieler 2 gibt auf. Jetzt muss Spieler 1 das Muster selbst nachbauen."])
        XCTAssertEqual(game.phase, .clearing)
        run(2)
        XCTAssertFalse(game.canTap, "a tap would store the wrong copy as the pattern")
        XCTAssertNil(game.verdict)
        clear()
        XCTAssertEqual(game.title, "Selbst nachbauen")
        change(far)
        XCTAssertEqual(spoken(run(2.5)), ["Selbst gekonnt. Ein Punkt für Spieler 1."])
        XCTAssertEqual(game.match.points, [1, 0])
        XCTAssertFalse(game.proving)
    }

    func testFailingAtTheOwnPatternCostsDouble() {
        begin(.rebuild, 2)
        _ = store(far)
        clear()
        _ = game.giveUp(now: now)
        clear()
        // Setting the field anew meanwhile does not change whose turn it is
        _ = game.forgetSheet(now: now)
        _ = game.sheetPlaced(now: now, size: .landscape)
        run(1)
        XCTAssertEqual(game.title, "Selbst nachbauen")
        XCTAssertEqual(spoken(game.giveUp(now: now)), ["Spieler 1 kann das eigene Muster nicht. Zwei Punkte für Spieler 2."])
        XCTAssertEqual(game.match.points, [0, 2])
        XCTAssertEqual(game.phase, .pattern)
    }

    func testAloneNothingChanges() {
        begin(.rebuild, 1)
        XCTAssertEqual(spoken(store([P(.rot, 5, 5)])), ["Gemerkt: ein rotes."])
        clear()
        XCTAssertFalse(game.canGiveUp)
        XCTAssertEqual(game.giveUp(now: now), [])
    }

    // MARK: Finger weg

    @discardableResult private func steal(_ pieces: [Piece]) -> [Effect] { change(pieces); return run(2) }

    /// Between two everybody knows who is meant
    func testTwoPlayersAreToldWhoLooksAway() {
        begin(.thief, 2)
        XCTAssertEqual(spoken(store(crowd)), ["Gemerkt: zwei rote, ein gelbes, ein blaues. Spieler 2 muss jetzt wegschauen. Spieler 1 verschiebt ein Teil."])
        XCTAssertEqual(spoken(steal(put(crowd, 2, 14, 12))), ["Jetzt sind wir so weit. Du kannst wieder herschauen. Ein Teil liegt falsch."])
    }

    func testRebuildBeginsWithAQuestion() {
        begin(.rebuild, 2)
        store(far)
        XCTAssertEqual(spoken(change([]) + run(2)), ["Weißt du noch alles?"])
        XCTAssertEqual(game.phase, .rebuild)
    }

    func testThiefIsFound() {
        begin(.thief, 3)
        let e = store(crowd)
        XCTAssertEqual(spoken(e), ["Gemerkt: zwei rote, ein gelbes, ein blaues. Augen zu! Spieler 1 verschiebt ein Teil."])
        XCTAssertEqual(game.phase, .theft)
        XCTAssertEqual(run(10), [], "the thief may take their time")
        let moved = put(crowd, 2, 14, 12)
        XCTAssertEqual(spoken(steal(moved)), ["Augen auf! Ein Teil liegt falsch."])
        XCTAssertEqual(game.phase, .rebuild)
        XCTAssertFalse(game.canRepeat, "it would play the answer")
        XCTAssertEqual(run(5), [])
        for name in ["rot", "gelb", "blau"] { XCTAssertFalse(game.hint.contains(name)) }

        // Somebody pushes a piece that lay right
        change(put(moved, 3, 24, 13))
        var out = run(2.5)
        XCTAssertEqual(spoken(out), ["Das lag richtig."])
        XCTAssertEqual(game.grips, 1)
        XCTAssertFalse(game.hint.contains("Gelb") || game.hint.contains("gelb"), "the others are not judged aloud: \(game.hint)")
        XCTAssertEqual(Set(scores(out)[0].sounds.compactMap(\.piece)).count, 1)
        run(1)
        let again = game.repeatVerdict(now: now)
        XCTAssertEqual(Set(scores(again)[0].sounds.compactMap(\.piece)).count, 1)
        run(2)

        change(put(put(moved, 3, 24, 13), 2, 8, 14))
        out = run(2.5)
        XCTAssertEqual(spoken(out).count, 1)
        XCTAssertTrue(spoken(out)[0].hasPrefix("Gefunden nach "))
        XCTAssertTrue(spoken(out)[0].hasSuffix("Ein Fehlgriff. Ein Punkt für Spieler 1."), spoken(out)[0])
        XCTAssertEqual(game.match.points, [1, 0, 0])
        XCTAssertEqual(game.phase, .pattern)
        XCTAssertTrue(game.task.contains("nur Spieler 2 nicht"))
    }

    func testNothingBeforeTheFirstMoveGivesThePieceAway() {
        begin(.thief, 2)
        _ = store(crowd)
        _ = steal(put(crowd, 0, 20, 10))
        // A hand passes, nothing moves
        change(put(crowd, 0, 20, 10))
        let e = run(3)
        XCTAssertEqual(scores(e), [.tick])
        XCTAssertEqual(game.note, "Nichts hat sich bewegt.")
        XCTAssertNil(game.verdict)
    }

    func testThiefHasToKeepTheRules() {
        begin(.thief, 2)
        XCTAssertEqual(spoken(store(Array(crowd.prefix(2)))), ["Dafür brauche ich mindestens drei Teile."])
        _ = store(crowd)
        XCTAssertEqual(spoken(steal(put(crowd, 2, 12, 15))), ["Zu wenig. Mindestens 5,5 Zentimeter."])
        XCTAssertEqual(spoken(steal(put(put(crowd, 2, 14, 12), 3, 20, 5))), ["Ich sehe zwei verschobene Teile. Nur eins ist erlaubt."])
        XCTAssertEqual(steal(Array(crowd.dropLast())), [], "it may be in the hand")
        run(3)
        XCTAssertEqual(game.note, "Wegnehmen gilt nicht. Ich sehe 3 Teile statt 4.")
        change(crowd)
        XCTAssertEqual(scores(run(5)), [.unclear])
        XCTAssertEqual(game.note, "Alles liegt noch wie vorher.")
        XCTAssertEqual(game.phase, .theft)
    }

    func testJumpOverAPieceOfTheSameColourIsOneChange() {
        let row = [P(.rot, 5, 5), P(.rot, 15, 5), P(.gelb, 8, 15)]
        XCTAssertEqual(changes(from: row, to: put(row, 0, 25, 5), rest: 2)?.map(\.distance), [20])
        XCTAssertNil(changes(from: row, to: [P(.rot, 5, 5), P(.gelb, 15, 5), P(.gelb, 8, 15)], rest: 2))
        XCTAssertEqual(changes(from: row, to: row.reversed(), rest: 2)?.count, 0)
    }

    func testGivingUpTellsTheColour() {
        begin(.thief, 2)
        _ = store(crowd)
        _ = steal(put(crowd, 2, 14, 12))
        XCTAssertEqual(spoken(game.giveUp(now: now)), ["Verschoben war ein gelbes Teil. Drei Punkte für Spieler 1."])
        XCTAssertEqual(game.match.points, [3, 0])
    }

    func testFieldSetAnewKeepsTheSearch() {
        begin(.thief, 2)
        _ = store(crowd)
        _ = steal(put(crowd, 2, 14, 12))
        _ = game.forgetSheet(now: now)
        XCTAssertTrue(game.keepsPattern)
        _ = game.sheetPlaced(now: now, size: .landscape)
        XCTAssertEqual(game.phase, .rebuild)
        let e = run(3)
        XCTAssertEqual(scores(e), [.tick], "looking at it again gives nothing away")
        XCTAssertFalse(game.hint.lowercased().contains("gelb"))
    }

    func testAnotherModeBeginsAnew() {
        begin(.thief, 2)
        _ = store(crowd)
        XCTAssertFalse(game.play(.rebuild, players: 4, now: now).isEmpty)
        XCTAssertEqual(game.phase, .pattern)
        XCTAssertNil(game.pattern)
        XCTAssertEqual(game.match.points, [0, 0, 0, 0])
        XCTAssertEqual(game.play(.rebuild, players: 4, now: now), [])
    }
}
