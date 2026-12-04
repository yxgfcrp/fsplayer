// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "fsplayer_ios",
    platforms: [
        .iOS("13.0")
    ],
    products: [
        .library(name: "fsplayer-ios", targets: ["fsplayer_ios"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        .package(
            url: "https://github.com/debugly/fsplayer-spm.git",
            exact: "1.1.4-beta-8"
        )
    ],
    targets: [
        .target(
            name: "fsplayer_ios",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "FSPlayer", package: "fsplayer-spm")
            ],
            resources: [

            ]
        )
    ]
)
