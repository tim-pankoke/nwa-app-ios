import Foundation

/// The notice that a Predator Rule holds, on the map and in the sheet of a Water.
public struct LureNotice: Equatable, Sendable {
  /// What the Rule says, with its last day.
  public let text: String
  /// Where the sources disagree about it. The sheet alone shows it, so that the
  /// notice covers little of the map.
  public let note: String?
}

extension [Rule] {
  /// The notice on the first of these Predator Rules that holds on the day, or none
  /// where none holds. It begins as given, such as "An den meisten Gewässern" for
  /// "An den meisten Gewässern gilt bis 15. Mai: Keine Kunstköder."
  func lureNotice(on day: Day, beginning: String) -> LureNotice? {
    first { $0.holds(on: day) }.map { rule in
      LureNotice(
        text: "\(beginning) gilt \(rule.endInWords(on: day)): \(rule.text)", note: rule.note)
    }
  }
}
