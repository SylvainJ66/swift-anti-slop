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

  @Test(
    "a GCD dispatch inside an async initializer, an async accessor or a SwiftUI task modifier should be reported",
    arguments: [
      ("init() async {\n  DispatchQueue.main.async { update() }\n}\n", 2, 3),
      ("var value: Int {\n  get async {\n    DispatchQueue.main.async { update() }\n    return 1\n  }\n}\n", 3, 5),
      ("Text(title).task {\n  DispatchQueue.main.async { update() }\n}\n", 2, 3),
      ("Text(title).task(id: title) {\n  DispatchQueue.main.async { update() }\n}\n", 2, 3),
    ]
  )
  func aGCDDispatchInsideAnAsyncInitializerAnAsyncAccessorOrASwiftUITaskModifierShouldBeReported(
    source: String, line: Int, column: Int
  ) {
    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(
          rule: .gcdInAsync, line: line, column: column, message: "A GCD dispatch inside async code; use structured concurrency")
      ])
  }

  @Test(
    "a GCD dispatch outside any async context should not be reported",
    arguments: [
      "func load() {\n  DispatchQueue.main.async { update() }\n}\n",
      "DispatchQueue.main.async { update() }\n",
      "func load() async {\n  func refresh() {\n    DispatchQueue.main.async { update() }\n  }\n}\n",
      "func load() async {\n  queue.async { update() }\n}\n",
      "func load() async {\n  await update()\n}\n",
      "func load() async {\n  DispatchQueue.main.setTarget(queue: queue)\n}\n",
      "func load() async {\n  Other.main.async { update() }\n}\n",
      "func load() async {\n  DispatchQueue.main\n}\n",
      "func load() async {}\nDispatchQueue.main.async { update() }\n",
      "func load() {\n  Task {}\n  DispatchQueue.main.async { update() }\n}\n",
      "init() async {}\nDispatchQueue.main.async { update() }\n",
      "var value: Int {\n  get async { 1 }\n}\nDispatchQueue.main.async { update() }\n",
      "func load() async {\n  struct Box {\n    init() {\n      DispatchQueue.main.async { update() }\n    }\n  }\n}\n",
    ]
  )
  func aGCDDispatchOutsideAnyAsyncContextShouldNotBeReported(source: String) {
    let findings = lint(source: source)

    #expect(findings.isEmpty)
  }
}
