import Testing

@Suite struct PresetTests {
  @Test(
    "print, debugPrint, dump and NSLog calls should be reported as debug leftovers",
    arguments: ["print(\"x\")", "debugPrint(\"x\")", "dump(\"x\")", "NSLog(\"x\")"]
  )
  func printDebugPrintDumpAndNSLogCallsShouldBeReportedAsDebugLeftovers(call: String) throws {
    let source = "import Foundation\n\n\(call)\n"

    let findings = try SwiftLintRunner.lint(source)

    #expect(findings == [Finding(rule: "debug_leftover", line: 3)])
  }

  @Test("a print inside a comment or a string literal should not be reported")
  func aPrintInsideACommentOrAStringLiteralShouldNotBeReported() throws {
    let source = "// print(\"x\")\nlet text = \"print(1)\"\n"

    let findings = try SwiftLintRunner.lint(source)

    #expect(findings.isEmpty)
  }

  @Test("an empty catch block should be reported")
  func anEmptyCatchBlockShouldBeReported() throws {
    let source = """
      import Foundation

      do {
        _ = try Data(contentsOf: URL(fileURLWithPath: "a"))
      } catch {
      }

      """

    let findings = try SwiftLintRunner.lint(source)

    #expect(findings == [Finding(rule: "no_empty_block", line: 5)])
  }

  @Test("a force unwrap should be reported")
  func aForceUnwrapShouldBeReported() throws {
    let source = """
      let value: Int? = nil
      let unwrapped = value!

      """

    let findings = try SwiftLintRunner.lint(source)

    #expect(findings == [Finding(rule: "force_unwrapping", line: 2)])
  }

  @Test("a Task whose throwing body has no catch should be reported")
  func aTaskWhoseThrowingBodyHasNoCatchShouldBeReported() throws {
    let source = """
      Task {
        try await Task.sleep(for: .seconds(1))
      }

      """

    let findings = try SwiftLintRunner.lint(source)

    #expect(findings == [Finding(rule: "unhandled_throwing_task", line: 1)])
  }

  @Test("an async function that never awaits should be reported")
  func anAsyncFunctionThatNeverAwaitsShouldBeReported() throws {
    let source = """
      func load() async -> Int {
        1
      }

      """

    let findings = try SwiftLintRunner.lint(source)

    #expect(findings == [Finding(rule: "async_without_await", line: 1)])
  }

  @Test(
    "an unchecked Sendable conformance or a nonisolated(unsafe) declaration without a SAFETY comment should be reported",
    arguments: [
      "final class Box: @unchecked Sendable {\n  var value = 0\n}\n",
      "nonisolated(unsafe) var counter = 0\n",
    ]
  )
  func anUncheckedSendableConformanceOrANonisolatedUnsafeDeclarationWithoutASafetyCommentShouldBeReported(
    source: String
  ) throws {
    let findings = try SwiftLintRunner.lint(source)

    #expect(findings == [Finding(rule: "unsafe_concurrency_without_safety", line: 1)])
  }

  @Test(
    "an unchecked Sendable conformance or a nonisolated(unsafe) declaration with a SAFETY comment on the same line should not be reported",
    arguments: [
      "final class Box: @unchecked Sendable {  // SAFETY: guarded by a lock\n  var value = 0\n}\n",
      "nonisolated(unsafe) var counter = 0  // SAFETY: written once at launch\n",
    ]
  )
  func anUncheckedSendableConformanceOrANonisolatedUnsafeDeclarationWithASafetyCommentOnTheSameLineShouldNotBeReported(
    source: String
  ) throws {
    let findings = try SwiftLintRunner.lint(source)

    #expect(findings.isEmpty)
  }

  @Test(
    "NavigationView, foregroundColor, cornerRadius and ObservableObject should be reported as superseded SwiftUI APIs",
    arguments: [
      "let view = NavigationView { EmptyView() }\n",
      "let view = Text(\"a\").foregroundColor(.red)\n",
      "let view = Text(\"a\").cornerRadius(4)\n",
      "final class Model: ObservableObject {\n  var value = 0\n}\n",
    ]
  )
  func navigationViewForegroundColorCornerRadiusAndObservableObjectShouldBeReportedAsSupersededSwiftUIAPIs(
    source: String
  ) throws {
    let findings = try SwiftLintRunner.lint(source)

    #expect(findings == [Finding(rule: "superseded_swiftui_api", line: 1)])
  }

  @Test("an unused function parameter should be reported")
  func anUnusedFunctionParameterShouldBeReported() throws {
    let source = """
      func greet(name: String, times: Int) -> String {
        "Hello \\(name)"
      }

      """

    let findings = try SwiftLintRunner.lint(source)

    #expect(findings == [Finding(rule: "unused_parameter", line: 1)])
  }

  @Test(
    "a superseded SwiftUI API or an unsafe concurrency construct named in a comment should not be reported",
    arguments: [
      "// NavigationView is replaced by NavigationStack\n",
      "// ObservableObject is replaced by @Observable\n",
      "// .foregroundColor(.red) is replaced by foregroundStyle\n",
      "// never mark a type @unchecked Sendable\n",
      "// avoid nonisolated(unsafe)\n",
    ]
  )
  func aSupersededSwiftUIAPIOrAnUnsafeConcurrencyConstructNamedInACommentShouldNotBeReported(
    source: String
  ) throws {
    let findings = try SwiftLintRunner.lint(source)

    #expect(findings.isEmpty)
  }

  @Test("idiomatic Swift without slop should produce no finding")
  func idiomaticSwiftWithoutSlopShouldProduceNoFinding() throws {
    let source = """
      import Observation
      import SwiftUI

      @Observable
      final class Counter {
        var value = 0
      }

      struct CounterView: View {
        let counter: Counter

        var body: some View {
          NavigationStack {
            Text("\\(counter.value)").foregroundStyle(.red)
          }
        }
      }

      func fetch() async throws -> Int {
        try await Task.sleep(for: .seconds(1))
        return 1
      }

      func start() {
        Task {
          do {
            _ = try await fetch()
          } catch {
            handle(error)
          }
        }
      }

      func handle(_ error: Error) {
        guard let message = Optional(error.localizedDescription) else { return }
        _ = message
      }

      nonisolated(unsafe) var counter = 0  // SAFETY: written once at launch

      """

    let findings = try SwiftLintRunner.lint(source)

    #expect(findings.isEmpty)
  }
}
