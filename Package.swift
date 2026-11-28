// swift-tools-version: 5.7
import PackageDescription

let package = Package(
    name: "SCRATCHLIVE",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "scratchlive", targets: ["SCRATCHLIVE"])
    ],
    targets: [
        .executableTarget(
            name: "SCRATCHLIVE",
            path: "Sources/SCRATCHLIVE"
        ),
        .testTarget(
            name: "SCRATCHLIVETests",
            dependencies: ["SCRATCHLIVE"],
            path: "Tests/SCRATCHLIVETests"
        )
    ]
)
