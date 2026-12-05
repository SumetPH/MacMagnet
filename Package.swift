// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MacMagnet",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "MacMagnetCore",
            targets: ["MacMagnetCore"]
        ),
        .executable(
            name: "MacMagnetApp",
            targets: ["MacMagnetApp"]
        )
    ],
    targets: [
        .target(
            name: "MacMagnetCore",
            dependencies: []
        ),
        .executableTarget(
            name: "MacMagnetApp",
            dependencies: ["MacMagnetCore"]
        ),
        .testTarget(
            name: "MacMagnetCoreTests",
            dependencies: ["MacMagnetCore"]
        )
    ]
)
