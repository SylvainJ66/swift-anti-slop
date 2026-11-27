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
      let location = node.catchKeyword.startLocation(converter: locations)
      findings.append(
        Finding(
          rule: .swallowedError, line: location.line, column: location.column,
          message: "The catch block only prints the error"))
      return .visitChildren
    }
  }
}
