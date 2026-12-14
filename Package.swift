// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Go60Overlay",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Go60Overlay", targets: ["Go60Overlay"]),
        .library(name: "Go60OverlayCore", targets: ["Go60OverlayCore"]),
    ],
    targets: [
        // Platform-independent logic: keymap parsing, physical layouts, input state machines.
        .target(name: "Go60OverlayCore"),
        // The macOS menu-bar app (AppKit + SwiftUI).
        .executableTarget(
            name: "Go60Overlay",
            dependencies: ["Go60OverlayCore"],
            linkerSettings: [.linkedFramework("Carbon")]
        ),
        .testTarget(name: "Go60OverlayCoreTests", dependencies: ["Go60OverlayCore"]),
    ],
    swiftLanguageModes: [.v6]
)
