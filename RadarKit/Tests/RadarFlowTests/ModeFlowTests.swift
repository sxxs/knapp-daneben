import XCTest
import RadarGame
import RadarScene
import RadarTypes

/// The new rules with rendered pictures: what the recognition finds has to be steady enough for them
final class ModeFlowTests: XCTestCase {
    func testThiefWithTwoRedPieces() {
        let table = Table { _ in FlowTests.leaning }
        _ = table.game.play(.thief, players: 3, now: table.now)
        table.reachPattern()
        let laid: [Thing] = [.die(.rot, 6, 6, turn: 0.4), .die(.rot, 15, 14), .pawn(.blau, 24, 12), .die(.gelb, 19, 5, turn: 0.2)]
        table.change(laid)
        table.run(0.4)
        _ = table.game.tap(now: table.now)
        table.wait(.pattern)
        XCTAssertEqual(table.game.phase, .theft)

        var now = laid
        now[0] = .die(.rot, 8, 14, turn: 1)
        table.change(now)
        table.wait(.theft, 5)
        XCTAssertEqual(table.words.last, "Augen auf! Ein Teil liegt falsch.")
        XCTAssertEqual(scores(table.run(2)), [], "nothing more before somebody touches a piece")

        // The wrong one first
        now[3] = .die(.gelb, 17, 6)
        table.change(now)
        _ = table.check()
        XCTAssertEqual(table.game.grips, 1)
        XCTAssertEqual(table.words.last, "Das lag richtig.")
        now[0] = .die(.rot, 6.5, 6.8)
        table.change(now)
        _ = table.check()
        XCTAssertEqual(table.game.verdict?.won, true, table.game.hint)
        XCTAssertEqual(table.game.match.points, [1, 0, 0])
    }

    func testRoundWithGreenPiecesOnly() {
        let table = Table { _ in FlowTests.leaning }
        table.placeSheet()
        table.wait(.empty)
        table.change([.die(.gruen, 9, 8), .pawn(.gruen, 20, 9)])
        table.run(1.5)
        XCTAssertEqual(table.game.phase, .colors)
        XCTAssertTrue(table.game.canTap, table.game.hint)
        _ = table.game.tap(now: table.now)
        table.wait(.colors)
        XCTAssertEqual(table.game.learned?.map(\.color), [.gruen])
        let laid: [Thing] = [.die(.gruen, 6, 6), .die(.gruen, 15, 14), .pawn(.gruen, 24, 7)]
        table.change(laid)
        table.run(0.4)
        _ = table.game.tap(now: table.now)
        table.wait(.pattern)
        XCTAssertEqual(table.words.last, "Gemerkt: drei grüne.")
        table.change([])
        table.wait(.clearing)
        table.change([.pawn(.gruen, 23.5, 8), .die(.gruen, 6.6, 6.5), .die(.gruen, 14.5, 13.3)])
        _ = table.check()
        XCTAssertEqual(table.game.verdict?.won, true, table.game.hint)
    }
}
