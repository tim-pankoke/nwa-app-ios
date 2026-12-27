import Foundation

/// A part of a day at the place of a Water: the night until sunrise, the time
/// until sunset, or the night until midnight. A Rule holds in all of it or not
/// at all, so that the Status changes only where a part begins.
struct DayPart {
  /// What a part begins with.
  enum Turn: Int {
    case midnight, sunrise, sunset
  }

  let day: Day
  let place: Place
  let turn: Turn
  /// Its first moment.
  let start: Date

  var isNight: Bool { turn != .sunrise }

  /// The part the moment lies in.
  init(of moment: Date, at place: Place) {
    let day = Day(of: moment)
    let sun = Sun(on: day, at: place)
    let turn: Turn =
      moment < sun.sunrise ? .midnight : moment < sun.sunset ? .sunrise : .sunset
    self.init(of: day, from: turn, at: place)
  }

  /// The part of the day that begins with the turn.
  init(of day: Day, from turn: Turn, at place: Place) {
    self.day = day
    self.place = place
    self.turn = turn
    start =
      switch turn {
      case .midnight: day.start
      case .sunrise: Sun(on: day, at: place).sunrise
      case .sunset: Sun(on: day, at: place).sunset
      }
  }

  /// The part after it.
  var next: DayPart {
    guard let turn = Turn(rawValue: turn.rawValue + 1) else {
      return DayPart(of: day.next, from: .midnight, at: place)
    }
    return DayPart(of: day, from: turn, at: place)
  }

  /// The part before it.
  var previous: DayPart {
    guard let turn = Turn(rawValue: turn.rawValue - 1) else {
      return DayPart(of: day.previous, from: .sunset, at: place)
    }
    return DayPart(of: day, from: turn, at: place)
  }

  /// Whether it is the first one after an earlier part to begin with its turn, so
  /// that "sunset" alone says which one it is.
  func isFirstOfItsTurn(after earlier: DayPart) -> Bool {
    DayPart(of: day.previous, from: turn, at: place).start <= earlier.start
  }
}
