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
      report(at: node.catchKeyword, message: message(for: node))
      return .visitChildren
    }

    override func visit(_ node: TryExprSyntax) -> SyntaxVisitorContinueKind {
      if let sequence = node.expression.as(SequenceExprSyntax.self), sequence.fallsBackToDefaultValue {
        report(at: node.tryKeyword, message: "The try? falls back to a default value")
      }
      return .visitChildren
    }

    private func message(for clause: CatchClauseSyntax) -> String {
      if let returned = clause.body.statements.first?.item.as(ReturnStmtSyntax.self)?.expression,
        returned.isDefaultValue
      {
        return "The catch block only returns a default value"
      }
      return "The catch block only prints the error"
    }

    private func report(at token: TokenSyntax, message: String) {
      let location = token.startLocation(converter: locations)
      findings.append(
        Finding(rule: .swallowedError, line: location.line, column: location.column, message: message))
    }
  }
}

extension SequenceExprSyntax {
  fileprivate var fallsBackToDefaultValue: Bool {
    elements.last?.isDefaultValue ?? false
  }
}
