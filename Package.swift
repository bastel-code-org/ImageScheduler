// swift-tools-version:5.9
//
//  Package.swift
//  ImageScheduler
//
//  Created by Torsten Hofmann.
//  Copyright © 2025–2026 Bastel & Code. MIT License.
//

import PackageDescription

let package = Package(
    name: "ImageScheduler",
    platforms: [
        .macOS(.v11),
        .iOS(.v14)
    ],
    products: [
        .library(name: "ImageScheduler", targets: ["ImageScheduler"])
    ],
    targets: [
        .target(
            name: "ImageScheduler",
            path: "Sources/ImageScheduler"
        ),
        .testTarget(
            name: "ImageSchedulerTests",
            dependencies: ["ImageScheduler"],
            path: "Tests/ImageSchedulerTests"
        )
    ]
)
