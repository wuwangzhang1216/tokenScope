// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "TokenScope",
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "TokenScope",
            path: "Sources/TokenScope",
            // Inter is the brand typeface. Shipped as the variable TTF converted
            // from the brand kit's woff2 (macOS cannot load woff2), with its
            // licence alongside as that licence requires.
            resources: [.process("Resources")],
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
