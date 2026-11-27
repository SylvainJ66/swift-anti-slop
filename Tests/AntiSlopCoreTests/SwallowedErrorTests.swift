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
}
