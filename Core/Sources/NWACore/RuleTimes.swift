import Foundation

// When a Rule or a Closed season holds, in German.

extension Rule {
  /// All the times at which it holds, such as "Dienstags, 1. November bis
  /// 31. Dezember" or "Nachts, 1. Mai bis 30. Juni", or none where it holds all
  /// year, by day and at night.
  var times: String? {
    let times = [weekdays.adverb(atNight: isAtNight)].compactMap(\.self) + periods.map(\.text)
    return times.isEmpty ? nil : times.joined(separator: ", ").capitalizedAtItsStart
  }

  /// When it holds on the day given, as part of a sentence, such as
  /// "dienstags vom 1. November bis 31. Dezember".
  func times(on day: Day) -> String {
    let times = [weekdays.adverb(atNight: isAtNight), period(on: day)?.adverb].compactMap(\.self)
    return times.isEmpty ? "das ganze Jahr" : times.joined(separator: " ")
  }

  /// Until when it holds from the day given on, such as "bis 15. Mai" or
  /// "ganzjährig".
  func endInWords(on day: Day) -> String { period(on: day)?.endInWords ?? Period.allYear }

  /// The one of its periods that the day lies in, if any.
  private func period(on day: Day) -> Period? {
    periods.first { $0.contains(day.dayOfYear) }
  }

  /// From when to when a Rule that holds at night only does so in the night of
  /// the part of a day, or by day in the coming one, such as "von
  /// Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr". It has to hold
  /// on that day. In the first and the last night of its times or of the Season,
  /// it begins or ends at midnight.
  func timesTonight(in dayPart: DayPart) -> String {
    let night = dayPart.isNight ? dayPart : dayPart.next
    let untilMidnight = night.turn == .sunset ? night : night.previous
    let holdsBeforeMidnight =
      untilMidnight.day.year == dayPart.day.year && holds(in: untilMidnight)
    let first = holdsBeforeMidnight ? untilMidnight : untilMidnight.next
    return DayPart.times(from: first, until: end(from: first))
  }
}

extension String {
  /// The text with a capital at its start, as a line of its own begins.
  var capitalizedAtItsStart: String { prefix(1).uppercased() + dropFirst() }
}

extension DayPart {
  /// What it begins with, such as "Sonnenuntergang um 21:52 Uhr", or with its
  /// day "Sonnenuntergang am 15. Juni um 21:52 Uhr".
  func beginning(withDay: Bool = false) -> String {
    let time = "\(withDay ? " am \(day.dayOfYear.text)" : "") um \(start.germanTime) Uhr"
    return switch turn {
    case .midnight: "Mitternacht"
    case .sunrise: "Sonnenaufgang\(time)"
    case .sunset: "Sonnenuntergang\(time)"
    }
  }

  /// The times in a night from what the first part of a day begins with to what the
  /// last one does, such as "von Sonnenuntergang um 21:52 Uhr bis Mitternacht". They
  /// are open to the side where one is missing, such as "ab Mitternacht".
  static func times(from first: DayPart?, until end: DayPart?) -> String {
    switch (first?.beginning(), end?.beginning()) {
    case (let first?, let end?): "von \(first) bis \(end)"
    case (let first?, nil): "ab \(first)"
    case (nil, let end?): "bis \(end)"
    case (nil, nil): "durchgehend"
    }
  }
}

extension Day {
  /// The night that ends on it, such as "in der Nacht zum 16. Juni".
  var nightBefore: String { "in der Nacht zum \(dayOfYear.text)" }
}

extension Period {
  /// The period, such as "1. Juni bis 30. Juni".
  fileprivate var text: String { from == to ? from.text : "\(from.text) bis \(to.text)" }

  /// The period as an adverb, such as "vom 1. Juni bis 30. Juni".
  fileprivate var adverb: String { "\(from == to ? "am" : "vom") \(text)" }

  /// Its end, such as "bis 15. Mai", or "ganzjährig" where it has none.
  var endInWords: String { isTheWholeYear ? Self.allYear : "bis \(to.text)" }

  fileprivate static let allYear = "ganzjährig"
}

extension DayOfYear {
  /// The day in words, such as "15. Februar".
  var text: String { "\(day). \(Calendar.berlin.monthSymbols[month - 1])" }
}

extension Set<Weekday> {
  /// The weekdays from Monday on, or the night, or both, such as "samstags und
  /// sonntags", "nachts" or "dienstags nachts". It is none for no weekday by day.
  func adverb(atNight: Bool) -> String? {
    let adverbs = (isEmpty ? [] : [adverb]) + (atNight ? ["nachts"] : [])
    return adverbs.isEmpty ? nil : adverbs.joined(separator: " ")
  }

  /// The weekdays from Monday on, such as "samstags und sonntags".
  private var adverb: String {
    (Weekday.allCases.dropFirst() + [.sunday]).filter(contains).map(\.adverb)
      .formatted(.list(type: .and).locale(.german))
  }
}

extension Weekday {
  /// Its name, such as "Dienstag".
  var name: String { Calendar.berlin.weekdaySymbols[Self.allCases.firstIndex(of: self)!] }

  /// Such as "dienstags".
  fileprivate var adverb: String { name.lowercased() + "s" }
}
