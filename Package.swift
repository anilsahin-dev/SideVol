// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SideVol",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "SideVol", targets: ["SideVol"])
    ],
    targets: [
        .executableTarget(
            name: "SideVol",
            path: "Sources/SideVol",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("AudioToolbox"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("ServiceManagement")
            ]
        )
    ]
)
