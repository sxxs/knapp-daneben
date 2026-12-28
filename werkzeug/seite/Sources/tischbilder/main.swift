// Draws the pictures of the table for the web page in docs/, with the ray tracer of the demo. No photograph is needed,
// so nobody's table can be seen. docs/spiel.js knows the same camera: whoever changes it here has to change it there.
//
//   swift run -c release --package-path werkzeug/seite --scratch-path $OUT/seite tischbilder docs/bilder

import CoreGraphics
import Foundation
import ImageIO
import RadarScene
import RadarTypes
import UniformTypeIdentifiers

guard CommandLine.arguments.count == 2 else { fatalError("So geht es: tischbilder <Ordner>") }
let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)

func save(_ image: PixelImage, _ name: String) {
    guard let data = CGDataProvider(data: Data(image.pixels) as CFData),
          let picture = CGImage(width: image.width, height: image.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: image.width * 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                                provider: data, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
          let file = CGImageDestinationCreateWithURL(folder.appendingPathComponent(name + ".jpg") as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
    else { fatalError("\(name) ging nicht") }
    CGImageDestinationAddImage(file, picture, [kCGImageDestinationLossyCompressionQuality: 0.72] as CFDictionary)
    guard CGImageDestinationFinalize(file) else { fatalError("\(name) ging nicht") }
}

let size = SheetSize(width: 28.5, depth: 21)
var board = Board()
board.window!.x0 = -70
board.window!.x1 = 20

let corners: [Thing] = [.pawn(.gelb, 0.4, 0.7, height: 4), .pawn(.gruen, 28.5, 0, height: 4), .pawn(.blau, 28, 21, height: 4), .pawn(.rot, 0, 20.2, height: 4)]
let red = Thing.die(.rot, 7, 9, turn: 0.5, size: 2.4), yellow = Thing.die(.gelb, 21, 6.5, turn: 0.2, size: 2.4)
let pattern = [red, yellow, .pawn(.blau, 15, 15, height: 4)]
let rebuilt: [Thing] = [.die(.rot, 7.6, 9.4, turn: 0.9, size: 2.4), .die(.gelb, 17, 11.5, turn: 0.6, size: 2.4), .pawn(.blau, 13, 5.5, height: 4)]
let others: [Thing] = [.pawn(.gruen, 8, 16.5, height: 4), .die(.weiss, 23.5, 14, turn: 1, size: 2.4)]

/// `f`: the small pictures look closer
func shoot(_ name: String, _ width: Int, f: Double = 1.15, _ things: [Thing]) {
    let camera = SceneCamera(height: 34, dist: 24, size: size, f: f, width: width, tall: width, aim: 0.44)
    save(render(camera, corners + things, noise: 0, board: board), name)
}
shoot("feld", 1500, f: 0.98, [])
shoot("ecken", 800, [])
shoot("muster", 800, pattern)
shoot("nachgebaut", 800, rebuilt)
shoot("vorher", 1000, pattern + others)
shoot("nachher", 1000, [red, yellow, .pawn(.blau, 18.5, 9.5, height: 4)] + others)
