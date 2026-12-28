// Writes the app icon for Icon Composer, a die that just misses the target: swift werkzeug/icon.swift App/AppIcon.icon
// The layers are flat and opaque on purpose. Shadow, highlight and translucency belong to the system (Liquid Glass),
// so they are set in icon.json and never drawn.
import Foundation

guard CommandLine.arguments.count == 2 else { print("swift icon.swift <AppIcon.icon>"); exit(2) }
let bundle = URL(fileURLWithPath: CommandLine.arguments[1]), assets = bundle.appendingPathComponent("Assets")
typealias Point = (x: Double, y: Double)

let target: Point = (430, 430)
let die: Point = (656, 656), side = 420.0, tilt = 14.0, pip = 43.0, gap = 118.0

func svg(_ shapes: String) -> String {
    "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"1024\" height=\"1024\" viewBox=\"0 0 1024 1024\">\n\(shapes)\n</svg>\n"
}
/// A filled ring: two circles in one path, so that nothing depends on strokes
func ring(_ outer: Double, _ inner: Double) -> String {
    func circle(_ r: Double) -> String {
        "M\(target.x - r) \(target.y)a\(r) \(r) 0 1 0 \(2 * r) 0a\(r) \(r) 0 1 0 \(-2 * r) 0z"
    }
    return "<path fill=\"#8fe3d0\" fill-rule=\"evenodd\" d=\"\(circle(outer))\(circle(inner))\"/>"
}
let turn = "transform=\"rotate(\(tilt) \(die.x) \(die.y))\""
let body = "<rect \(turn) x=\"\(die.x - side / 2)\" y=\"\(die.y - side / 2)\" width=\"\(side)\" height=\"\(side)\" rx=\"104\" fill=\"#f4553f\"/>"
let spots: [Point] = [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)]
let pips = spots.map { "<circle cx=\"\(die.x + $0.x * gap)\" cy=\"\(die.y + $0.y * gap)\" r=\"\(pip)\"/>" }.joined()

let layers: [(name: String, shapes: String)] = [
    ("1-ring", ring(330, 256)),
    ("2-mitte", "<circle cx=\"\(target.x)\" cy=\"\(target.y)\" r=\"144\" fill=\"#8fe3d0\"/>"),
    ("3-wuerfel", body),
    ("4-augen", "<g \(turn) fill=\"#fffaf0\">\(pips)</g>"),
]

func color(_ hex: Int, _ alpha: Double = 1) -> String {
    let parts = [16, 8, 0].map { Double((hex >> $0) & 255) / 255 } + [alpha]
    return "srgb:" + parts.map { String(format: "%.5f", $0) }.joined(separator: ",")
}
func gradient(_ top: Int, _ bottom: Int) -> [String: Any] {
    ["linear-gradient": [color(top), color(bottom)],
     "orientation": ["start": ["x": 0.5, "y": 0], "stop": ["x": 0.5, "y": 1]]]
}
/// "tinted" is what Icon Composer calls Mono. It also covers the clear icons
func fills(_ normal: [String: Any], dark: [String: Any], mono: [String: Any]) -> [[String: Any]] {
    [["value": normal], ["appearance": "dark", "value": dark], ["appearance": "tinted", "value": mono]]
}
func solid(_ hex: Int) -> [String: Any] { ["solid": color(hex)] }
func layer(_ name: String, glass: Bool, _ fill: [[String: Any]]) -> [String: Any] {
    ["name": name, "image-name": name + ".svg", "glass": glass, "fill-specializations": fill]
}

// Groups and layers are listed from front to back
let icon: [String: Any] = [
    "fill-specializations": fills(gradient(0x1f6a6c, 0x0d3338), dark: gradient(0x14363b, 0x081518), mono: solid(0x121212)),
    "groups": [
        ["name": "wuerfel",
         "layers": [
            layer("4-augen", glass: false, fills(solid(0xfffaf0), dark: solid(0xfff3e0), mono: solid(0x1c1c1c))),
            layer("3-wuerfel", glass: true, fills(gradient(0xff6a50, 0xe03a2a), dark: gradient(0xf0553f, 0xbf2a1d), mono: solid(0xffffff))),
         ],
         "shadow": ["kind": "neutral", "opacity": 0.5],
         "translucency": ["enabled": false, "value": 0.5]],
        ["name": "ziel",
         "layers": [
            layer("2-mitte", glass: true, fills(solid(0x8fe3d0), dark: solid(0x5fb8a6), mono: solid(0x8c8c8c))),
            layer("1-ring", glass: true, fills(solid(0x8fe3d0), dark: solid(0x5fb8a6), mono: solid(0x8c8c8c))),
         ],
         "shadow": ["kind": "neutral", "opacity": 0.3],
         "translucency": ["enabled": true, "value": 0.3]],
    ],
    "supported-platforms": ["squares": "shared"],
]

try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
for (name, shapes) in layers {
    try svg(shapes).write(to: assets.appendingPathComponent(name + ".svg"), atomically: true, encoding: .utf8)
}
try JSONSerialization.data(withJSONObject: icon, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
    .write(to: bundle.appendingPathComponent("icon.json"))
