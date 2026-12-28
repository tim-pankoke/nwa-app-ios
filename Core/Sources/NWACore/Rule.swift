import Foundation

/// One statement of what is allowed, forbidden or needed at a Water, or at some
/// of its Stretches or Banks, in the app's own words.
public struct Rule: Decodable, Equatable, Sendable {
  /// What it says, in German. When it holds is in its periods, its weekdays and
  /// the night, and never worked out from the text.
  public let text: String
  public let kind: RuleKind
  /// The parts of the year in which it holds, or none where it holds all year.
  public let periods: [Period]
  /// The weekdays on which it holds within its periods, or none where it holds
  /// on each.
  public let weekdays: Set<Weekday>
  /// Whether it holds from sunset to sunrise only, within its periods and on its
  /// weekdays, whose days end at midnight as ever.
  public let isAtNight: Bool
  /// Whether it is an On-site Rule: a sign or a person at the Water decides.
  public let isOnSite: Bool
  /// The names of the Stretches it holds for, or none where it holds for each.
  public let stretches: Set<String>
  /// The Banks of these Stretches it holds for, or none where it holds for each.
  public let banks: Set<Bank>
  /// Where the Rule comes from, over HTTPS.
  public let source: URL
  /// Where the sources disagree, or one leaves open what it means: how, and which
  /// source or reading the Rule follows.
  public let note: String?
  /// Whether it holds on every day of the year, or in every night, also where its
  /// periods or its weekdays spell that out.
  let holdsAllYear: Bool

  public init(from decoder: any Decoder) throws {
    let content = try decoder.container(keyedBy: CodingKeys.self)
    text = try content.decode(String.self, forKey: .text)
    kind = try content.decode(RuleKind.self, forKey: .kind)
    periods = try content.decodeIfPresent([Period].self, forKey: .periods) ?? []
    weekdays = try content.decodeIfPresent(Set<Weekday>.self, forKey: .weekdays) ?? []
    isAtNight = try content.decodeIfPresent(Bool.self, forKey: .atNight) ?? false
    isOnSite = try content.decodeIfPresent(Bool.self, forKey: .onSite) ?? false
    stretches = try content.decodeIfPresent(Set<String>.self, forKey: .stretches) ?? []
    banks = try content.decodeIfPresent(Set<Bank>.self, forKey: .banks) ?? []
    source = try content.decodeWebAddress(forKey: .source)
    note = try content.decodeIfPresent(String.self, forKey: .note)
    // Worked out once, since the Status asks for it on each day of a Season.
    holdsAllYear = weekdays.areTheWholeWeek && (periods.isEmpty || periods.makeUpTheYear)
  }

  private enum CodingKeys: CodingKey {
    case text, kind, periods, weekdays, atNight, onSite, stretches, banks, source, note
  }
}

extension Rule {
  /// Whether it holds for some Stretches or Banks, and not for the whole Water.
  var isOfAPart: Bool { !stretches.isEmpty || !banks.isEmpty }

  /// Whether it holds at the Stretch, or at one Bank of it.
  func holds(at stretch: Stretch) -> Bool {
    stretches.isEmpty || stretches.contains(stretch.name)
  }

  /// Whether it holds at the Stretch on that Bank, or at all of it where none is
  /// given.
  func holds(at stretch: Stretch, on bank: Bank?) -> Bool {
    holds(at: stretch) && (banks.isEmpty || bank.map(banks.contains) ?? false)
  }

  /// Whether its times say that it holds on the day, or in the night of it. An
  /// On-site Rule never does, since no date decides whether it holds.
  func holds(on day: Day) -> Bool {
    !isOnSite
      && (periods.isEmpty || periods.contains { $0.contains(day.dayOfYear) })
      && (weekdays.isEmpty || weekdays.contains(day.weekday))
  }

  /// Whether its times say that it holds in the part of a day.
  func holds(in dayPart: DayPart) -> Bool {
    holds(on: dayPart.day) && (!isAtNight || dayPart.isNight)
  }

  /// The first part of a day in which it no longer holds, counted from one in
  /// which it holds, or the one that begins after the Season.
  func end(from dayPart: DayPart) -> DayPart {
    var next = dayPart.next
    while next.day.year == dayPart.day.year, holds(in: next) { next = next.next }
    return next
  }
}

/// What a Rule is about.
public enum RuleKind: String, Decodable, Sendable {
  /// It forbids fishing.
  case ban
  /// It limits the rods or the bait, or forbids some of them.
  case rodsAndBait = "rods-and-bait"
  case boats
  /// The way to the Water: driving, parking and walking there, and the key for
  /// it.
  case access
  case other
}

/// A part of every year, from the first minute of its first day to the last
/// minute of its last one. It runs over the turn of the year where its last day
/// comes before its first.
public struct Period: Decodable, Equatable, Sendable {
  public let from: DayOfYear
  public let to: DayOfYear

  func contains(_ day: DayOfYear) -> Bool {
    from <= to ? (from...to).contains(day) : day >= from || day <= to
  }

  /// Whether each day of the year lies in it.
  var isTheWholeYear: Bool { DayOfYear.inEveryYear.allSatisfy(contains) }
}

extension [Period] {
  /// Whether each day of the year lies in one of them.
  var makeUpTheYear: Bool {
    DayOfYear.inEveryYear.allSatisfy { day in contains { $0.contains(day) } }
  }
}

/// A day of the year, such as 15 February, which a document writes as `02-15`.
public struct DayOfYear: Decodable, Comparable, Sendable, CustomStringConvertible {
  public let month: Int
  public let day: Int

  /// The 365 days that every year has: all but 29 February.
  static let inEveryYear = (1...12).flatMap { month in
    (1...31).map { DayOfYear(month: month, day: $0) }.filter { $0.exists(in: 2027) }
  }

  init(month: Int, day: Int) {
    self.month = month
    self.day = day
  }

  public var description: String { String(format: "%02d-%02d", month, day) }

  public init(from decoder: any Decoder) throws {
    let content = try decoder.singleValueContainer()
    let text = try content.decode(String.self)
    guard let parts = text.wholeMatch(of: /(\d\d)-(\d\d)/)?.output,
      let month = Int(parts.1), let day = Int(parts.2)
    else {
      throw DecodingError.dataCorruptedError(
        in: content, debugDescription: "\(text) is no day such as 02-15")
    }
    self.init(month: month, day: day)
    // 2028 has a 29 February.
    guard exists(in: 2028) else {
      throw DecodingError.dataCorruptedError(
        in: content, debugDescription: "\(text) is in no year")
    }
  }

  public static func < (one: DayOfYear, other: DayOfYear) -> Bool {
    (one.month, one.day) < (other.month, other.day)
  }

  /// Whether the year has the day: 29 February is not in each.
  func exists(in year: Int) -> Bool {
    DateComponents(calendar: .berlin, year: year, month: month, day: day).isValidDate
  }
}

/// A day of the week, in the order in which `Calendar` counts them.
public enum Weekday: String, Decodable, CaseIterable, Sendable {
  case sunday, monday, tuesday, wednesday, thursday, friday, saturday

  /// In the order of a German week.
  static let fromMondayOn = allCases.dropFirst() + [.sunday]
}

extension Set<Weekday> {
  /// Whether a Rule with these weekdays holds on each one, as one without any does.
  var areTheWholeWeek: Bool { isEmpty || count == Weekday.allCases.count }
}
