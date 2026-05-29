// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Iwa",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Iwa", targets: ["Iwa"])
    ],
    targets: [
        .executableTarget(
            name: "Iwa",
            path: "Sources/AllList"
        )
    ]
)
