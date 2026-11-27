import AntiSlopCore
import Foundation

func swiftFiles(under path: String) -> [String] {
  var isDirectory: ObjCBool = false
  guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue,
    let entries = FileManager.default.enumerator(atPath: path)
  else { return [path] }
  let relativePaths = entries.compactMap { $0 as? String }.filter { $0.hasSuffix(".swift") }
  return relativePaths.sorted().map { "\(path)/\($0)" }
}

var foundSomething = false
for argument in CommandLine.arguments.dropFirst() {
  for path in swiftFiles(under: argument) {
    let source = try String(contentsOfFile: path, encoding: .utf8)
    for finding in lint(source: source) {
      print("\(path):\(finding.line):\(finding.column): warning: \(finding.message) [\(finding.rule.rawValue)]")
      foundSomething = true
    }
  }
}
exit(foundSomething ? 1 : 0)
