// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "swift-anti-slop",
  products: [
    .library(name: "AntiSlopCore", targets: ["AntiSlopCore"])
  ],
  targets: [
    .target(name: "AntiSlopCore"),
    .testTarget(name: "AntiSlopCoreTests", dependencies: ["AntiSlopCore"]),
    .testTarget(name: "PresetTests"),
  ]
)
