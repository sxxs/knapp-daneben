import Foundation
import RadarTypes

/// What is played
public enum Mode: String, Codable, CaseIterable, Sendable {
    /// One lays a pattern, the next one builds it from memory
    case rebuild
    /// All shut their eyes, one moves a piece, the others find it and push it back
    case thief
}

/// Points and turns. Players are numbers only: the app never asks for names.
public struct Match: Equatable, Sendable {
    public private(set) var points: [Int]
    /// Whose turn it is to lay the pattern, or to move a piece
    public private(set) var turn = 0

    public init(players: Int) { points = Array(repeating: 0, count: max(1, players)) }

    public var players: Int { points.count }
    /// Who builds what the other one has laid
    public var next: Int { (turn + 1) % players }

    mutating func add(_ n: Int, to player: Int) { points[player] += n }
    mutating func pass() { turn = next }

    public static func name(_ player: Int) -> String { "Spieler \(player + 1)" }
}

/// Why a pattern is not worth memorising, nil if it is. `last` is the pattern of the round before.
func tooEasy(_ pieces: [Piece], last: [Piece]?, size: SheetSize?, tolerance: Double) -> String? {
    let easy = "Das ist ja peinlich leicht."
    guard pieces.count > 1 else { return "\(easy) Leg mindestens zwei Teile." }
    var nearest = Double.infinity, widest = 0.0
    for (i, a) in pieces.enumerated() {
        for b in pieces[(i + 1)...] {
            let d = hypot(a.x - b.x, a.y - b.y)
            nearest = min(nearest, d)
            widest = max(widest, d)
        }
    }
    let side = size.map { min($0.width, $0.depth) } ?? 20
    // On a small field nobody can lay pieces far apart
    if widest < min(Placement.spread, 0.4 * side) { return "\(easy) Alles liegt auf einem Haufen." }
    if nearest < min(Placement.apart, 0.15 * side) { return "Zwei Teile liegen fast aufeinander. Rück sie auseinander." }
    if let last, last.count == pieces.count, judge(pattern: last, found: pieces, tolerance: tolerance).won { return "\(easy) Das Muster hatten wir gerade." }
    return nil
}

private enum Placement {
    /// cm between two pieces, and between the two that are farthest apart
    static let apart = 3.0, spread = 8.0
}

/// The pieces that do not lie where they lay, with their distances. Unlike `judge`, which looks for the smallest sum,
/// this first takes away everything that rests: a red piece that jumps over another red one is one change, not two.
/// nil if the colours do not fit together.
func changes(from old: [Piece], to new: [Piece], rest: Double) -> [(piece: Piece, distance: Double)]? {
    var pairs: [(o: Int, n: Int, d: Double)] = []
    for (o, a) in old.enumerated() { for (n, b) in new.enumerated() where a.color == b.color {
        pairs.append((o, n, hypot(a.x - b.x, a.y - b.y)))
    } }
    pairs.sort { ($0.d, $0.o, $0.n) < ($1.d, $1.o, $1.n) }
    var left = Set(old.indices), free = Set(new.indices), moved: [(piece: Piece, distance: Double)] = []
    for p in pairs where left.contains(p.o) && free.contains(p.n) {
        left.remove(p.o)
        free.remove(p.n)
        if p.d > rest { moved.append((old[p.o], p.d)) }
    }
    return left.isEmpty && free.isEmpty ? moved : nil
}
