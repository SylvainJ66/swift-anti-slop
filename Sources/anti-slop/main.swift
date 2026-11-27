import AntiSlopCore
import Foundation

var foundSomething = false
for path in CommandLine.arguments.dropFirst() {
  let source = try String(contentsOfFile: path, encoding: .utf8)
  for finding in lint(source: source) {
    print("\(path):\(finding.line):\(finding.column): warning: \(finding.message) [\(finding.rule.rawValue)]")
    foundSomething = true
  }
}
exit(foundSomething ? 1 : 0)
