import AntiSlopCore
import Foundation

func swiftFiles(under path: String) -> [String] {
  var isDirectory: ObjCBool = false
  guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue,
    let entries = FileManager.default.enumerator(atPath: path)
  else { return [path] }
  var files: [String] = []
  while let entry = entries.nextObject() as? String {
    let name = (entry as NSString).lastPathComponent
    if name.hasPrefix(".") {
      entries.skipDescendants()
    } else if name.hasSuffix(".swift") {
      files.append("\(path)/\(entry)")
    }
  }
  return files.sorted()
}

var foundSomething = false
var failedToRead = false
for argument in CommandLine.arguments.dropFirst() {
  for path in swiftFiles(under: argument) {
    let source: String
    do {
      source = try String(contentsOfFile: path, encoding: .utf8)
    } catch {
      FileHandle.standardError.write(Data("\(path): error: \(error.localizedDescription)\n".utf8))
      failedToRead = true
      continue
    }
    for finding in lint(source: source) {
      print("\(path):\(finding.line):\(finding.column): warning: \(finding.message) [\(finding.rule.rawValue)]")
      foundSomething = true
    }
  }
}
exit(failedToRead ? 2 : foundSomething ? 1 : 0)
