import SwiftSyntax

struct GCDInAsyncRule: Rule {
  func findings(in tree: SourceFileSyntax, locations: SourceLocationConverter) -> [Finding] {
    let visitor = Visitor(locations: locations)
    visitor.walk(tree)
    return visitor.findings
  }

  private final class Visitor: SyntaxVisitor {
    let locations: SourceLocationConverter
    var findings: [Finding] = []
    var asyncContexts: [Bool] = []

    init(locations: SourceLocationConverter) {
      self.locations = locations
      super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
      asyncContexts.append(node.signature.effectSpecifiers?.asyncSpecifier != nil)
      return .visitChildren
    }

    override func visitPost(_ node: FunctionDeclSyntax) {
      asyncContexts.removeLast()
    }

    override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
      asyncContexts.append(node.signature.effectSpecifiers?.asyncSpecifier != nil)
      return .visitChildren
    }

    override func visitPost(_ node: InitializerDeclSyntax) {
      asyncContexts.removeLast()
    }

    override func visit(_ node: AccessorDeclSyntax) -> SyntaxVisitorContinueKind {
      asyncContexts.append(node.effectSpecifiers?.asyncSpecifier != nil)
      return .visitChildren
    }

    override func visitPost(_ node: AccessorDeclSyntax) {
      asyncContexts.removeLast()
    }

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
      if node.startsAsyncContext {
        asyncContexts.append(true)
      } else if asyncContexts.last == true, node.isGCDDispatch {
        let location = node.startLocation(converter: locations)
        findings.append(
          Finding(
            rule: .gcdInAsync, line: location.line, column: location.column,
            message: "A GCD dispatch inside async code; use structured concurrency"))
      }
      return .visitChildren
    }

    override func visitPost(_ node: FunctionCallExprSyntax) {
      if node.startsAsyncContext {
        asyncContexts.removeLast()
      }
    }
  }
}

extension FunctionCallExprSyntax {
  fileprivate var startsAsyncContext: Bool {
    ["Task", "Task.detached"].contains(calledExpression.trimmedDescription)
      || calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text == "task"
  }

  fileprivate var isGCDDispatch: Bool {
    guard let member = calledExpression.as(MemberAccessExprSyntax.self) else { return false }
    return ["async", "sync", "asyncAfter"].contains(member.declName.baseName.text)
      && member.base?.trimmedDescription.hasPrefix("DispatchQueue") == true
  }
}
