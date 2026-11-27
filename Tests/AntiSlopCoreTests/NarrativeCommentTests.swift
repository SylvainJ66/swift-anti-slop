import AntiSlopCore
import Testing

@Suite struct NarrativeCommentTests {
  @Test(
    "a step-numbered comment should be reported as a narrative comment",
    arguments: ["// Step 1: load the data", "// 2. prepare things", "// 3) do the work", "// step 4 - finish up"]
  )
  func aStepNumberedCommentShouldBeReportedAsANarrativeComment(comment: String) {
    let source = """
      let first = 1
      \(comment)
      let second = 2

      """

    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(rule: .narrativeComment, line: 2, column: 1, message: "The comment narrates a step")
      ])
  }
}
