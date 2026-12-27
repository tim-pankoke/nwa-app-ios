import Foundation

/// The moment that the map and the sheets of the Waters are worked out for: now, or
/// 12:00 on a Picked day. It is the one place from which all they show takes its day,
/// and the words for it.
struct ShownMoment {
  /// The moment itself.
  let date: Date
  /// The day it lies in.
  let day: Day
  /// Whether it stands for a Picked day, and not for now.
  let isOfPickedDay: Bool

  init(now: Date) {
    date = now
    day = Day(of: now)
    isOfPickedDay = false
  }

  /// A Picked day shows as it is at 12:00.
  init(pickedDay: Day) {
    date = pickedDay.noon
    day = pickedDay
    isOfPickedDay = true
  }
}

// How the texts speak of it, in German.

extension ShownMoment {
  /// The Picked day, such as "Samstag, 3. Juli 2027", or none for now.
  var pickedDay: String? { isOfPickedDay ? day.start.germanWeekdayAndDay : nil }

  /// When something holds at the moment: "zurzeit" or "an diesem Tag".
  var adverb: String { isOfPickedDay ? "an diesem Tag" : "zurzeit" }

  /// When the Status of the moment holds: "zurzeit", or "tagsüber" on a Picked day,
  /// since a ban may hold in the nights beside it.
  var adverbOfStatus: String { isOfPickedDay ? "tagsüber" : "zurzeit" }

  /// Its day, or the night of it, such as "heute Nacht" or, for a Picked day, "am
  /// 15. Juni" or "in der Nacht zum 16. Juni".
  func dayInWords(atNight isAtNight: Bool) -> String {
    guard isOfPickedDay else { return isAtNight ? "heute Nacht" : "heute" }
    return isAtNight ? day.next.nightBefore : "am \(day.dayOfYear.text)"
  }

  /// What a later part of a day begins with, with its day where the turn alone does
  /// not say which one it is, and always after a Picked day.
  func beginning(of later: DayPart, after earlier: DayPart) -> String {
    later.beginning(withDay: isOfPickedDay || !later.isFirstOfItsTurn(after: earlier))
  }
}
