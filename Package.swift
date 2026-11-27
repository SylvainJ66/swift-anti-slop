// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "AntiSlop",
  products: [
    .library(name: "AntiSlop", targets: ["AntiSlop"])
  ],
  targets: [
    .target(name: "AntiSlop"),
    .testTarget(name: "AntiSlopTests", dependencies: ["AntiSlop"]),
  ]
)
