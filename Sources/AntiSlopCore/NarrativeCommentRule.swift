import SwiftSyntax

struct NarrativeCommentRule: Rule {
  func findings(in tree: SourceFileSyntax, locations: SourceLocationConverter) -> [Finding] {
    let visitor = Visitor(locations: locations)
    visitor.walk(tree)
    return visitor.comments.compactMap { comment in
      guard let message = visitor.message(for: comment) else { return nil }
      return Finding(rule: .narrativeComment, line: comment.line, column: comment.column, message: message)
    }
  }

  private struct Comment {
    let text: String
    let line: Int
    let column: Int
  }

  private final class Visitor: SyntaxVisitor {
    let locations: SourceLocationConverter
    var comments: [Comment] = []
    var wordsByLine: [Int: Set<String>] = [:]

    init(locations: SourceLocationConverter) {
      self.locations = locations
      super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
      var offset = token.position
      for piece in token.leadingTrivia {
        if case .lineComment(let text) = piece {
          let location = locations.location(for: offset)
          comments.append(Comment(text: text, line: location.line, column: location.column))
        }
        offset = offset.advanced(by: piece.sourceLength.utf8Length)
      }
      if case .identifier(let name) = token.tokenKind {
        let line = locations.location(for: offset).line
        wordsByLine[line, default: []].formUnion(name.words)
      }
      return .visitChildren
    }

    func message(for comment: Comment) -> String? {
      if comment.text.isAnnotation {
        return nil
      }
      if comment.text.isStepNumbered {
        return "The comment narrates a step"
      }
      let commentWords = comment.text.contentWords
      if comment.text.wordCount <= 8, !commentWords.isEmpty, commentWords.isSubset(of: wordsByLine[comment.line + 1] ?? []) {
        return "The comment paraphrases the next line"
      }
      return nil
    }
  }
}

extension String {
  fileprivate var isStepNumbered: Bool {
    dropFirst(2).prefixMatch(of: /\s*(?:step\s*)?\d+\s*[.):-](?!\d)/.ignoresCase()) != nil
  }

  fileprivate var isAnnotation: Bool {
    let body = dropFirst(2).drop(while: \.isWhitespace)
    return body.hasPrefix("MARK:") || body.hasPrefix("SAFETY:")
  }

  fileprivate var wordCount: Int {
    String(dropFirst(2)).words.count
  }

  fileprivate var contentWords: Set<String> {
    let stopWords: Set<String> = ["a", "an", "the", "to", "of", "for", "and", "in", "on", "is", "it", "this", "that", "with", "we", "then"]
    return Set(String(dropFirst(2)).words.filter { $0.count > 1 }).subtracting(stopWords)
  }

  fileprivate var words: [String] {
    var words: [String] = []
    var current = ""
    var previous: Character?
    for character in self {
      let startsWord = character.isUppercase && previous?.isLowercase == true
      if !character.isLetter || startsWord, !current.isEmpty {
        words.append(current.lowercased())
        current = ""
      }
      if character.isLetter { current.append(character) }
      previous = character
    }
    if !current.isEmpty { words.append(current.lowercased()) }
    return words
  }
}
