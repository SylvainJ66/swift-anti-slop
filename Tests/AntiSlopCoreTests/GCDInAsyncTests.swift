import AntiSlopCore
import Testing

@Suite struct GCDInAsyncTests {
  @Test(
    "a GCD dispatch inside an async function or a Task should be reported",
    arguments: [
      "DispatchQueue.main.async { update() }",
      "DispatchQueue.global().sync { update() }",
      "DispatchQueue.main.asyncAfter(deadline: .now() + 1) { update() }",
    ]
  )
  func aGCDDispatchInsideAnAsyncFunctionOrATaskShouldBeReported(dispatch: String) {
    let source = """
      func load() async {
        \(dispatch)
      }

      """

    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(rule: .gcdInAsync, line: 2, column: 3, message: "A GCD dispatch inside async code; use structured concurrency")
      ])
  }

  @Test("a GCD dispatch inside a Task should be reported")
  func aGCDDispatchInsideATaskShouldBeReported() {
    let source = """
      Task {
        DispatchQueue.main.async { update() }
      }

      """

    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(rule: .gcdInAsync, line: 2, column: 3, message: "A GCD dispatch inside async code; use structured concurrency")
      ])
  }
}
