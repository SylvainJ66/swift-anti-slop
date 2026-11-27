import Foundation

struct CLIResult: Equatable {
  let output: String
  let status: Int32
  var errors = ""
}

enum CLIRunner {
  private static let executable: URL = {
    var info = Dl_info()
    dladdr(#dsohandle, &info)
    var url = URL(fileURLWithPath: String(cString: info.dli_fname))
    while url.pathExtension != "xctest" {
      url.deleteLastPathComponent()
    }
    return url.deletingLastPathComponent().appendingPathComponent("anti-slop")
  }()

  static func run(arguments: [String]) throws -> CLIResult {
    let process = Process()
    process.executableURL = executable
    process.arguments = arguments
    let output = Pipe()
    let errors = Pipe()
    process.standardOutput = output
    process.standardError = errors
    try process.run()
    let outputData = output.fileHandleForReading.readDataToEndOfFile()
    let errorData = errors.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return CLIResult(
      output: String(bytes: outputData, encoding: .utf8) ?? "",
      status: process.terminationStatus,
      errors: String(bytes: errorData, encoding: .utf8) ?? "")
  }

  static func withTemporaryDirectory<T>(_ body: (URL) throws -> T) throws -> T {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    return try body(directory)
  }
}
