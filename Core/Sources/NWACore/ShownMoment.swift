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
