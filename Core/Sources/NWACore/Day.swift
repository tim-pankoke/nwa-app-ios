import Foundation

/// A day as the Rules count it: from midnight to midnight in Berlin, whatever
/// the phone's own time zone is.
struct Day {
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

  /// The day after it.
  var next: Day { Day(of: Calendar.berlin.date(byAdding: .day, value: 1, to: start)!) }

  /// The day before it.
  var previous: Day { Day(of: Calendar.berlin.date(byAdding: .day, value: -1, to: start)!) }
}
