import Foundation

// When a Rule holds, in German.

extension Rule {
  /// All the times at which it holds, such as "Dienstags, 1. November bis
  /// 31. Dezember", or none where it holds all year.
  var times: String? {
    let times = (weekdays.isEmpty ? [] : [weekdays.adverb]) + periods.map(\.text)
    guard let first = times.first else { return nil }
    return ([first.prefix(1).uppercased() + first.dropFirst()] + times.dropFirst())
      .joined(separator: ", ")
  }

  /// When it holds on the day given, as part of a sentence, such as
  /// "dienstags vom 1. November bis 31. Dezember".
  func times(on day: Day) -> String {
    let period = periods.first { $0.contains(day.dayOfYear) }
    let times = [weekdays.isEmpty ? nil : weekdays.adverb, period?.adverb].compactMap(\.self)
    return times.isEmpty ? "das ganze Jahr" : times.joined(separator: " ")
  }
}

extension Period {
  /// The period, such as "1. Juni bis 30. Juni".
  fileprivate var text: String { from == to ? from.text : "\(from.text) bis \(to.text)" }

  /// The period as an adverb, such as "vom 1. Juni bis 30. Juni".
  fileprivate var adverb: String { "\(from == to ? "am" : "vom") \(text)" }
}

extension DayOfYear {
  /// The day in words, such as "15. Februar".
  var text: String { "\(day). \(Calendar.berlin.monthSymbols[month - 1])" }
}

extension Set<Weekday> {
  /// The weekdays from Monday on, such as "samstags und sonntags".
  var adverb: String {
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
