import Foundation

/// A day as the Rules count it: from midnight to midnight in Berlin, whatever
/// the phone's own time zone is.
struct Day: Equatable {
  /// Its first moment.
  let start: Date
  let year: Int
  let dayOfYear: DayOfYear
  let weekday: Weekday

  /// The day the moment lies in.
  init(of moment: Date) {
    let parts = Calendar.berlin.dateComponents([.year, .month, .day, .weekday], from: moment)
    start = Calendar.berlin.startOfDay(for: moment)
    year = parts.year!
    dayOfYear = DayOfYear(month: parts.month!, day: parts.day!)
    weekday = Weekday.allCases[parts.weekday! - 1]
  }

  /// The first day of the year.
  init(firstOf year: Int) {
    self.init(of: DateComponents(calendar: .berlin, year: year, month: 1, day: 1).date!)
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
