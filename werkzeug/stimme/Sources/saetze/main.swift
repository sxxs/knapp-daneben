import Foundation
import RadarGame

// Every recording the app needs, its name and what the voice says in it, for sprechen.py
let list = Bavarian.recordings.map { ["name": $0.name, "text": $0.text] }
FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: list, options: [.prettyPrinted, .sortedKeys]))
