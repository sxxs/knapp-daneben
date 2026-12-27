import RadarTypes

/// What the game says and plays for a colour
public struct ColorInfo: Equatable, Sendable {
    public let name: String
    /// degrees, only a starting point for learning; without a meaning for white and black
    public let hue: Double
    /// Hz
    public let frequency: Double
    let one, many: String

    public static func of(_ color: PieceColor) -> ColorInfo {
        switch color {
        case .rot: ColorInfo(name: "rot", hue: 0, frequency: 523.25, one: "ein rotes", many: "rote")
        case .gelb: ColorInfo(name: "gelb", hue: 50, frequency: 392.0, one: "ein gelbes", many: "gelbe")
        case .gruen: ColorInfo(name: "grün", hue: 135, frequency: 329.63, one: "ein grünes", many: "grüne")
        case .blau: ColorInfo(name: "blau", hue: 218, frequency: 261.63, one: "ein blaues", many: "blaue")
        case .weiss: ColorInfo(name: "weiß", hue: 0, frequency: 783.99, one: "ein weißes", many: "weiße")
        case .schwarz: ColorInfo(name: "schwarz", hue: 0, frequency: 196.0, one: "ein schwarzes", many: "schwarze")
        }
    }

    /// "ein rotes", "zwei rote"
    public func wording(_ count: Int) -> String { count == 1 ? one : "\(numberWord(count)) \(many)" }
}

private let words = ["null", "ein", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun"]
func numberWord(_ n: Int) -> String { words.indices.contains(n) ? words[n] : String(n) }

func hueDifference(_ a: Double, _ b: Double) -> Double {
    let d = abs(a - b).truncatingRemainder(dividingBy: 360)
    return d > 180 ? 360 - d : d
}

public enum LearnProblem: Error, Equatable, Sendable {
    case nothing, tooMany(Int), unknown, tooSimilar

    public var text: String {
        switch self {
        case .nothing: "Ich sehe kein Teil."
        case .tooMany(let n): "Ich sehe \(numberWord(n)) bunte Farben. Mehr als vier kann ich nicht auseinanderhalten."
        case .unknown: "Eine Farbe kenne ich nicht. Rot, gelb, grün, blau, weiß und schwarz gehen."
        case .tooSimilar: "Zwei Farben sind sich zu ähnlich."
        }
    }
}

/// Degrees: pieces nearer than this have the same colour, and different colours have to be farther apart
private let sameHue = 20.0
/// Degrees: and all pieces of one colour lie within this, or the recognition would lose some of them
private let widest = 30.0

/// Any number of pieces in one to four paints, whatever the players have at hand, and white and black ones, which bring
/// their colour along. Returns one entry per colour: the paints in the order in which they first appear, then white and black.
public func learnColors(_ all: [Piece]) -> Result<[LearnedColor], LearnProblem> {
    let plain = [PieceColor.weiss, .schwarz].filter { c in all.contains { $0.color == c } }.map { LearnedColor(color: $0, hue: 0, saturation: 0) }
    let paints = all.filter { $0.color?.isPlain != true }
    if paints.isEmpty, !plain.isEmpty { return .success(plain) }
    return learnPaints(paints).map { $0 + plain }
}

private func learnPaints(_ pieces: [Piece]) -> Result<[LearnedColor], LearnProblem> {
    guard !pieces.isEmpty else { return .failure(.nothing) }
    guard pieces.allSatisfy({ $0.hue.isFinite }) else { return .failure(.unknown) }
    // Hues form a circle, so the groups begin behind the widest gap
    let sorted = pieces.indices.sorted { (pieces[$0].hue, $0) < (pieces[$1].hue, $1) }
    var gap = 360.0 - (pieces[sorted.last!].hue - pieces[sorted[0]].hue), first = 0
    for i in 1..<max(1, sorted.count) {
        let wide = pieces[sorted[i]].hue - pieces[sorted[i - 1]].hue
        if wide > gap { (gap, first) = (wide, i) }
    }
    var groups: [[Int]] = []
    for i in sorted[first...] + sorted[..<first] {
        if let last = groups.last?.last, hueDifference(pieces[last].hue, pieces[i].hue) < sameHue { groups[groups.count - 1].append(i) } else { groups.append([i]) }
    }
    // A chain from orange over amber to yellow is no colour
    for g in groups where hueDifference(pieces[g[0]].hue, pieces[g[g.count - 1]].hue) >= widest { return .failure(.tooSimilar) }
    let all = PieceColor.paints
    guard groups.count <= all.count else { return .failure(.tooMany(groups.count)) }
    groups.sort { $0.min()! < $1.min()! }

    let shades = groups.map { g -> (hue: Double, saturation: Double) in
        let start = pieces[g[0]].hue, n = Double(g.count)
        var turn = 0.0, saturation = 0.0
        for i in g {
            var d = (pieces[i].hue - start).truncatingRemainder(dividingBy: 360)
            if d > 180 { d -= 360 } else if d < -180 { d += 360 }
            turn += d / n
            saturation += pieces[i].saturation / n
        }
        let hue = (start + turn).truncatingRemainder(dividingBy: 360)
        return (hue < 0 ? hue + 360 : hue, saturation)
    }
    var best: (sum: Double, pick: [PieceColor]) = (.infinity, [])
    func walk(_ sum: Double, _ pick: [PieceColor]) {
        if pick.count == shades.count {
            if sum < best.sum { best = (sum, pick) }
            return
        }
        for c in all where !pick.contains(c) {
            walk(sum + hueDifference(shades[pick.count].hue, ColorInfo.of(c).hue), pick + [c])
        }
    }
    walk(0, [])
    let learned = zip(shades, best.pick).map { LearnedColor(color: $1, hue: $0.hue, saturation: $0.saturation) }
    if learned.contains(where: { hueDifference($0.hue, ColorInfo.of($0.color).hue) > 50 }) { return .failure(.unknown) }
    return .success(learned)
}
