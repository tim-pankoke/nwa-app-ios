import Foundation

/// Why no Check is entered, or no sheet for one is written: one sentence per reason.
package struct CheckRefusal: Error, Equatable {
  package let reasons: [String]

  package init(_ reasons: [String]) { self.reasons = reasons }

  static func noWater(_ number: Int) -> String { "\(number) is no Water of the Rule book" }
}

/// Enters the User's Checks in the document of the Rule book, as `make enter-check` does.
package enum CheckEntry {
  /// The document with a Check of each of these Waters, which have to be named by their
  /// numbers, in the Rule book of its newest Season, on the day that the moment lies in.
  /// Nothing else of it changes but its version, which each change raises. It refuses all
  /// of them where one cannot be checked.
  package static func document(
    _ data: Data, withChecksOf scope: CheckScope, at moment: Date
  ) throws -> Data {
    guard case .waters(let numbers) = scope, !numbers.isEmpty else {
      throw CheckRefusal(["Name the Waters by their numbers"])
    }
    let document = try RuleBookDocument(data: data)
    let season = document.newestRuleBook?.season
    let book = document.ruleBooks.firstIndex { $0.season == season }
    var refusals: [String] = []
    var text = JSONText(data)
    for number in Set(numbers).sorted() {
      guard let book,
        let index = document.ruleBooks[book].waters.firstIndex(where: { $0.number == number })
      else {
        refusals.append(CheckRefusal.noWater(number))
        continue
      }
      let water = document.ruleBooks[book].waters[index]
      guard water.kind.canHaveRules, let fingerprint = water.fingerprint else {
        let reason =
          water.kind.canHaveRules
          ? "has no Rules entered" : "is a Canal Water, for which the app has no Rules"
        refusals.append("\(number) \(water.name) \(reason)")
        continue
      }
      text.set(
        "check", to: ["date": Day(of: moment).description, "fingerprint": fingerprint],
        behind: "page",
        at: [.member("ruleBooks"), .element(book), .member("waters"), .element(index)])
    }
    guard refusals.isEmpty else { throw CheckRefusal(refusals) }
    text.replace(at: [.member("version")], with: "\(document.version + 1)")
    return text.data
  }
}
