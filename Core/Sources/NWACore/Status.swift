import Foundation

/// What the app works out from the Rules for a Water, a Stretch or a Bank at a
/// moment.
public enum Status: Sendable {
  /// No fishing is allowed.
  case closed
  /// Fishing is allowed, but a Rule that holds for a part of the year limits
  /// rods or bait, or the Stretches and Banks of the Water differ.
  case limited
  /// Neither holds: no ban, and no such limit. A Stretch or a Bank closed all year
  /// does not count.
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

/// The Status of a Water, a Stretch or a Bank at a moment.
public struct StatusReport: Equatable, Sendable {
  public let status: Status
  /// Why, in one German sentence.
  public let reason: String
  /// On a Picked day the bans in the nights before and after it, each in one German
  /// sentence with its times. A ban that closes the day too is not among them, since
  /// the reason names it. Today has none, since its Status turns with the night.
  public let nightBans: [String]
  /// The first later moment of the Season at which the Status is another one, or
  /// none where the Season has no such moment left.
  public let nextChange: NextChange?
}

/// The Status of a Stretch, or of one Bank of it, at a moment.
public struct PartReport: Equatable, Sendable {
  public let stretch: Stretch
  /// None where the Rules of the Stretch tell no Banks apart.
  public let bank: Bank?
  public let report: StatusReport
}

/// A moment at which a Status turns into another one.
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
  let dayPart: DayPart
  /// The moment itself, with the words for its day.
  let moment: ShownMoment
  /// Whether what the Rule book says counts there at the moment: not outside its Season,
  /// and never at a Canal Water.
  let ruleBookCounts: Bool
  /// The Water's own Rules that count at the moment. They are none where the app
  /// has none: nobody has entered them, the day is outside the Season, or it is a
  /// Canal Water.
  let rules: [Rule]?
  /// The Parts that these Rules tell apart. Without them they are the Stretches, or
  /// the whole Water.
  let parts: [WaterPart]
  /// What these Rules make of the Water, and none without them.
  private let finding: Finding?
  /// The species with what holds for them there, also where nobody has entered the
  /// Water's Rules. They are none outside the Season and at a Canal Water.
  let species: [Species]?
  /// Says that a Predator Rule holds there on the day, or none where none does.
  let lureNotice: LureNotice?

  /// The Rule books are those there are, its own among them: the night at the turn of
  /// the year has the bans of two.
  fileprivate init(
    _ water: Water, of ruleBook: RuleBook, among ruleBooks: [RuleBook], at moment: ShownMoment
  ) {
    self.water = water
    season = ruleBook.season
    self.moment = moment
    let dayPart = DayPart(of: moment.date, at: water.place)
    self.dayPart = dayPart
    ruleBookCounts = water.kind.canHaveRules && dayPart.day.year == season
    rules = ruleBookCounts ? water.rules : nil
    let rulesBySeason = ruleBooks.compactMap { ruleBook in
      ruleBook.water(water.number)?.rules.map { (ruleBook.season, $0) }
    }
    parts = water.parts(
      in: season,
      with: rules == nil ? [:] : Dictionary(rulesBySeason, uniquingKeysWith: { first, _ in first }))
    finding = rules == nil ? nil : Finding(of: parts, in: dayPart, at: moment)
    species = ruleBookCounts ? ruleBook.fish?.species(in: water.state, replacedBy: water.fish) : nil
    let predatorRules = ruleBookCounts ? water.predatorRules ?? ruleBook.predatorRules : nil
    // It follows the reason for the Status, which speaks of the Water's own Rules.
    lureNotice = predatorRules?.lureNotice(on: dayPart.day, beginning: "Unabhängig davon")
  }

  var hasOnSiteRule: Bool { rules?.contains(where: \.isOnSite) ?? false }

  /// The Status, or none for a Canal Water. It looks at no later moment, unlike
  /// the report.
  var status: Status? { water.kind.canHaveRules ? finding?.status ?? .unknown : nil }

  /// The Status with its reason, on a Picked day the bans in the nights beside it, and
  /// its next change, or none for a Canal Water.
  public var statusReport: StatusReport? {
    guard let status else { return nil }
    guard let finding else {
      let year = dayPart.day.year
      let reason =
        year == season
        ? """
        Die Regeln dieses Gewässers sind in der App noch nicht eingetragen, \
        es gilt der Erlaubnisschein.
        """ : RuleBook.noRules(for: year)
      return StatusReport(status: status, reason: reason, nightBans: [], nextChange: nil)
    }
    return finding.report
  }

  /// Each Part with what the Rules make of it alone, and with nothing where the
  /// app has none.
  private var partFindings: [(part: WaterPart, finding: Finding?)] {
    parts.map { ($0, rules == nil ? nil : Finding(of: [$0], in: dayPart, at: moment)) }
  }

  /// Each Part with its Status, which looks at no later moment. A Canal Water has
  /// none.
  var partStatuses: [(part: WaterPart, status: Status?)] {
    partFindings.map { ($0, $1?.status ?? status) }
  }

  /// The Status of each Stretch, by its Banks where it has any, in the document's
  /// order. It is empty where the Water has no Stretches, or the app no Rules.
  public var partReports: [PartReport] {
    partFindings.compactMap { part, finding in
      guard let stretch = part.stretch, let finding else { return nil }
      return PartReport(stretch: stretch, bank: part.bank, report: finding.report)
    }
  }
}

extension RuleBook {
  /// Its Water with that number now, or none where it has no such Water.
  public func water(_ number: Int, at now: Date) -> WaterAtMoment? {
    water(number, at: ShownMoment(now: now), among: [self])
  }

  /// Its Water with that number at the moment, or none where it has no such
  /// Water. The Rule books are all those of the document.
  func water(
    _ number: Int, at moment: ShownMoment, among ruleBooks: [RuleBook]
  ) -> WaterAtMoment? {
    water(number).map { WaterAtMoment($0, of: self, among: ruleBooks, at: moment) }
  }

  /// All its Waters at the moment, in the document's order, for their pins and lines,
  /// which name no nights.
  func waters(at moment: ShownMoment) -> [WaterAtMoment] {
    waters.map { WaterAtMoment($0, of: self, among: [self], at: moment) }
  }

  fileprivate func water(_ number: Int) -> Water? { waters.first { $0.number == number } }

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
  init?(after finding: Finding) {
    var (before, after) = (finding, finding)
    repeat {
      before = after
      after = before.next
      guard after.dayPart.day.year == finding.dayPart.day.year else { return nil }
    } while after.status == before.status

    let turnInWords = finding.moment.beginning(of: after.dayPart, after: finding.dayPart)
    let (cause, beginning): (Cause, String) =
      switch after.dayPart.turn {
      case .sunrise: (.sunrise, turnInWords)
      case .sunset: (.sunset, turnInWords)
      case .midnight: Self.atMidnight(from: before, to: after)
      }
    self.init(
      moment: after.dayPart.start, status: after.status, cause: cause,
      text: "\(after.status.name) ab \(beginning).")
  }

  /// The cause of a change at midnight, and the day that begins there, with the
  /// weekdays or the night that explain it.
  private static func atMidnight(from before: Finding, to after: Finding) -> (Cause, String) {
    // The Rules of the stricter Status make the change: they begin or end. They do
    // so at each Part that changes, since a Water where one Part turns stricter
    // while another turns milder stays limited.
    let begins = after.status == .closed || before.status == .open
    let changed = zip(before.parts, after.parts).filter { $0.status != $1.status }
      .map { begins ? $1 : $0 }
    let deciding = changed.flatMap(\.deciding)
    let (dayBefore, day) = (before.dayPart.day, after.dayPart.day)
    let isByWeekday = deciding.allSatisfy { rule in
      rule.weekdays.contains(dayBefore.weekday) != rule.weekdays.contains(day.weekday)
    }
    let isAtNight = deciding.allSatisfy(\.isAtNight)
    let weekdays = isByWeekday ? Set(deciding.flatMap(\.weekdays)) : []
    let cause: Cause = isByWeekday ? .weekday : .date
    var text = day.dayOfYear.text
    if isByWeekday { text = "\(day.weekday.name), \(text)" }
    // Where a Rule at night ends with its period, the day says it all.
    guard isByWeekday || begins, let times = weekdays.adverb(atNight: isAtNight) else {
      return (cause, text)
    }
    let isBan = changed.allSatisfy { $0.status == .closed }
    let scope = changed.count < after.parts.count ? " an einem Teil" : ""
    let because =
      begins
      ? "\(times) gilt\(scope) \(isBan ? "ein Verbot" : "eine Einschränkung")"
      : "\(isBan ? "das Verbot" : "die Einschränkung")\(scope) gilt \(times)"
    return (cause, "\(text), denn \(because)")
  }
}
