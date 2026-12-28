// swift-tools-version: 5.9
import PackageDescription

let package = Package(name: "seite", platforms: [.macOS(.v14)], dependencies: [.package(path: "../../RadarKit")],
                      targets: [.executableTarget(name: "tischbilder", dependencies: [.product(name: "RadarKit", package: "RadarKit")])])
