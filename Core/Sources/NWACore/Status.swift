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
    /// A Rule holds at night only.
    case sunset, sunrise
  }

  /// The first moment with the new Status.
  public let moment: Date
  /// The new Status.
  public let status: Status
  public let cause: Cause
  /// The new Status with the day or the time it begins at, in one German
  /// sentence, which names a weekday, the night, sunset or sunrise as the cause.
  public let text: String
}

/// One of a Rule book's Waters at a moment, with what its Rules make of it.
/// Its pin and its sheet are made of it alone, so that both say the same.
public struct WaterAtMoment: Sendable {
  let water: Water
  /// The Season of the Rule book.
  let season: Int
  /// The part of the day at the Water's place that the moment lies in.
  let part: DayPart
  /// None where the app has no Rules for the Water at the moment: nobody has
  /// entered them, the day is outside the Season, or it is a Canal Water.
  private let finding: Finding?
  /// The species with what holds for them there, also where nobody has entered the
  /// Water's Rules. They are none outside the Season and at a Canal Water.
  let species: [Species]?
  /// Says that a Predator Rule holds there on the day, or none where none does.
  let lureNotice: LureNotice?

  fileprivate init(_ water: Water, of ruleBook: RuleBook, at moment: Date) {
    self.water = water
    season = ruleBook.season
    let part = DayPart(of: moment, at: water.place)
    self.part = part
    // Whether the Rule book has a say there at the moment.
    let counts = water.kind.canHaveRules && part.day.year == season
    let rules = counts ? water.rules : nil
    finding = rules.map { Finding(of: $0, in: part) }
    species = counts ? ruleBook.fish?.species(in: water.state, replacedBy: water.fish) : nil
    let predatorRules = counts ? water.predatorRules ?? ruleBook.predatorRules : nil
    // It follows the reason for the Status, which speaks of the Water's own Rules.
    lureNotice = predatorRules?.lureNotice(on: part.day, beginning: "Unabhängig davon")
  }

  /// The Water's own Rules that count at the moment, or none where the app has
  /// none.
  var rules: [Rule]? { finding?.rules }

  var hasOnSiteRule: Bool { finding?.hasOnSiteRule ?? false }

  /// The Status, or none for a Canal Water. It looks at no later moment, unlike
  /// the report.
  var status: Status? { water.kind.canHaveRules ? finding?.status ?? .unknown : nil }

  /// The Status with its reason and its next change, or none for a Canal Water.
  public var statusReport: StatusReport? {
    guard let status else { return nil }
    guard let finding else {
      let year = part.day.year
      let reason =
        year == season
        ? """
        Die Regeln dieses Gewässers sind in der App noch nicht eingetragen, \
        es gilt der Erlaubnisschein.
        """ : RuleBook.noRules(for: year)
      return StatusReport(status: status, reason: reason, nextChange: nil)
    }
    return StatusReport(
      status: status, reason: finding.reason, nextChange: NextChange(after: finding))
  }
}

extension RuleBook {
  /// Its Water with that number at the moment, or none where it has no such
  /// Water.
  public func water(_ number: Int, at moment: Date) -> WaterAtMoment? {
    waters.first { $0.number == number }
      .map { WaterAtMoment($0, of: self, at: moment) }
  }

  /// All its Waters at the moment, in the document's order.
  func waters(at moment: Date) -> [WaterAtMoment] {
    waters.map { WaterAtMoment($0, of: self, at: moment) }
  }

  /// The first later moment at which a Water may have another Status or another
  /// sheet: the next midnight in Berlin or, at a Water with a Rule that holds at
  /// night only, the next sunrise or sunset.
  func nextTurn(after moment: Date) -> Date {
    waters.filter { $0.rules?.contains(where: \.isAtNight) ?? false }
      .map { DayPart(of: moment, at: $0.place).next.start }
      .reduce(Day(of: moment).next.start, min)
  }

  /// What the app says on a day of a year without a Rule book.
  static func noRules(for year: Int) -> String {
    "Die App hat für \(year) keine Regeln, es gilt der Erlaubnisschein."
  }
}

extension NextChange {
  /// Looks through the parts of the days of the Season after the one of the
  /// finding, or is none where the Status stays the same in all of them.
  fileprivate init?(after finding: Finding) {
    var (before, after) = (finding, finding)
    repeat {
      before = after
      after = Finding(of: finding.rules, in: before.part.next)
      guard after.part.day.year == finding.part.day.year else { return nil }
    } while after.status == before.status

    let needsDay = !after.part.isFirstOfItsTurn(after: finding.part)
    let turnInWords = after.part.beginning(withDay: needsDay)
    let (cause, beginning): (Cause, String) =
      switch after.part.turn {
      case .sunrise: (.sunrise, turnInWords)
      case .sunset: (.sunset, turnInWords)
      case .midnight: Self.atMidnight(from: before, to: after)
      }
    self.init(
      moment: after.part.start, status: after.status, cause: cause,
      text: "\(after.status.name) ab \(beginning).")
  }

  /// The cause of a change at midnight, and the day that begins there, with the
  /// weekdays or the night that explain it.
  private static func atMidnight(from before: Finding, to after: Finding) -> (Cause, String) {
    // The Rules of the stricter Status make the change: they begin or end.
    let begins = after.status == .closed || before.status == .open
    let stricter = begins ? after : before
    let (dayBefore, day) = (before.part.day, after.part.day)
    let isByWeekday = stricter.deciding.allSatisfy { rule in
      rule.weekdays.contains(dayBefore.weekday) != rule.weekdays.contains(day.weekday)
    }
    let isAtNight = stricter.deciding.allSatisfy(\.isAtNight)
    let weekdays = isByWeekday ? Set(stricter.deciding.flatMap(\.weekdays)) : []
    let cause: Cause = isByWeekday ? .weekday : .date
    var text = day.dayOfYear.text
    if isByWeekday { text = "\(day.weekday.name), \(text)" }
    // Where a Rule at night ends with its period, the day says it all.
    guard isByWeekday || begins, let times = weekdays.adverb(atNight: isAtNight) else {
      return (cause, text)
    }
    let because =
      switch (begins, stricter.status) {
      case (true, .closed): "\(times) gilt ein Verbot"
      case (true, _): "\(times) gilt eine Einschränkung"
      case (false, .closed): "das Verbot gilt \(times)"
      case (false, _): "die Einschränkung gilt \(times)"
      }
    return (cause, "\(text), denn \(because)")
  }
}

/// What the Rules of a Water make of a part of a day.
private struct Finding {
  /// All of the Water's own Rules.
  let rules: [Rule]
  let part: DayPart
  let status: Status
  /// The Rules that decide the Status: none where it is open.
  let deciding: [Rule]

  init(of rules: [Rule], in part: DayPart) {
    self.rules = rules
    self.part = part
    let holding = rules.filter { $0.holds(in: part) }
    let bans = holding.filter { $0.kind == .ban }
    let limits = holding.filter { $0.kind == .rodsAndBait && !$0.holdsAllYear }
    (status, deciding) =
      if !bans.isEmpty { (.closed, bans) } else { (limits.isEmpty ? .open : .limited, limits) }
  }

  var hasOnSiteRule: Bool { rules.contains { $0.isOnSite } }

  /// Why the Status is what it is. Of several Rules it names the one that holds
  /// the longest from the part on, and of one at night the times of that night.
  var reason: String {
    let lastToEnd = deciding.max { $0.end(from: part).start < $1.end(from: part).start }
    guard let rule = lastToEnd else {
      let open = "Zurzeit ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt"
      return open
        + (hasOnSiteRule ? ", es sei denn, ein Schild am Gewässer sagt etwas anderes." : ".")
    }
    let times = rule.times(on: part.day)
    let tonight = rule.isAtNight ? ", heute Nacht \(rule.timesTonight(in: part))" : ""
    return status == .closed
      ? "Angeln ist \(times) verboten\(tonight)."
      : "Ruten und Köder sind \(times) eingeschränkt\(tonight)."
  }
}
