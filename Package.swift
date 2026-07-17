// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "Soundscape",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Soundscape", targets: ["Soundscape"])
    ],
    targets: [
        .executableTarget(name: "Soundscape")
    ],
    swiftLanguageModes: [.v5]
)
