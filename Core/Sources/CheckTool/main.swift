import Foundation
import NWACore

// The two commands for the User's Check of the Waters (docs/setup.md). Each takes the file
// of the Rule book's document, and Waters by their numbers:
//
//   CheckTool sheet <document> <sheet> [unchecked | <number>...]
//     writes the sheet for the Check as Markdown: for all Waters, for those that are
//     unchecked, or for these;
//   CheckTool enter <document> <number>...
//     enters a Check of these Waters in the document, with today's date.

let arguments = Array(CommandLine.arguments.dropFirst())
do {
  switch arguments.first {
  case "sheet" where arguments.count >= 3:
    let document = try RuleBookDocument(data: Data(contentsOf: URL(filePath: arguments[1])))
    let scope = try CheckScope(words: Array(arguments[3...]))
    let sheet = try CheckSheet.markdown(of: document, for: scope)
    try Data(sheet.utf8).write(to: URL(filePath: arguments[2]))
  case "enter" where arguments.count >= 2:
    let file = URL(filePath: arguments[1])
    let scope = try CheckScope(words: Array(arguments[2...]))
    let document = try CheckEntry.document(Data(contentsOf: file), withChecksOf: scope, at: .now)
    try document.write(to: file)
  default:
    throw CheckRefusal([
      "usage: CheckTool sheet <document> <sheet> [unchecked | <number>...]",
      "usage: CheckTool enter <document> <number>...",
    ])
  }
} catch let refusal as CheckRefusal {
  fail(refusal.reasons)
} catch {
  fail(["\(error)"])
}

func fail(_ reasons: [String]) -> Never {
  let lines = reasons.map { "CheckTool: \($0)\n" }.joined()
  FileHandle.standardError.write(Data(lines.utf8))
  exit(1)
}
