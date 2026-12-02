// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "TestDrivePackage",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "ContactRankingKit", targets: ["ContactRankingKit"]),
        .executable(name: "contact-rank", targets: ["ContactRankCLI"]),
    ],
    targets: [
        .target(
            name: "ContactRankingKit",
            resources: [.process("Resources")]
        ),
        .executableTarget(
            name: "ContactRankCLI",
            dependencies: ["ContactRankingKit"],
            exclude: ["Info.plist"],
            linkerSettings: [
                // Embeds the Contacts usage description, which macOS requires to read the address book.
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", "Sources/ContactRankCLI/Info.plist",
                ]),
            ]
        ),
        .testTarget(
            name: "ContactRankingKitTests",
            dependencies: ["ContactRankingKit"]
        ),
    ],
    swiftLanguageModes: [.v5]
)
