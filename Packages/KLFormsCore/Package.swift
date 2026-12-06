// swift-tools-version:5.9
import PackageDescription

// KL Forms core logic, shared by the iPhone app. No UIKit/SwiftUI here, so it builds and tests on Linux too
// (the Android app's pure logic, ported function for function).
let package = Package(
    name: "KLFormsCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "KLFormsCore", targets: ["KLFormsCore"])],
    targets: [
        .target(name: "KLFormsCore"),
        .testTarget(name: "KLFormsCoreTests", dependencies: ["KLFormsCore"]),
    ]
)
