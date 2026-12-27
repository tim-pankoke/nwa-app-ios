import Foundation

/// A part of a Season in which the Status depends on nothing but the weekday and the
/// night.
struct StatusPeriod {
  /// The Status on a day.
  struct OnADay: Hashable {
    /// From sunrise to sunset.
    let byDay: Status
    /// Before sunrise and after sunset: on one day, the same Rules hold in both.
    let atNight: Status
  }

  let period: Period
  /// What holds on each of the seven weekdays, from Monday on.
  let week: [OnADay]
}

extension WaterAtMoment {
  /// The Status of the Water through its Season, or nothing where the app has no Rules
  /// for it at the moment.
  var statusThroughTheYear: [StatusPeriod] { statusThroughTheYear(of: parts) }

  /// The Status through the Season of a Bank, or of the Stretch as one, as the sheet of the
  /// Water lists it.
  func statusThroughTheYear(
    of part: WaterSheet.ListedPart, at stretch: WaterSheet.ListedStretch
  ) -> [StatusPeriod] {
    statusThroughTheYear(
      of: parts.filter { $0.stretch?.name == stretch.name && $0.bank?.title == part.bank })
  }

  private func statusThroughTheYear(of parts: [WaterPart]) -> [StatusPeriod] {
    guard rules != nil else { return [] }
    // Without a Rule for some weekdays, each day of a week is like the others.
    let dependsOnWeekday = parts.contains { $0.rules.contains { !$0.weekdays.isEmpty } }
    var periods: [(from: Day, to: Day, week: [StatusPeriod.OnADay])] = []
    var day = Day(firstOf: season)
    while day.year == season {
      let week =
        dependsOnWeekday
        ? Weekday.fromMondayOn.map { status(of: parts, on: Day(day, asIfOn: $0)) }
        : Array(repeating: status(of: parts, on: day), count: Weekday.fromMondayOn.count)
      if periods.last?.week == week {
        periods[periods.count - 1].to = day
      } else {
        periods.append((from: day, to: day, week: week))
      }
      day = day.next
    }
    return periods.map { from, to, week in
      StatusPeriod(period: Period(from: from.dayOfYear, to: to.dayOfYear), week: week)
    }
  }

  private func status(of parts: [WaterPart], on day: Day) -> StatusPeriod.OnADay {
    let atNight = DayPart(of: day, from: .midnight, at: water.place)
    func status(in dayPart: DayPart) -> Status {
      Finding(of: parts, in: dayPart, at: moment).status
    }
    return StatusPeriod.OnADay(byDay: status(in: atNight.next), atNight: status(in: atNight))
  }
}

extension Day {
  /// The day as if it fell on the weekday, to see what the Rules make of each one. It is
  /// for this file alone, since its weekday is not that of its date.
  fileprivate init(_ day: Day, asIfOn weekday: Weekday) {
    start = day.start
    year = day.year
    dayOfYear = day.dayOfYear
    self.weekday = weekday
  }
}

// The periods in German.

extension StatusPeriod {
  /// Such as "15. Februar bis 15. März" or "Ganzjährig".
  var times: String {
    period.isTheWholeYear ? Period.allYear.capitalizedAtItsStart : period.text
  }

  /// What holds on most weekdays, behind those named on which something else does, such as
  /// "frei, nachts gesperrt" or "dienstags gesperrt; sonst frei".
  var statusInWords: String {
    let weekdays = Dictionary(grouping: zip(Weekday.fromMondayOn, week), by: \.1)
      .mapValues { Set($0.map(\.0)) }
    let usual = week.max { weekdays[$0]!.count < weekdays[$1]!.count }!
    let others = week.enumerated().filter { index, status in
      status != usual && week.firstIndex(of: status) == index
    }
    .map { _, status in "\(weekdays[status]!.adverb(atNight: false)!) \(status.inWords)" }
    return others.isEmpty
      ? usual.inWords : (others + ["sonst \(usual.inWords)"]).joined(separator: "; ")
  }
}

extension StatusPeriod.OnADay {
  /// The Status by day, with that at night where it is another one, such as "frei, nachts
  /// gesperrt".
  fileprivate var inWords: String {
    let (byDay, atNight) = (byDay.name.lowercased(), atNight.name.lowercased())
    return byDay == atNight ? byDay : "\(byDay), nachts \(atNight)"
  }
}
