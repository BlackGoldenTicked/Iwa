// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "AllList",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "AllList", targets: ["AllList"])
    ],
    targets: [
        .executableTarget(
            name: "AllList"
        )
    ]
)
