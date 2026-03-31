// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "GPGExpiryIOSProbe",
    platforms: [
        .iOS(.v16),
    ],
    products: [
        .library(name: "Harness", targets: ["Harness"]),
    ],
    targets: [
        .binaryTarget(
            name: "Gopenpgp",
            path: "Vendor/Gopenpgp.xcframework"
        ),
        .target(
            name: "Harness",
            dependencies: ["Gopenpgp"],
            path: "Sources/Harness"
        ),
        .testTarget(
            name: "HarnessTests",
            dependencies: ["Harness"],
            path: "Tests/HarnessTests"
        ),
    ]
)
