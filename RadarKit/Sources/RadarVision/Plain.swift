// White and black pieces on the bare table. They have no hue, so they are told by what wood never is: nearly without colour
// and as bright as the wood or brighter, or nearly without colour and very dark. A shadow is dark too, but keeps the colour
// of the wood.

import Foundation
import RadarTypes

private enum Plain {
    static let white: UInt8 = 210, black: UInt8 = 211
    /// Saturation as a share of the wood's at the same spot. Lacquer mirrors a white piece below its foot, much paler.
    static let whiter = 0.68, blacker = 0.7
    /// Difference between the channels that the noise of the camera makes in dark pixels
    static let noise = 5.0
    /// Less colour than the wood by at least this much, and wood in which a black thing can be told from a shadow
    static let apart = 0.14, least = 0.2
    /// White that is paler than this share of the wood and brighter than the wood is paint: 45 dice on a real table had 0.08 to
    /// 0.29 and were at least twice as bright, and no light on the lacquer was both. Whatever is less clear has to stand out
    /// from the table around it according to the depth, cm. A real die often does not: by 0.00 to 0.05 cm only.
    static let clean = 0.4, bright: Float = 1, rise = 0.05
    /// Paler than this is the die, and less pale the grain beside it or its mirror image. From 0.6 on two dice became one.
    static let own: Float = 0.45
    /// Light as a share of the wood's: the side of a white die that lies in the shade, and the shine on a black one
    static let dim: Float = 0.25, dark: Float = 0.2
    /// Where the lacquer mirrors a window the wood is paler than this, and a shadow is greyish. White that is no brighter than
    /// `lit` has to be without any colour there.
    static let shining = 0.38, lit: Float = 0.6, pure = 0.15
    /// So dark is no shadow, whatever its colour: in nearly black pixels the camera makes it up
    static let night: Float = 0.035
    /// Paint fills its outline. Grain, reflections and shadows do not.
    static let full = 0.45
    /// Narrower or lower things are pips, the gap below a die or a streak of light, cm
    static let width = 0.7, height = 0.5
    static let core = 0.3
    /// Colour as pale as this beside a larger black thing is the sky in its shine
    static let sheen = 0.45
    /// ... and as dark, as a share of the wood's light. Blue paint has at least 0.4.
    static let gloom: Float = 0.3
}

/// Adds the white and black pieces to those that were found by their colour. `owner` says which of them a pixel belongs to.
func addPlain(_ sight: inout TableSight, _ canvas: inout Canvas, _ owner: inout [UInt8], _ image: PixelImage, cells: Cells, gain: Float, settings: Settings) {
    let box = canvas.box, bw = box.width, bh = box.height, stride = image.width
    var label = [UInt8](repeating: 0, count: bw * bh), pale = [Float](repeating: 0, count: bw * bh), lights = pale
    /// Saturation of the wood as the picture has it, that is with gamma
    let wood = cells.light.map { c -> Double in c.max() > 0 ? 1 - pow(Double(max(0, c.min()) / c.max()), 1 / 2.2) : 0 }
    let light = cells.light.map { max(1e-4, $0.sum() / 3 * gain) }
    // With depth the grey shadows are told by lying flat
    let pure = canvas.relief == nil ? Plain.pure : Plain.whiter
    image.pixels.withUnsafeBufferPointer { px in
        for y in 0..<bh { for x in 0..<bw {
            let k = y * bw + x
            guard canvas.inside[k] else { continue }
            let X = x + box.x0, Y = y + box.y0, i = (Y * stride + X) * 4
            // The mean of five pixels: there is no colour to go by, so noise must not look like one
            var sum = SIMD3<Int32>(Int32(px[i]), Int32(px[i + 1]), Int32(px[i + 2]))
            if X > 0, Y > 0, X < image.width - 1, Y < image.height - 1 {
                for j in [i - 4, i + 4, i - 4 * stride, i + 4 * stride] { sum = sum &+ SIMD3<Int32>(Int32(px[j]), Int32(px[j + 1]), Int32(px[j + 2])) }
            } else { sum = sum &* 5 }
            let cell = cells.nearest(Double(canvas.gu[k]), Double(canvas.gv[k]))
            let bright = linearLight[Int(sum.x / 5)] + linearLight[Int(sum.y / 5)] + linearLight[Int(sum.z / 5)]
            let share = bright / 3 / light[cell], top = Double(sum.max()) / 5
            let s = top > 0 ? max(0, top - Double(sum.min()) / 5 - Plain.noise) / top : 0
            pale[k] = Float(s / max(0.01, wood[cell])); lights[k] = share
            if share < Plain.dark {
                if share < Plain.night || (wood[cell] >= Plain.least && s < Plain.blacker * wood[cell]) { label[k] = Plain.black }
            } else if share > Plain.dim, s < wood[cell] - Plain.apart,
                      s < (wood[cell] < Plain.shining && share < Plain.lit ? pure : Plain.whiter) * wood[cell] { label[k] = Plain.white }
        } }
    }

    struct Found { var px: [Int], piece: Piece, area: Double, mark: UInt8 }
    func one(_ a: Piece, _ b: Piece) -> Bool { oneThing(a.box, b.box) }

    /// From so far above no height is seen, as in Canvas.measure
    func steep(_ p: Piece) -> Bool {
        let cam = canvas.view.cameraOnSheet
        return atan2(cam.z, ((p.x - cam.x) * (p.x - cam.x) + (p.y - cam.y) * (p.y - cam.y)).squareRoot()) > 1.2
    }

    // The sky in a black die is bluish and cuts it into pieces. It belongs to the black that it lies in.
    let shine = sight.blobs.filter { b in
        guard b.piece.saturation < Plain.sheen else { return false }
        let l = owner.indices.filter { owner[$0] == b.id }.map { lights[$0] }.sorted()
        return !l.isEmpty && l[l.count / 2] < Plain.gloom
    }
    if !shine.isEmpty {
        for px in components(label, bw, bh) where label[px[0]] == Plain.black {
            let (piece, area) = canvas.measure(px)
            guard area >= settings.minArea else { continue }
            let ids = Set(shine.filter { one($0.piece, piece) }.map(\.id))
            if ids.isEmpty { continue }
            for k in label.indices where ids.contains(owner[k]) { label[k] = Plain.black }
        }
    }

    // Pale grain and the mirror image below the foot join a white die to the next one. Where most of a thing is clean white,
    // only that counts.
    let parts = components(label, bw, bh).flatMap { px -> [[Int]] in
        guard label[px[0]] == Plain.white else { return [px] }
        let clean = px.filter { pale[$0] < Plain.own }
        guard clean.count * 2 > px.count, clean.count < px.count else { return [px] }
        for k in px where pale[k] >= Plain.own { label[k] = 0 }
        var some = [UInt8](repeating: 0, count: label.count)
        for k in clean { some[k] = 1 }
        return components(some, bw, bh)
    }

    var found: [Found] = []
    for px in parts {
        var (piece, area) = canvas.measure(px)
        guard area >= settings.minArea, piece.width >= Plain.width, piece.width <= settings.maxWidth, piece.height <= settings.maxHeight,
              piece.height >= Plain.height || piece.height == 0 && steep(piece) else { continue }
        let mark = label[px[0]], o = px.count < 500 ? 1 : 2
        let inner = px.reduce(0) { n, k in
            let x = k % bw, y = k / bw
            return n + (x >= o && y >= o && x < bw - o && y < bh - o && label[k - o] == mark && label[k + o] == mark && label[k - o * bw] == mark && label[k + o * bw] == mark ? 1 : 0)
        }
        let size = (piece.box[2] - piece.box[0] + 1) * (piece.box[3] - piece.box[1] + 1)
        guard Double(inner) >= Plain.core * Double(px.count), Double(px.count) >= Plain.full * size else { continue }
        if mark == Plain.white, let rise = canvas.relief?.rise(piece.box), rise < Plain.rise {
            let l = px.map { lights[$0] }.sorted(), mean = px.reduce(0) { $0 + Double(pale[$1]) } / Double(px.count)
            guard mean < Plain.clean, l[l.count / 2] > Plain.bright else { continue }
        }
        piece.color = mark == Plain.white ? .weiss : .schwarz
        piece.hue = 0; piece.saturation = 0
        found.append(Found(px: px, piece: piece, area: area, mark: mark))
    }
    // The larger one of two that are one thing: a white die has black pips
    found.sort { ($0.area, $0.px[0]) > ($1.area, $1.px[0]) }
    var kept: [Found] = []
    for f in found where !kept.contains(where: { one($0.piece, f.piece) }) { kept.append(f) }
    // Paint wins against its own shine and shade. Only the sky in black lacquer is no paint.
    kept.removeAll { f in
        sight.blobs.contains { b in one(b.piece, f.piece) && !(f.mark == Plain.black && b.piece.saturation < Plain.sheen && b.area < f.area) }
    }
    sight.blobs.removeAll { b in kept.contains { one(b.piece, $0.piece) } }
    for var f in kept {
        for k in f.px where canvas.label[k] == 0 { canvas.label[k] = f.mark }
        f.piece.covered = canvas.covered(f.px)
        f.piece.measuredHeight = canvas.height(0.9, f.px)
        let id = UInt8(min(255, (sight.blobs.map { Int($0.id) }.max() ?? 0) + 1))
        for k in f.px { owner[k] = id }
        sight.blobs.append(Blob(piece: f.piece, area: f.area, strength: 0, id: id))
    }
}
