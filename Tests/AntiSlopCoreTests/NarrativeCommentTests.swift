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

  @Test("a comment that paraphrases the next line should be reported as a narrative comment")
  func aCommentThatParaphrasesTheNextLineShouldBeReportedAsANarrativeComment() {
    let source = """
      let first = 1
      // Load the user data
      let userData = loadUserData()

      """

    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(rule: .narrativeComment, line: 2, column: 1, message: "The comment paraphrases the next line")
      ])
  }

  @Test("a comment of eight words that paraphrases the next line should be reported as a narrative comment")
  func aCommentOfEightWordsThatParaphrasesTheNextLineShouldBeReportedAsANarrativeComment() {
    let source = """
      // Load user data now please again later today
      let userData = loadUserDataNowPleaseAgainLaterToday()

      """

    let findings = lint(source: source)

    #expect(
      findings == [
        Finding(rule: .narrativeComment, line: 1, column: 1, message: "The comment paraphrases the next line")
      ])
  }

  @Test(
    "doc comments, MARK comments and SAFETY comments should not be reported as narrative comments",
    arguments: [
      "/// Step 1: load the data\nlet userData = loadUserData()\n",
      "/// Load the user data\nlet userData = loadUserData()\n",
      "/** 1. Load the user data */\nlet userData = loadUserData()\n",
      "// MARK: Load the user data\nlet markLoadUserData = 1\n",
      "// MARK: - 1. Load\nlet markLoad = 1\n",
      "// SAFETY: pointer is valid\nlet safetyPointerValid = 1\n",
      "// SAFETY: Step 1 holds\nlet safetyHolds = 1\n",
    ]
  )
  func docCommentsMARKCommentsAndSAFETYCommentsShouldNotBeReportedAsNarrativeComments(source: String) {
    let findings = lint(source: source)

    #expect(findings.isEmpty)
  }

  @Test(
    "a comment that adds information should not be reported as a narrative comment",
    arguments: [
      "// Retry because the server flakes\nlet userData = loadUserData()\n",
      "// Load the user data\n\nlet userData = loadUserData()\n",
      "// Load user data now please then again later today\nlet userData = loadUserDataNowPleaseAgainLaterToday()\n",
      "// the\nlet the = 1\n",
      "// Load the user data\n",
    ]
  )
  func aCommentThatAddsInformationShouldNotBeReportedAsANarrativeComment(source: String) {
    let findings = lint(source: source)

    #expect(findings.isEmpty)
  }

  @Test(
    "a comment that starts with a decimal number or a number range should not be reported as a step-numbered comment",
    arguments: [
      "// 3.5 seconds before the server gives up\nlet timeout = 3.5\n",
      "// 2.0 API keeps the old name\nlet name = legacyName\n",
      "// 1-2 retries are enough\nlet retries = 2\n",
    ]
  )
  func aCommentThatStartsWithADecimalNumberOrANumberRangeShouldNotBeReportedAsAStepNumberedComment(source: String) {
    let findings = lint(source: source)

    #expect(findings.isEmpty)
  }

  @Test("single-letter words in a comment should not count toward a paraphrase of the next line")
  func singleLetterWordsInACommentShouldNotCountTowardAParaphraseOfTheNextLine() {
    let source = """
      // [pP][+-]?[0-9][0-9_]*
      let pConsumed = advance(matching: "p", "P")

      """

    let findings = lint(source: source)

    #expect(findings.isEmpty)
  }
}
