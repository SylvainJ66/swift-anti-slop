import SwiftSyntax

struct SwallowedErrorRule: Rule {
  func findings(in tree: SourceFileSyntax, locations: SourceLocationConverter) -> [Finding] {
    let visitor = Visitor(locations: locations)
    visitor.walk(tree)
    return visitor.findings
  }

  private final class Visitor: SyntaxVisitor {
    let locations: SourceLocationConverter
    var findings: [Finding] = []

    init(locations: SourceLocationConverter) {
      self.locations = locations
      super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: CatchClauseSyntax) -> SyntaxVisitorContinueKind {
      if let message = message(for: node) {
        report(at: node.catchKeyword, message: message)
      }
      return .visitChildren
    }

    override func visit(_ node: SequenceExprSyntax) -> SyntaxVisitorContinueKind {
      if let attempt = node.fallbackAttempt {
        report(at: attempt.tryKeyword, message: "The try? falls back to a default value")
      }
      return .visitChildren
    }

    private func message(for clause: CatchClauseSyntax) -> String? {
      let statements = clause.body.statements
      guard statements.count == 1, let item = statements.first?.item else { return nil }
      if item.isPrintCall {
        return "The catch block only prints the error"
      }
      if let returned = item.as(ReturnStmtSyntax.self)?.expression, returned.isDefaultValue {
        return "The catch block only returns a default value"
      }
      return nil
    }

    private func report(at token: TokenSyntax, message: String) {
      let location = token.startLocation(converter: locations)
      findings.append(
        Finding(rule: .swallowedError, line: location.line, column: location.column, message: message))
    }
  }
}

extension SequenceExprSyntax {
  fileprivate var fallbackAttempt: TryExprSyntax? {
    guard elements.count == 3,
      let attempt = elements.first?.as(TryExprSyntax.self),
      attempt.questionOrExclamationMark?.tokenKind == .postfixQuestionMark,
      elements[elements.index(after: elements.startIndex)].as(BinaryOperatorExprSyntax.self)?.operator.text == "??",
      elements.last?.isDefaultValue == true
    else { return nil }
    return attempt
  }
}

extension CodeBlockItemSyntax.Item {
  fileprivate var isPrintCall: Bool {
    let name = self.as(ExprSyntax.self)?.as(FunctionCallExprSyntax.self)?.calledExpression.trimmedDescription
    return ["print", "debugPrint", "dump", "NSLog"].contains(name)
  }
}
