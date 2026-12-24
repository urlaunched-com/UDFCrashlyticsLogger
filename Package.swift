// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "UDFCrashlyticsLogger",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "UDFCrashlyticsLogger",
            targets: ["UDFCrashlyticsLogger"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/Maks-Jago/SwiftUI-UDF", from: "2.0.0-alpha.5"),
        .package(url: "https://github.com/firebase/firebase-ios-sdk", from: "12.0.0")
    ],
    targets: [
        .target(
            name: "UDFCrashlyticsLogger",
            dependencies: [
                .product(name: "UDF", package: "SwiftUI-UDF"),
                .product(name: "FirebaseCrashlytics", package: "firebase-ios-sdk")
            ]
        ),
        .testTarget(
            name: "UDFCrashlyticsLoggerTests",
            dependencies: [
                "UDFCrashlyticsLogger",
                .product(name: "UDFSwiftTesting", package: "SwiftUI-UDF")
            ]
        )
    ]
)
