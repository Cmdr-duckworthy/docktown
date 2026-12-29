// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Docktown",
    platforms: [.macOS(.v13)],
    targets: [
        // Everything drawn and everyone walking. No Apple frameworks, so it also builds and previews on Linux.
        .target(name: "Town"),
        .executableTarget(name: "preview", dependencies: ["Town"]),
        .executableTarget(name: "Docktown", dependencies: ["Town"]),
    ]
)
