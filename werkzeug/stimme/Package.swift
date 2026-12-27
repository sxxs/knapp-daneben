// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "stimme",
    platforms: [.macOS(.v14)],
    dependencies: [.package(path: "../../RadarKit")],
    targets: [.executableTarget(name: "saetze", dependencies: ["RadarKit"])]
)
