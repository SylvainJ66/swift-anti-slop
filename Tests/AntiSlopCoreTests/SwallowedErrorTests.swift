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
}
