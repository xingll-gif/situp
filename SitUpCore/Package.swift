// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SitUpCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v13)
    ],
    products: [
        .library(name: "SitUpCore", targets: ["SitUpCore"])
    ],
    targets: [
        .target(name: "SitUpCore"),
        .testTarget(name: "SitUpCoreTests", dependencies: ["SitUpCore"])
    ]
)
