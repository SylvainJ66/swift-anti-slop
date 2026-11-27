import Foundation
import Testing

struct Finding: Equatable, CustomStringConvertible {
  let rule: String
  let line: Int

  var description: String { "\(rule)@\(line)" }
}

private struct Violation: Decodable {
  let ruleId: String
  let line: Int

  enum CodingKeys: String, CodingKey {
    case ruleId = "rule_id"
    case line
  }
}

enum SwiftLintRunner {
  private static let presetPath = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appendingPathComponent("Presets/SwiftLint/anti-slop.yml")
    .path

  static func lint(_ source: String) throws -> [Finding] {
    let directory = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appendingPathComponent("Snippet.swift")
    try source.write(to: file, atomically: true, encoding: .utf8)

    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = [
      "swiftlint", "lint", "--config", presetPath, "--reporter", "json", "--quiet", file.path,
    ]
    let output = Pipe()
    process.standardOutput = output
    process.standardError = Pipe()
    try process.run()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()

    guard process.terminationStatus == 0 || process.terminationStatus == 2 else {
      Issue.record("swiftlint is not installed or failed (exit \(process.terminationStatus)); install it with `brew install swiftlint`")
      return []
    }
    return try JSONDecoder().decode([Violation].self, from: data)
      .map { Finding(rule: $0.ruleId, line: $0.line) }
  }
}
