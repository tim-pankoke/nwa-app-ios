import Foundation

/// The moment that the map and the sheets of the Waters are worked out for. It is
/// the one place from which all they show takes its day.
struct ShownMoment {
  let moment: Date
  /// Whether it stands for a Picked day, and not for now.
  let isOfPickedDay: Bool

  init(now: Date) {
    moment = now
    isOfPickedDay = false
  }

  /// A Picked day shows as it is at 12:00.
  init(pickedDay: Day) {
    moment = pickedDay.noon
    isOfPickedDay = true
  }
}

extension MapModel {
  /// The day that the map and an open Water show, as the button for the choice of
  /// another one names it.
  public struct DayChoice: Equatable, Sendable {
    /// What the button says: "Heute", or the Picked day, such as "Sa., 3. Juli 2027".
    public let title: String
    /// The button's name for VoiceOver.
    public let accessibilityLabel: String
    /// Whether it is a Picked day, and not today.
    public let isPickedDay: Bool
    /// The days there are to pick from: from the first moment of the first Season that
    /// has a Rule book to the last second of the last one.
    public let days: ClosedRange<Date>
    /// 12:00 on the day that the choice begins with: the one the map shows or, where
    /// that is not among the days, the closest one that is.
    public let initialDay: Date
  }
}

extension MapModel.DayChoice {
  /// Is none where the document has no Rule book.
  init?(pickedDay: Day?, today: Day, in document: RuleBookDocument) {
    let seasons = document.ruleBooks.map(\.season)
    guard let first = seasons.min().map(Day.init(firstOf:)),
      let afterLast = seasons.max().map({ Day(firstOf: $0 + 1) })
    else { return nil }
    let shown = pickedDay ?? today
    days = first.start...afterLast.start.addingTimeInterval(-1)
    initialDay = min(max(shown.noon, first.noon), afterLast.previous.noon)
    title = pickedDay?.start.germanShortWeekdayAndDay ?? "Heute"
    accessibilityLabel =
      pickedDay.map { "Gewählter Tag: \($0.start.germanWeekdayAndDay)" } ?? title
    isPickedDay = pickedDay != nil
  }
}
