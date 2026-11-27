// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "swift-anti-slop",
  platforms: [.macOS(.v13)],
  products: [
    .library(name: "AntiSlopCore", targets: ["AntiSlopCore"]),
    .executable(name: "anti-slop", targets: ["anti-slop"]),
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
    .executableTarget(name: "anti-slop", dependencies: ["AntiSlopCore"]),
    .testTarget(name: "AntiSlopCLITests", dependencies: ["anti-slop"]),
    .testTarget(name: "AntiSlopCoreTests", dependencies: ["AntiSlopCore"]),
    .testTarget(name: "PresetTests"),
  ]
)
