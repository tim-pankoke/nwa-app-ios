import Foundation

/// An invented Water with a Check of what it has of its own: Rules, Stretches with
/// their Banks and ends, a Predator Rule, and fish.
struct CheckedWater {
  /// The fingerprint of the Water below. It was worked out apart from the package, by
  /// a script that follows what `UnorderedJSON` says.
  static let fingerprint = "2208a64231c272c60c4197553f5fa1fef37c4b94235d5a7bc416ab2807411e9d"

  var latitude = 52.4
  var check: [String: Any]? = ["date": "2027-01-10", "fingerprint": fingerprint]
  var stretches = [
    InventedRuleBook.stretch(banks: ["left", "right"], from: [52.1, 7.5], to: [52.2, 7.6]),
    InventedRuleBook.stretch("Untere Strecke", description: "Der Rest.", approximateEnd: true),
  ]
  var rules: [[String: Any]]? = [
    InventedRuleBook.rule(
      periods: [("02-15", "03-15"), ("10-01", "12-31")], weekdays: ["tuesday", "friday"],
      stretches: ["Obere Strecke"], banks: ["left"]),
    InventedRuleBook.rule(
      "rods-and-bait", text: #"Nur "eine" Rute."#, note: "Zwei Quellen."),
  ]
  var predatorRules: [[String: Any]]? = [
    InventedRuleBook.rule(
      "rods-and-bait", text: "Keine Kunstköder.", periods: [("02-01", "04-30")])
  ]
  var species = [
    InventedRuleBook.species("Hecht", ["minimumSize": 50, "maximumSize": 85]),
    InventedRuleBook.species("Zander", ["closedSeason": InventedRuleBook.period("03-15", "05-15")]),
  ]
  var sourceOfTheFish = "https://www.example.com/fische"
  var noteOnTheFish: String?
  var hasFish = true

  /// As a document holds it.
  var water: [String: Any] {
    InventedRuleBook.water(
      505, kind: "river", latitude: latitude, stretches: stretches, rules: rules,
      predatorRules: predatorRules,
      fish: hasFish
        ? InventedRuleBook.fish(species, sources: [sourceOfTheFish], note: noteOnTheFish) : nil,
      check: check)
  }

  /// The Water after a change.
  static func with(_ change: (inout CheckedWater) -> Void) -> CheckedWater {
    var water = CheckedWater()
    change(&water)
    return water
  }
}
