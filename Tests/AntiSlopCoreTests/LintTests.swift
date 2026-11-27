import AntiSlopCore
import Testing

@Suite struct LintTests {
  @Test("findings from every rule should be reported in source order")
  func findingsFromEveryRuleShouldBeReportedInSourceOrder() {
    let source = """
      func load() async {
        DispatchQueue.main.async { update() }
        let value = try? read() ?? 0
      }
      // Step 1: done
      do {
        try work()
      } catch {
        print(error)
      }

      """

    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(rule: .gcdInAsync, line: 2, column: 3, message: "A GCD dispatch inside async code; use structured concurrency"),
        Finding(rule: .swallowedError, line: 3, column: 15, message: "The try? falls back to a default value"),
        Finding(rule: .narrativeComment, line: 5, column: 1, message: "The comment narrates a step"),
        Finding(rule: .swallowedError, line: 8, column: 3, message: "The catch block only prints the error"),
      ])
  }
}
