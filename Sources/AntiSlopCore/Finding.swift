public enum RuleID: String, Sendable {
  case swallowedError = "swallowed_error"
  case narrativeComment = "narrative_comment"
  case gcdInAsync = "gcd_in_async"
}

public struct Finding: Equatable, Sendable {
  public let rule: RuleID
  public let line: Int
  public let column: Int
  public let message: String

  public init(rule: RuleID, line: Int, column: Int, message: String) {
    self.rule = rule
    self.line = line
    self.column = column
    self.message = message
  }
}
