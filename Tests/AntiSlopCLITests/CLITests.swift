import Foundation
import Testing

@Suite struct CLITests {
  @Test("the command-line tool should print each finding as path:line:column: warning: message [rule] and exit with status 1")
  func theCommandLineToolShouldPrintEachFindingAsPathLineColumnWarningMessageRuleAndExitWithStatus1() throws {
    let source = """
      do {
        try work()
      } catch {
        print(error)
      }

      """

    let result = try CLIRunner.withTemporaryDirectory { directory in
      let file = directory.appendingPathComponent("Bad.swift")
      try source.write(to: file, atomically: true, encoding: .utf8)
      let result = try CLIRunner.run(arguments: [file.path])
      return CLIResult(output: result.output.replacingOccurrences(of: file.path, with: "Bad.swift"), status: result.status)
    }

    #expect(
      result
        == CLIResult(
          output: "Bad.swift:3:3: warning: The catch block only prints the error [swallowed_error]\n",
          status: 1))
  }

  @Test("the command-line tool should print nothing and exit with status 0 when no file has a finding")
  func theCommandLineToolShouldPrintNothingAndExitWithStatus0WhenNoFileHasAFinding() throws {
    let source = "let answer = 42\n"

    let result = try CLIRunner.withTemporaryDirectory { directory in
      let file = directory.appendingPathComponent("Good.swift")
      try source.write(to: file, atomically: true, encoding: .utf8)
      return try CLIRunner.run(arguments: [file.path])
    }

    #expect(result == CLIResult(output: "", status: 0))
  }

  @Test("the command-line tool should lint every Swift file beneath a directory argument")
  func theCommandLineToolShouldLintEverySwiftFileBeneathADirectoryArgument() throws {
    let source = "let value = try? load() ?? 0\n"

    let result = try CLIRunner.withTemporaryDirectory { directory in
      let nested = directory.appendingPathComponent("Nested")
      try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
      try source.write(to: nested.appendingPathComponent("B.swift"), atomically: true, encoding: .utf8)
      try source.write(to: directory.appendingPathComponent("A.swift"), atomically: true, encoding: .utf8)
      try source.write(to: directory.appendingPathComponent("notes.txt"), atomically: true, encoding: .utf8)
      let result = try CLIRunner.run(arguments: [directory.path])
      return CLIResult(output: result.output.replacingOccurrences(of: directory.path, with: "dir"), status: result.status)
    }

    #expect(
      result
        == CLIResult(
          output: """
            dir/A.swift:1:13: warning: The try? falls back to a default value [swallowed_error]
            dir/Nested/B.swift:1:13: warning: The try? falls back to a default value [swallowed_error]

            """,
          status: 1))
  }

  @Test("the command-line tool should skip hidden files and folders beneath a directory argument")
  func theCommandLineToolShouldSkipHiddenFilesAndFoldersBeneathADirectoryArgument() throws {
    let source = "let value = try? load() ?? 0\n"

    let result = try CLIRunner.withTemporaryDirectory { directory in
      let checkouts = directory.appendingPathComponent(".build/checkouts")
      try FileManager.default.createDirectory(at: checkouts, withIntermediateDirectories: true)
      try source.write(to: checkouts.appendingPathComponent("Dependency.swift"), atomically: true, encoding: .utf8)
      try source.write(to: directory.appendingPathComponent(".Hidden.swift"), atomically: true, encoding: .utf8)
      try source.write(to: directory.appendingPathComponent("A.swift"), atomically: true, encoding: .utf8)
      let result = try CLIRunner.run(arguments: [directory.path])
      return CLIResult(output: result.output.replacingOccurrences(of: directory.path, with: "dir"), status: result.status)
    }

    #expect(
      result
        == CLIResult(
          output: "dir/A.swift:1:13: warning: The try? falls back to a default value [swallowed_error]\n",
          status: 1))
  }

  @Test("the command-line tool should report an unreadable path on standard error, lint the other paths, and exit with status 2")
  func theCommandLineToolShouldReportAnUnreadablePathOnStandardErrorLintTheOtherPathsAndExitWithStatus2() throws {
    let source = "let value = try? load() ?? 0\n"

    let result = try CLIRunner.withTemporaryDirectory { directory in
      let file = directory.appendingPathComponent("A.swift")
      try source.write(to: file, atomically: true, encoding: .utf8)
      let missing = directory.appendingPathComponent("Missing.swift")
      let result = try CLIRunner.run(arguments: [missing.path, file.path])
      return CLIResult(
        output: result.output.replacingOccurrences(of: directory.path, with: "dir"),
        status: result.status,
        errors: result.errors.replacingOccurrences(of: directory.path, with: "dir"))
    }

    #expect(result.output == "dir/A.swift:1:13: warning: The try? falls back to a default value [swallowed_error]\n")
    #expect(result.status == 2)
    #expect(result.errors.hasPrefix("dir/Missing.swift: error: "))
  }
}
