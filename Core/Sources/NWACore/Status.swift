import Foundation

/// What the app works out from the Rules for a Water at a moment.
public enum Status: Sendable {
  /// No fishing is allowed.
  case closed
  /// Fishing is allowed, but a Rule that holds for a part of the year limits
  /// rods or bait.
  case limited
  /// Neither holds: no ban, and no such limit.
  case open
  /// The app has no valid Rules: nobody has entered them, or the year has no
  /// Rule book.
  case unknown

  /// Its name, as the sheet and VoiceOver say it.
  var name: String {
    switch self {
    case .closed: "Gesperrt"
    case .limited: "Eingeschränkt"
    case .open: "Frei"
    case .unknown: "Status unbekannt"
    }
  }
}

/// The Status of a Water at a moment.
public struct StatusReport: Equatable, Sendable {
  public let status: Status
  /// Why, in one German sentence.
  public let reason: String
  /// The first later moment of the Season at which the Status is another one, or
  /// none where the Season has no such moment left.
  public let nextChange: NextChange?
}

/// A moment at which the Status of a Water turns into another one.
public struct NextChange: Equatable, Sendable {
  public enum Cause: Sendable {
    /// A Rule begins or ends on this date.
    case date
    /// A Rule holds on some weekdays only.
    case weekday
  }

  /// The first moment with the new Status.
  public let moment: Date
  /// The new Status.
  public let status: Status
  public let cause: Cause
  /// The new Status with the day it begins on, in one German sentence, which
  /// names a weekday as the cause.
  public let text: String
}

extension RuleBook {
  /// The Status of one of its Waters at the moment, or none for a Canal Water.
  /// It looks at no other day, unlike the report.
  func status(of water: Water, at moment: Date) -> Status? {
    guard water.kind.canHaveRules else { return nil }
    guard let rules = rules(of: water, at: moment) else { return .unknown }
    return Finding(of: rules, on: Day(of: moment)).status
  }

  /// The Status of one of its Waters at the moment, with its reason and its next
  /// change, or none for a Canal Water.
  public func statusReport(of water: Water, at moment: Date) -> StatusReport? {
    guard let status = status(of: water, at: moment) else { return nil }
    let day = Day(of: moment)
    guard let rules = rules(of: water, at: moment) else {
      let reason =
        day.year == season
        ? """
        Die Regeln dieses Gewässers sind in der App noch nicht eingetragen, \
        es gilt der Erlaubnisschein.
        """ : Self.noRules(for: day.year)
      return StatusReport(status: status, reason: reason, nextChange: nil)
    }
    let finding = Finding(of: rules, on: day)
    return StatusReport(
      status: status,
      reason: finding.reason(signsDecideToo: rules.contains { $0.isOnSite }),
      nextChange: NextChange(after: finding, of: rules))
  }

  /// The Water's own Rules that count at the moment, or none where nobody has
  /// entered them, and outside the Season.
  func rules(of water: Water, at moment: Date) -> [Rule]? {
    Day(of: moment).year == season ? water.rules : nil
  }

  /// What the app says on a day of a year without a Rule book.
  static func noRules(for year: Int) -> String {
    "Die App hat für \(year) keine Regeln, es gilt der Erlaubnisschein."
  }
}

extension NextChange {
  /// Looks through the days of the Season after the one of the finding, or is
  /// none where the Status stays the same on all of them.
  fileprivate init?(after finding: Finding, of rules: [Rule]) {
    var (before, after) = (finding, finding)
    repeat {
      before = after
      after = Finding(of: rules, on: before.day.next)
      guard after.day.year == finding.day.year else { return nil }
    } while after.status == before.status

    // The Rules of the stricter Status make the change: they begin or end.
    let begins = after.status == .closed || before.status == .open
    let stricter = begins ? after : before
    let isByWeekday = stricter.rules.allSatisfy { rule in
      rule.weekdays.contains(before.day.weekday) != rule.weekdays.contains(after.day.weekday)
    }
    var day = after.day.dayOfYear.text
    if isByWeekday {
      let weekdays = Set(stricter.rules.flatMap(\.weekdays)).adverb
      let because =
        switch (begins, stricter.status) {
        case (true, .closed): "\(weekdays) gilt ein Verbot"
        case (true, _): "\(weekdays) gilt eine Einschränkung"
        case (false, .closed): "das Verbot gilt \(weekdays)"
        case (false, _): "die Einschränkung gilt \(weekdays)"
        }
      day = "\(after.day.weekday.name), \(day), denn \(because)"
    }
    self.init(
      moment: after.day.start, status: after.status, cause: isByWeekday ? .weekday : .date,
      text: "\(after.status.name) ab \(day).")
  }
}

/// What the Rules of a Water make of a day.
private struct Finding {
  let day: Day
  let status: Status
  /// The Rules that decide the Status: none where it is open.
  let rules: [Rule]

  init(of rules: [Rule], on day: Day) {
    self.day = day
    let holding = rules.filter { !$0.isOnSite && $0.holds(on: day) }
    let bans = holding.filter { $0.kind == .ban }
    let limits = holding.filter { $0.kind == .rodsAndBait && !$0.holdsAllYear }
    (status, self.rules) =
      if !bans.isEmpty { (.closed, bans) } else { (limits.isEmpty ? .open : .limited, limits) }
  }

  /// Why the Status is what it is. Of several Rules it names the one that holds
  /// the longest from the day on.
  func reason(signsDecideToo: Bool) -> String {
    let longest = rules.max { $0.lastDay(from: day).start < $1.lastDay(from: day).start }
    guard let times = longest?.times(on: day) else {
      let open = "Zurzeit ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt"
      return open
        + (signsDecideToo ? ", es sei denn, ein Schild am Gewässer sagt etwas anderes." : ".")
    }
    return status == .closed
      ? "Angeln ist \(times) verboten." : "Ruten und Köder sind \(times) eingeschränkt."
  }
}

extension Rule {
  /// The last day of the Season up to which it holds without a break, from a
  /// day on which it holds.
  fileprivate func lastDay(from day: Day) -> Day {
    var last = day
    while last.next.year == day.year, holds(on: last.next) { last = last.next }
    return last
  }
}
