import Foundation

// The notice that a Predator Rule holds, on the map and in the sheet of a Water.

extension [Rule] {
  /// What the first of these Predator Rules that holds on the day says, with its
  /// last day, or none where none holds. It begins as given, such as "An den meisten
  /// Gewässern" for "An den meisten Gewässern gilt bis 15. Mai: Keine Kunstköder."
  func lureNotice(on day: Day, beginning: String) -> String? {
    first { $0.holds(on: day) }.map { rule in
      let period = rule.periods.first { $0.contains(day.dayOfYear) }
      let until = period.map { "bis \($0.to.text)" } ?? "das ganze Jahr"
      return "\(beginning) gilt \(until): \(rule.text)"
    }
  }
}
