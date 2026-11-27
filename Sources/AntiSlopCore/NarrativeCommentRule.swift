import SwiftSyntax

struct NarrativeCommentRule: Rule {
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

    override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
      var offset = token.position
      for piece in token.leadingTrivia {
        if case .lineComment(let text) = piece, text.isStepNumbered {
          let location = locations.location(for: offset)
          findings.append(
            Finding(
              rule: .narrativeComment, line: location.line, column: location.column,
              message: "The comment narrates a step"))
        }
        offset = offset.advanced(by: piece.sourceLength.utf8Length)
      }
      return .visitChildren
    }
  }
}

extension String {
  fileprivate var isStepNumbered: Bool {
    dropFirst(2).prefixMatch(of: /\s*(?:step\s*)?\d+\s*[.):-]/.ignoresCase()) != nil
  }
}
