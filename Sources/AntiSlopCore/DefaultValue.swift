import SwiftSyntax

extension ExprSyntax {
  var isDefaultValue: Bool {
    ["nil", "[]", "[:]", "\"\"", "false", "0"].contains(trimmedDescription)
  }
}
