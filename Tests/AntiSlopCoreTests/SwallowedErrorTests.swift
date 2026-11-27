import AntiSlopCore
import Testing

@Suite struct SwallowedErrorTests {
  @Test("a catch block that only prints the error should be reported as a swallowed error")
  func aCatchBlockThatOnlyPrintsTheErrorShouldBeReportedAsASwallowedError() {
    let source = """
      do {
        try work()
      } catch {
        print(error)
      }

      """

    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(rule: .swallowedError, line: 3, column: 3, message: "The catch block only prints the error")
      ])
  }

  @Test(
    "a catch block that only calls debugPrint, dump or NSLog should be reported as a swallowed error",
    arguments: ["debugPrint(error)", "dump(error)", "NSLog(\"%@\", \"\\(error)\")"]
  )
  func aCatchBlockThatOnlyCallsDebugPrintDumpOrNSLogShouldBeReportedAsASwallowedError(call: String) {
    let source = """
      do {
        try work()
      } catch {
        \(call)
      }

      """

    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(rule: .swallowedError, line: 3, column: 3, message: "The catch block only prints the error")
      ])
  }

  @Test(
    "a catch block that only returns a default value should be reported as a swallowed error",
    arguments: ["nil", "[]", "[:]", "\"\"", "false", "0"]
  )
  func aCatchBlockThatOnlyReturnsADefaultValueShouldBeReportedAsASwallowedError(defaultValue: String) {
    let source = """
      func load() -> Int? {
        do {
          return try work()
        } catch {
          return \(defaultValue)
        }
      }

      """

    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(rule: .swallowedError, line: 4, column: 5, message: "The catch block only returns a default value")
      ])
  }

  @Test(
    "a try? that falls back to a default value should be reported as a swallowed error",
    arguments: ["nil", "[]", "[:]", "\"\"", "false", "0"]
  )
  func aTryQuestionMarkThatFallsBackToADefaultValueShouldBeReportedAsASwallowedError(defaultValue: String) {
    let source = """
      let value = try? load() ?? \(defaultValue)

      """

    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(rule: .swallowedError, line: 1, column: 13, message: "The try? falls back to a default value")
      ])
  }

  @Test(
    "a catch block that handles the error should not be reported",
    arguments: [
      "do {\n  try work()\n} catch {\n  recover(error)\n}\n",
      "do {\n  try work()\n} catch {\n  print(error)\n  throw error\n}\n",
      "func load() -> Int? {\n  do {\n    return try work()\n  } catch {\n    return fallback\n  }\n}\n",
      "func load() -> Int? {\n  do {\n    return try work()\n  } catch {\n    return\n  }\n}\n",
      "let value = try? load() ?? fallback\n",
      "let value = try? load()\n",
      "let value = try load() ?? 0\n",
      "let value = try? load() + 0\n",
      "let value = 1 ?? 0\n",
    ]
  )
  func aCatchBlockThatHandlesTheErrorShouldNotBeReported(source: String) {
    let findings = lint(source: source)

    #expect(findings.isEmpty)
  }
}
