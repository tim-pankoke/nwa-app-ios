import Foundation
import NWACore
import Testing

@Suite("The Status of a Water")
struct StatusTests {
  // MARK: Which Rules make it

  @Test(
    "a ban closes the Water from the first minute of its first day to the last of its last one",
    arguments: [
      ("2027-02-14T23:59:59+01:00", Status.open), ("2027-02-15T00:00:00+01:00", .closed),
      ("2027-03-15T23:59:59+01:00", .closed), ("2027-03-16T00:00:00+01:00", .open),
    ])
  func aBanClosesTheWater(moment: String, status: Status) throws {
    let ban = InventedRuleBook.rule("ban", periods: [("02-15", "03-15")])

    #expect(try report(for: [ban], at: moment).status == status)
  }

  @Test(
    "a Rule on rods and bait that holds for a part of the year limits it",
    arguments: [
      ("2027-03-15T23:59:59+01:00", Status.open), ("2027-03-16T00:00:00+01:00", .limited),
      ("2027-05-15T23:59:59+02:00", .limited), ("2027-05-16T00:00:00+02:00", .open),
    ])
  func aRuleOnRodsAndBaitLimitsIt(moment: String, status: Status) throws {
    let limit = InventedRuleBook.rule("rods-and-bait", periods: [("03-16", "05-15")])

    #expect(try report(for: [limit], at: moment).status == status)
  }

  @Test func aBanCountsMoreThanALimit() throws {
    let rules = [
      InventedRuleBook.rule("rods-and-bait", periods: [("06-01", "06-30")]),
      InventedRuleBook.rule("ban", periods: [("06-15", "06-15")]),
    ]

    #expect(try report(for: rules, at: "2027-06-14T12:00:00+02:00").status == .limited)
    #expect(try report(for: rules, at: "2027-06-15T12:00:00+02:00").status == .closed)
    #expect(try report(for: rules, at: "2027-06-16T12:00:00+02:00").status == .limited)
  }

  @Test func aBanAllYearClosesIt() throws {
    #expect(
      try report(for: [InventedRuleBook.rule("ban")], at: "2027-06-15T12:00:00+02:00").status
        == .closed)
  }

  @Test func aWaterWithoutRulesOfItsOwnIsOpen() throws {
    #expect(try report(for: [], at: "2027-06-15T12:00:00+02:00").status == .open)
  }

  /// Neither do two periods that make up the year, nor each day of the week.
  @Test(
    arguments: [
      nil, [("01-01", "12-31")], [("03-16", "03-15")], [("07-01", "12-31"), ("01-01", "06-30")],
    ] as [[(String, String)]?])
  func aLimitAllYearChangesNothing(periods: [(String, String)]?) throws {
    let week = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]

    for weekdays in [nil, week] {
      let limit = InventedRuleBook.rule("rods-and-bait", periods: periods, weekdays: weekdays)
      #expect(try report(for: [limit], at: "2027-06-15T12:00:00+02:00").status == .open)
    }
  }

  @Test func aLimitForAllButADayOfTheYearCounts() throws {
    let limit = InventedRuleBook.rule("rods-and-bait", periods: [("01-01", "12-30")])

    #expect(try report(for: [limit], at: "2027-12-30T12:00:00+01:00").status == .limited)
    #expect(try report(for: [limit], at: "2027-12-31T12:00:00+01:00").status == .open)
  }

  @Test(arguments: ["boats", "access", "other"])
  func aRuleOnAnythingElseChangesNothing(kind: String) throws {
    let rule = InventedRuleBook.rule(kind, periods: [("06-01", "06-30")])

    #expect(try report(for: [rule], at: "2027-06-15T12:00:00+02:00").status == .open)
  }

  @Test(arguments: ["ban", "rods-and-bait"])
  func anOnSiteRuleChangesNothing(kind: String) throws {
    let rules = [
      InventedRuleBook.rule(kind, periods: [("06-01", "06-30")], onSite: true),
      InventedRuleBook.rule(kind, onSite: true),
    ]

    #expect(try report(for: rules, at: "2027-06-15T12:00:00+02:00").status == .open)
  }

  // MARK: Unknown

  @Test func aWaterWhoseRulesNobodyHasEnteredIsUnknown() throws {
    let report = try report(for: nil, at: "2027-06-15T12:00:00+02:00")

    #expect(report.status == .unknown)
  }

  /// The year ends at midnight in Berlin.
  @Test(arguments: [
    ("2026-12-31T23:59:59+01:00", Status.unknown), ("2027-01-01T00:00:00+01:00", .closed),
    ("2027-12-31T23:59:59+01:00", .closed), ("2028-01-01T00:00:00+01:00", .unknown),
  ])
  func outsideTheSeasonOfTheRuleBookItIsUnknown(moment: String, status: Status) throws {
    let report = try report(for: [InventedRuleBook.rule("ban")], at: moment)

    #expect(report.status == status)
  }

  @Test func aCanalWaterHasNone() throws {
    let water = InventedRuleBook.water(300, kind: "canal")
    let ruleBook = try InventedRuleBook.ruleBook(of: [water])
    let noon = try Date("2027-06-15T12:00:00+02:00", strategy: .iso8601)

    #expect(try #require(ruleBook.water(300, at: noon)).statusReport == nil)
  }

  // MARK: Dates

  @Test(
    "a period may run over the turn of the year",
    arguments: [
      ("2027-01-01T00:00:00+01:00", Status.closed), ("2027-03-15T23:59:59+01:00", .closed),
      ("2027-03-16T00:00:00+01:00", .open), ("2027-10-14T23:59:59+02:00", .open),
      ("2027-10-15T00:00:00+02:00", .closed), ("2027-12-31T23:59:59+01:00", .closed),
    ])
  func aPeriodMayRunOverTheTurnOfTheYear(moment: String, status: Status) throws {
    let ban = InventedRuleBook.rule("ban", periods: [("10-15", "03-15")])

    #expect(try report(for: [ban], at: moment).status == status)
  }

  /// In 2027 they change on 28 March, which has 23 hours, and on 31 October,
  /// which has 25.
  @Test(
    "a period that begins or ends when the clocks change",
    arguments: [
      ("03-28", "2027-03-27T22:59:59Z", Status.open), ("03-28", "2027-03-27T23:00:00Z", .closed),
      ("03-28", "2027-03-28T21:59:59Z", .closed), ("03-28", "2027-03-28T22:00:00Z", .open),
      ("10-31", "2027-10-30T21:59:59Z", .open), ("10-31", "2027-10-30T22:00:00Z", .closed),
      ("10-31", "2027-10-31T22:59:59Z", .closed), ("10-31", "2027-10-31T23:00:00Z", .open),
    ])
  func aPeriodOnTheDayTheClocksChange(day: String, moment: String, status: Status) throws {
    let ban = InventedRuleBook.rule("ban", periods: [(day, day)])

    #expect(try report(for: [ban], at: moment).status == status)
  }

  /// 2 November 2027 is a Tuesday, as are 26 October and 28 December.
  @Test(
    "a ban on one weekday in some months only",
    arguments: [
      ("2027-10-26T12:00:00+02:00", Status.open),
      ("2027-11-01T23:59:59+01:00", .open), ("2027-11-02T00:00:00+01:00", .closed),
      ("2027-11-02T23:59:59+01:00", .closed), ("2027-11-03T00:00:00+01:00", .open),
      ("2027-12-28T12:00:00+01:00", .closed), ("2027-12-29T12:00:00+01:00", .open),
    ])
  func aBanOnOneWeekdayInSomeMonths(moment: String, status: Status) throws {
    let ban = InventedRuleBook.rule(
      "ban", periods: [("11-01", "12-31")], weekdays: ["tuesday"])

    #expect(try report(for: [ban], at: moment).status == status)
  }

  /// 6 June 2027 is a Sunday.
  @Test func aWeekdayWithoutAPeriodCountsAllYearAndLimitsToo() throws {
    let limit = InventedRuleBook.rule("rods-and-bait", weekdays: ["sunday"])

    #expect(try report(for: [limit], at: "2027-06-05T12:00:00+02:00").status == .open)
    #expect(try report(for: [limit], at: "2027-06-06T12:00:00+02:00").status == .limited)
  }

  /// The Rules count in Berlin's time zone. The test runs in a process of its
  /// own, since the time zone holds for the whole process.
  @Test func aPhoneInAnotherTimeZoneGetsTheSameAnswer() async {
    await #expect(processExitsWith: .success) {
      setenv("TZ", "Pacific/Auckland", 1)
      NSTimeZone.resetSystemTimeZone()
      try #require(TimeZone.current.identifier == "Pacific/Auckland")
      let ban = InventedRuleBook.rule("ban", periods: [("02-15", "03-15")])

      for (moment, status) in [
        ("2027-02-14T22:59:59Z", Status.open), ("2027-02-14T23:00:00Z", .closed),
        ("2027-03-15T22:59:59Z", .closed), ("2027-03-15T23:00:00Z", .open),
      ] {
        #expect(try StatusTests().report(for: [ban], at: moment).status == status)
      }
    }
  }

  // MARK: The reason

  @Test(
    "a ban is the reason, with the time for which it holds",
    arguments: [
      (nil, nil, "Angeln ist das ganze Jahr verboten."),
      ([("06-01", "06-30")], nil, "Angeln ist vom 1. Juni bis 30. Juni verboten."),
      ([("10-15", "06-15")], nil, "Angeln ist vom 15. Oktober bis 15. Juni verboten."),
      ([("06-15", "06-15")], nil, "Angeln ist am 15. Juni verboten."),
      // Of two periods, the one that holds on the day.
      (
        [("01-01", "03-15"), ("06-01", "06-30")], nil,
        "Angeln ist vom 1. Juni bis 30. Juni verboten."
      ),
      (nil, ["tuesday"], "Angeln ist dienstags verboten."),
      (
        [("06-01", "06-30")], ["sunday", "tuesday", "saturday"],
        "Angeln ist dienstags, samstags und sonntags vom 1. Juni bis 30. Juni verboten."
      ),
    ] as [([(String, String)]?, [String]?, String)])
  func aBanIsTheReason(periods: [(String, String)]?, weekdays: [String]?, reason: String) throws {
    let ban = InventedRuleBook.rule("ban", periods: periods, weekdays: weekdays)

    // A Tuesday.
    #expect(try report(for: [ban], at: "2027-06-15T12:00:00+02:00").reason == reason)
  }

  @Test func aLimitIsTheReason() throws {
    let limit = InventedRuleBook.rule("rods-and-bait", periods: [("03-16", "05-15")])

    #expect(
      try report(for: [limit], at: "2027-05-01T12:00:00+02:00").reason
        == "Ruten und Köder sind vom 16. März bis 15. Mai eingeschränkt.")
  }

  /// The one that ends last says how long the Water stays closed at least.
  @Test func ofSeveralBansTheOneThatEndsLastIsTheReason() throws {
    let rules = [
      InventedRuleBook.rule("ban", weekdays: ["tuesday"]),
      InventedRuleBook.rule("ban", periods: [("05-01", "07-31")]),
      InventedRuleBook.rule("ban", periods: [("06-01", "06-30")]),
      InventedRuleBook.rule("rods-and-bait", periods: [("06-01", "12-31")]),
    ]

    #expect(
      try report(for: rules, at: "2027-06-15T12:00:00+02:00").reason
        == "Angeln ist vom 1. Mai bis 31. Juli verboten.")
  }

  @Test func whereItIsOpenTheReasonSaysThatNothingSeasonalApplies() throws {
    let ban = InventedRuleBook.rule("ban", periods: [("02-15", "03-15")])

    #expect(
      try report(for: [ban], at: "2027-06-15T12:00:00+02:00").reason
        == "Zurzeit ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt.")
  }

  @Test func whereASignDecidesTooOpenIsNeverPlain() throws {
    let rules = [InventedRuleBook.rule("ban", onSite: true)]

    #expect(
      try report(for: rules, at: "2027-06-15T12:00:00+02:00").reason
        == "Zurzeit ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt, "
        + "es sei denn, ein Schild am Gewässer sagt etwas anderes.")
  }

  @Test func whereItIsUnknownTheReasonSaysWhy() throws {
    #expect(
      try report(for: nil, at: "2027-06-15T12:00:00+02:00").reason
        == "Die Regeln dieses Gewässers sind in der App noch nicht eingetragen, "
        + "es gilt der Erlaubnisschein.")
    #expect(
      try report(for: [], at: "2028-06-15T12:00:00+02:00").reason
        == "Die App hat für 2028 keine Regeln, es gilt der Erlaubnisschein.")
  }

  // MARK: The next change

  @Test(
    "the next change by date is the first minute of a day",
    arguments: [
      ("2027-01-01T00:00:00+01:00", "2027-02-15T00:00:00+01:00", Status.closed),
      ("2027-02-14T23:59:59+01:00", "2027-02-15T00:00:00+01:00", .closed),
      ("2027-02-15T00:00:00+01:00", "2027-03-16T00:00:00+01:00", .limited),
      ("2027-03-16T00:00:00+01:00", "2027-05-16T00:00:00+02:00", .open),
      ("2027-05-16T00:00:00+02:00", "2027-12-31T00:00:00+01:00", .closed),
    ])
  func theNextChangeByDate(moment: String, change: String, status: Status) throws {
    let rules = [
      InventedRuleBook.rule("ban", periods: [("02-15", "03-15"), ("12-31", "12-31")]),
      InventedRuleBook.rule("rods-and-bait", periods: [("03-01", "05-15")]),
    ]

    let next = try #require(try report(for: rules, at: moment).nextChange)

    #expect(next.moment == (try Date(change, strategy: .iso8601)))
    #expect(next.status == status)
    #expect(next.cause == .date)
  }

  @Test(
    "the next change by weekday",
    arguments: [
      ("2027-06-15T12:00:00+02:00", "2027-11-02T00:00:00+01:00", Status.closed),
      ("2027-11-01T12:00:00+01:00", "2027-11-02T00:00:00+01:00", .closed),
      ("2027-11-02T12:00:00+01:00", "2027-11-03T00:00:00+01:00", .open),
      ("2027-12-28T12:00:00+01:00", "2027-12-29T00:00:00+01:00", .open),
    ])
  func theNextChangeByWeekday(moment: String, change: String, status: Status) throws {
    let ban = InventedRuleBook.rule(
      "ban", periods: [("11-01", "12-31")], weekdays: ["tuesday"])

    let next = try #require(try report(for: [ban], at: moment).nextChange)

    #expect(next.moment == (try Date(change, strategy: .iso8601)))
    #expect(next.status == status)
    #expect(next.cause == .weekday)
  }

  /// 5 June 2027 is a Saturday, and 6 June a Sunday: the ban begins there with
  /// its period, in the middle of the weekend.
  @Test func aPeriodThatBeginsOnABannedWeekdayAfterAnotherIsAChangeByDate() throws {
    let ban = InventedRuleBook.rule(
      "ban", periods: [("06-06", "06-30")], weekdays: ["saturday", "sunday"])

    let first = try report(for: [ban], at: "2027-06-05T12:00:00+02:00").nextChange
    let second = try report(for: [ban], at: "2027-06-07T12:00:00+02:00").nextChange

    #expect(first?.moment == (try Date("2027-06-06T00:00:00+02:00", strategy: .iso8601)))
    #expect(first?.cause == .date)
    #expect(second?.moment == (try Date("2027-06-12T00:00:00+02:00", strategy: .iso8601)))
    #expect(second?.cause == .weekday)
  }

  /// A ban by weekday and one by date that begin on the same day.
  @Test func aChangeByDateAndWeekdayAtOnceIsOneByDate() throws {
    let rules = [
      InventedRuleBook.rule("ban", periods: [("06-14", "06-30")], weekdays: ["tuesday"]),
      InventedRuleBook.rule("ban", periods: [("06-15", "06-30")]),
    ]

    let next = try report(for: rules, at: "2027-06-14T12:00:00+02:00").nextChange

    #expect(next?.moment == (try Date("2027-06-15T00:00:00+02:00", strategy: .iso8601)))
    #expect(next?.cause == .date)
  }

  @Test(arguments: [
    ("03-28", "2027-03-28T12:00:00+02:00", "2027-03-28T22:00:00Z"),
    ("10-31", "2027-10-31T12:00:00+01:00", "2027-10-31T23:00:00Z"),
  ])
  func theNextChangeAfterTheClocksChange(day: String, moment: String, change: String) throws {
    let ban = InventedRuleBook.rule("ban", periods: [(day, day)])

    #expect(
      try report(for: [ban], at: moment).nextChange?.moment
        == Date(change, strategy: .iso8601))
  }

  /// Where one ban follows the other, the Status stays the same.
  @Test func theNextChangeIsWhereTheStatusDiffers() throws {
    let rules = [
      InventedRuleBook.rule("ban", periods: [("06-01", "06-30")]),
      InventedRuleBook.rule("ban", periods: [("07-01", "07-31")]),
    ]

    #expect(
      try report(for: rules, at: "2027-06-15T12:00:00+02:00").nextChange?.moment
        == Date("2027-08-01T00:00:00+02:00", strategy: .iso8601))
  }

  /// Also at a ban that goes on after the turn of the year: the Season ends there.
  @Test(arguments: [nil, ("01-01", "03-15"), ("11-01", "03-15"), ("12-01", "12-31")])
  func whereTheSeasonHasNoChangeLeftThereIsNone(period: (String, String)?) throws {
    let ban = InventedRuleBook.rule("ban", periods: period.map { [$0] })

    #expect(try report(for: [ban], at: "2027-12-01T00:00:00+01:00").nextChange == nil)
  }

  @Test func aWaterWithoutRulesNeverChanges() throws {
    #expect(try report(for: [], at: "2027-01-01T00:00:00+01:00").nextChange == nil)
    #expect(try report(for: nil, at: "2027-01-01T00:00:00+01:00").nextChange == nil)
  }

  @Test(
    "the next change in words",
    arguments: [
      ("ban", nil, "2027-05-01T12:00:00+02:00", "Gesperrt ab 1. Juni."),
      ("ban", nil, "2027-06-01T12:00:00+02:00", "Frei ab 1. Juli."),
      ("rods-and-bait", nil, "2027-05-01T12:00:00+02:00", "Eingeschränkt ab 1. Juni."),
      (
        "ban", ["tuesday"], "2027-06-14T12:00:00+02:00",
        "Gesperrt ab Dienstag, 15. Juni, denn dienstags gilt ein Verbot."
      ),
      (
        "ban", ["tuesday"], "2027-06-15T12:00:00+02:00",
        "Frei ab Mittwoch, 16. Juni, denn das Verbot gilt dienstags."
      ),
      (
        "rods-and-bait", ["saturday", "sunday"], "2027-06-18T12:00:00+02:00",
        "Eingeschränkt ab Samstag, 19. Juni, denn samstags und sonntags gilt eine Einschränkung."
      ),
      (
        "rods-and-bait", ["saturday", "sunday"], "2027-06-19T12:00:00+02:00",
        "Frei ab Montag, 21. Juni, denn die Einschränkung gilt samstags und sonntags."
      ),
    ])
  func theNextChangeInWords(
    kind: String, weekdays: [String]?, moment: String, text: String
  ) throws {
    let rule = InventedRuleBook.rule(kind, periods: [("06-01", "06-30")], weekdays: weekdays)

    #expect(try report(for: [rule], at: moment).nextChange?.text == text)
  }

  func report(
    for rules: [[String: Any]]?, at moment: String, latitude: Double = 52.4,
    longitude: Double = 8.0
  ) throws -> StatusReport {
    let water = InventedRuleBook.water(latitude: latitude, longitude: longitude, rules: rules)
    let ruleBook = try InventedRuleBook.ruleBook(of: [water])
    let moment = try Date(moment, strategy: .iso8601)
    return try #require(ruleBook.water(505, at: moment)?.statusReport)
  }
}
