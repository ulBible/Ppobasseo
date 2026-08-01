// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Ppobasseo",
    defaultLocalization: "ko",
    platforms: [.macOS("26.0")],
    products: [
        // GitHub-release variant (Sparkle 자동 업데이트).
        .executable(name: "Ppobasseo", targets: ["Ppobasseo"]),
        // Mac App Store (sandboxed) variant — Resources/Ppobasseo-AppStore.entitlements.
        .executable(name: "PpobasseoAppStore", targets: ["PpobasseoAppStore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "2.0.0"),
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.9.0"),
    ],
    targets: [
        .target(name: "PpobasseoCore", path: "Sources/PpobasseoCore"),
        .target(
            name: "PpobasseoEngine",
            dependencies: ["PpobasseoCore"],
            path: "Sources/PpobasseoEngine",
            resources: [.process("Resources")]
        ),
        .target(
            name: "PpobasseoAppKit",
            dependencies: [
                "PpobasseoCore", "PpobasseoEngine",
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts"),
            ],
            path: "Sources/PpobasseoAppKit",
            resources: [.process("Resources")]
        ),
        // GitHub 변형만 Sparkle 링크. MAS 변형은 링크 자체를 안 함(심사 리스크 0).
        .executableTarget(
            name: "Ppobasseo",
            dependencies: [
                "PpobasseoAppKit",
                .product(name: "Sparkle", package: "Sparkle"),
            ],
            path: "Sources/Ppobasseo"
        ),
        .executableTarget(
            name: "PpobasseoAppStore",
            dependencies: ["PpobasseoAppKit"],
            path: "Sources/PpobasseoAppStore"
        ),
        // 진단용 헤드리스 렌더러 (임시 — 배포 제품 아님)
        .executableTarget(
            name: "settings-preview",
            dependencies: ["PpobasseoAppKit"],
            path: "Sources/settings-preview"
        ),
        .testTarget(
            name: "PpobasseoCoreTests",
            dependencies: ["PpobasseoCore"],
            path: "Tests/PpobasseoCoreTests"
        ),
        .testTarget(
            name: "PpobasseoEngineTests",
            dependencies: ["PpobasseoEngine"],
            path: "Tests/PpobasseoEngineTests"
        ),
    ]
)
