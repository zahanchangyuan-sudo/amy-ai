// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "JiugongCore",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [.library(name: "JiugongCore", targets: ["JiugongCore"])],
    targets: [
        .target(name: "JiugongCore"),
        .testTarget(name: "JiugongCoreTests", dependencies: ["JiugongCore"]),
    ]
)
