// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "swift-anti-slop",
  platforms: [.macOS(.v13)],
  products: [
    .library(name: "AntiSlopCore", targets: ["AntiSlopCore"])
  ],
  dependencies: [
    .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "604.0.0")
  ],
  targets: [
    .target(
      name: "AntiSlopCore",
      dependencies: [
        .product(name: "SwiftSyntax", package: "swift-syntax"),
        .product(name: "SwiftParser", package: "swift-syntax"),
      ]
    ),
    .testTarget(name: "AntiSlopCoreTests", dependencies: ["AntiSlopCore"]),
    .testTarget(name: "PresetTests"),
  ]
)
