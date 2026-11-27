import SwiftParser
import SwiftSyntax

protocol Rule: Sendable {
  func findings(in tree: SourceFileSyntax, locations: SourceLocationConverter) -> [Finding]
}

let rules: [any Rule] = [SwallowedErrorRule(), NarrativeCommentRule(), GCDInAsyncRule()]

public func lint(source: String) -> [Finding] {
  let tree = Parser.parse(source: source)
  let locations = SourceLocationConverter(fileName: "", tree: tree)
  return
    rules
    .flatMap { $0.findings(in: tree, locations: locations) }
    .sorted { ($0.line, $0.column) < ($1.line, $1.column) }
}
