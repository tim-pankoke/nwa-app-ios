import Foundation

/// Why no Check is entered, or no sheet for one is written: one sentence per reason.
package struct CheckRefusal: Error, Equatable {
  package let reasons: [String]

  package init(_ reasons: [String]) { self.reasons = reasons }
}

// What both commands ask of the document.

extension RuleBookDocument {
  /// The Rule book that they are for: the one of the newest Season.
  func ruleBookToCheck() throws(CheckRefusal) -> RuleBook {
    guard let newestRuleBook else { throw CheckRefusal(["The document holds no Rule book"]) }
    return newestRuleBook
  }
}

extension RuleBook {
  /// The reason to refuse each of the numbers that no Water of it has.
  func refusals(ofUnknown numbers: [Int]) -> [String] {
    Set(numbers).subtracting(waters.map(\.number)).sorted()
      .map { "\($0) is no Water of the Rule book" }
  }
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
    let ruleBook = try document.ruleBookToCheck()
    let book = document.ruleBooks.firstIndex { $0.season == ruleBook.season }!
    var refusals: [String] = []
    var text = JSONText(data)
    for (index, water) in ruleBook.waters.enumerated() where numbers.contains(water.number) {
      guard water.kind.canHaveRules else {
        refusals.append(
          "\(water.number) \(water.name) is a Canal Water, for which the app has no Rules")
        continue
      }
      guard let fingerprint = water.fingerprint else {
        refusals.append("\(water.number) \(water.name) has no Rules entered")
        continue
      }
      text.set(
        "check", to: ["date": Day(of: moment).description, "fingerprint": fingerprint],
        behind: "page",
        at: [.member("ruleBooks"), .element(book), .member("waters"), .element(index)])
    }
    refusals += ruleBook.refusals(ofUnknown: numbers)
    guard refusals.isEmpty else { throw CheckRefusal(refusals) }
    text.replace(at: [.member("version")], with: "\(document.version + 1)")
    return text.data
  }
}
