import Foundation
import RadarGame

// Every sentence the app says and the name of its recording, for sprechen.py
let list = Phrases.all.map { ["name": Phrases.clip($0), "text": $0] }
FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: list, options: [.prettyPrinted, .sortedKeys]))
