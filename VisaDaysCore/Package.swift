// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VisaDaysCore",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [
        .library(name: "VisaDaysCore", targets: ["VisaDaysCore"])
    ],
    targets: [
        .target(name: "VisaDaysCore"),
        .testTarget(name: "VisaDaysCoreTests", dependencies: ["VisaDaysCore"])
    ]
)
