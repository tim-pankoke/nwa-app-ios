import Foundation

/// A day as the Rules count it: from midnight to midnight in Berlin, whatever
/// the phone's own time zone is.
struct Day: Equatable, CustomStringConvertible {
  /// Its first moment.
  let start: Date
  let year: Int
  let dayOfYear: DayOfYear
  private(set) var weekday: Weekday

  /// The day the moment lies in.
  init(of moment: Date) {
    let parts = Calendar.berlin.dateComponents([.year, .month, .day, .weekday], from: moment)
    start = Calendar.berlin.startOfDay(for: moment)
    year = parts.year!
    dayOfYear = DayOfYear(month: parts.month!, day: parts.day!)
    weekday = Weekday.allCases[parts.weekday! - 1]
  }

  /// The day that a document writes as `2027-01-31`. It is none where the text is no
  /// day.
  init?(_ text: String) {
    guard let parts = text.wholeMatch(of: /(\d{4})-(\d\d)-(\d\d)/)?.output,
      let year = Int(parts.1), let month = Int(parts.2), let day = Int(parts.3)
    else { return nil }
    let date = DateComponents(calendar: .berlin, year: year, month: month, day: day)
    guard date.isValidDate, let moment = date.date else { return nil }
    self.init(of: moment)
  }

  /// The day as a document writes it, such as `2027-01-31`.
  var description: String { String(format: "%04d-", year) + dayOfYear.description }

  /// The first day of the year.
  init(firstOf year: Int) {
    self.init(of: DateComponents(calendar: .berlin, year: year, month: 1, day: 1).date!)
  }

  /// The day as if it fell on the weekday, to see what the Rules make of each one.
  func falling(on weekday: Weekday) -> Day {
    var day = self
    day.weekday = weekday
    return day
  }

  /// 12:00 on it, also where the clocks change in its night.
  var noon: Date {
    Calendar.berlin.date(bySettingHour: 12, minute: 0, second: 0, of: start)!
  }

  /// The day after it.
  var next: Day { Day(of: Calendar.berlin.date(byAdding: .day, value: 1, to: start)!) }

  /// The day before it.
  var previous: Day { Day(of: Calendar.berlin.date(byAdding: .day, value: -1, to: start)!) }
}
