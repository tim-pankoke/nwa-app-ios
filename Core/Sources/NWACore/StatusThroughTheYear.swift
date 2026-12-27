import Foundation

/// A part of a Season in which the Status depends on nothing but the weekday and the
/// night, in German.
struct StatusPeriod {
  /// Such as "15. Februar bis 15. März" or "Ganzjährig".
  let times: String
  /// Such as "frei, nachts gesperrt" or "dienstags gesperrt; sonst frei".
  let status: String
}

extension WaterAtMoment {
  /// The Status of the Water through its Season, or nothing where the app has no Rules
  /// for it at the moment.
  var statusThroughTheYear: [StatusPeriod] { statusThroughTheYear(of: parts) }

  /// The Status through the Season of each Part of the Stretch, in the order of its
  /// Banks.
  func statusThroughTheYear(at stretch: Stretch) -> [[StatusPeriod]] {
    parts.filter { $0.stretch == stretch }.map { statusThroughTheYear(of: [$0]) }
  }

  private func statusThroughTheYear(of parts: [WaterPart]) -> [StatusPeriod] {
    guard rules != nil else { return [] }
    // Without a Rule for some weekdays, each day of a week is like the others.
    let dependsOnWeekday = parts.contains { $0.rules.contains { !$0.weekdays.isEmpty } }
    let weekdays = dependsOnWeekday ? Weekday.fromMondayOn : [.monday]
    var periods: [(from: Day, to: Day, week: [String])] = []
    var day = Day(firstOf: season)
    while day.year == season {
      let week = weekdays.map { status(of: parts, on: day.falling(on: $0)) }
      if periods.last?.week == week {
        periods[periods.count - 1].to = day
      } else {
        periods.append((from: day, to: day, week: week))
      }
      day = day.next
    }
    return periods.map { from, to, week in
      let period = Period(from: from.dayOfYear, to: to.dayOfYear)
      return StatusPeriod(
        times: period.isTheWholeYear ? Period.allYear.capitalizedAtItsStart : period.text,
        status: Self.inWords(week))
    }
  }

  /// The Status on the day, with that at night where it is another one, such as "frei,
  /// nachts gesperrt". The night is the one before sunrise and after sunset: on one day,
  /// the same Rules hold in both.
  private func status(of parts: [WaterPart], on day: Day) -> String {
    let atNight = DayPart(of: day, from: .midnight, at: water.place)
    let names = [atNight.next, atNight].map {
      Finding(of: parts, in: $0, at: moment).status.name.lowercased()
    }
    return names[0] == names[1] ? names[0] : "\(names[0]), nachts \(names[1])"
  }

  /// What holds on the weekdays from Monday on, with those named on which something else
  /// holds than on most of them.
  private static func inWords(_ week: [String]) -> String {
    let weekdays = Dictionary(grouping: zip(Weekday.fromMondayOn, week), by: \.1)
      .mapValues { Set($0.map(\.0)) }
    let usual = week.max { weekdays[$0]!.count < weekdays[$1]!.count }!
    let others = week.enumerated().filter { index, status in
      status != usual && week.firstIndex(of: status) == index
    }
    .map { _, status in "\(weekdays[status]!.adverb(atNight: false)!) \(status)" }
    return others.isEmpty ? usual : (others + ["sonst \(usual)"]).joined(separator: "; ")
  }
}
