import Foundation
import NWACore
import Testing

/// The Status where a Rule holds from sunset to sunrise only.
extension StatusTests {
  // MARK: Sunrise and sunset

  /// The published times are those of the US Naval Observatory for Osnabrück, in
  /// UTC: https://aa.usno.navy.mil/api/rstt/oneday. The clocks change on 28 March
  /// and on 31 October, and the solstices are on 21 June and 22 December.
  @Test(
    "a ban at night begins at sunset and ends at sunrise, to within two minutes",
    arguments: [
      ("2027-01-01", "07:37", "15:25"), ("2027-02-15", "06:44", "16:41"),
      ("2027-03-20", "05:31", "17:40"), ("2027-03-27", "05:15", "17:53"),
      ("2027-03-28", "05:13", "17:54"), ("2027-05-01", "03:58", "18:53"),
      ("2027-06-21", "03:06", "19:53"), ("2027-08-01", "03:48", "19:19"),
      ("2027-09-23", "05:15", "17:25"), ("2027-10-30", "06:19", "16:03"),
      ("2027-10-31", "06:21", "16:01"), ("2027-11-15", "06:48", "15:36"),
      ("2027-12-22", "07:35", "15:17"), ("2027-12-31", "07:37", "15:24"),
    ])
  func aBanAtNightBeginsAtSunsetAndEndsAtSunrise(
    day: String, sunrise: String, sunset: String
  ) throws {
    try expectANight(day: day, sunrise: sunrise, sunset: sunset, latitude: 52.28, longitude: 8.05)
  }

  /// In the northwest and the southeast of the club's region, from the same
  /// source.
  @Test(arguments: [
    ("2027-06-21", "03:06", "19:57", 52.6, 7.6), ("2027-06-21", "03:04", "19:52", 52.3, 8.5),
    ("2027-12-22", "07:39", "15:17", 52.6, 7.6), ("2027-12-22", "07:34", "15:15", 52.3, 8.5),
  ])
  func theTimesAreThoseOfTheWatersPlace(
    day: String, sunrise: String, sunset: String, latitude: Double, longitude: Double
  ) throws {
    try expectANight(
      day: day, sunrise: sunrise, sunset: sunset, latitude: latitude, longitude: longitude)
  }

  private func expectANight(
    day: String, sunrise: String, sunset: String, latitude: Double, longitude: Double
  ) throws {
    let ban = [InventedRuleBook.rule("ban", atNight: true)]

    for (published, before, after) in [
      (sunrise, Status.closed, Status.open), (sunset, .open, .closed),
    ] {
      let moment = try Date("\(day)T\(published):00Z", strategy: .iso8601)
      for (minutes, status) in [(-2.0, before), (2.0, after)] {
        let moment = (moment + minutes * 60).ISO8601Format()
        let report = try report(for: ban, at: moment, latitude: latitude, longitude: longitude)
        #expect(report.status == status, "\(minutes) minutes from \(published) on \(day)")
      }
    }
  }

  // MARK: Which Rules make it

  @Test(
    "a ban at night within a period begins and ends with its first and last minute",
    arguments: [
      ("2027-04-30T23:59:59+02:00", Status.open), ("2027-05-01T00:00:00+02:00", .closed),
      ("2027-05-01T12:00:00+02:00", .open), ("2027-05-01T23:00:00+02:00", .closed),
      ("2027-06-30T02:00:00+02:00", .closed), ("2027-06-30T12:00:00+02:00", .open),
      ("2027-06-30T23:59:59+02:00", .closed), ("2027-07-01T00:00:00+02:00", .open),
      ("2027-07-01T23:00:00+02:00", .open),
    ])
  func aBanAtNightHoldsWithinItsPeriod(moment: String, status: Status) throws {
    let ban = InventedRuleBook.rule("ban", periods: [("05-01", "06-30")], atNight: true)

    #expect(try report(for: [ban], at: moment).status == status)
  }

  @Test(arguments: [nil, [("06-01", "06-30")]] as [[(String, String)]?])
  func byDayABanAtNightLeavesTheStatusToTheOtherRules(periods: [(String, String)]?) throws {
    let rules = [
      InventedRuleBook.rule("ban", periods: periods, atNight: true),
      InventedRuleBook.rule("rods-and-bait", periods: [("06-15", "06-15")]),
      InventedRuleBook.rule("ban", periods: [("06-16", "06-16")]),
    ]

    for (day, status) in [("14", Status.open), ("15", .limited), ("16", .closed)] {
      #expect(try report(for: rules, at: "2027-06-\(day)T12:00:00+02:00").status == status)
      #expect(try report(for: rules, at: "2027-06-\(day)T23:00:00+02:00").status == .closed)
    }
  }

  /// One that holds in every night holds all year, and changes no Status.
  @Test(arguments: [(nil, Status.open), ([("06-01", "06-30")], .limited)])
  func aLimitAtNightCountsWhereItHoldsForAPartOfTheYear(
    periods: [(String, String)]?, status: Status
  ) throws {
    let limit = InventedRuleBook.rule("rods-and-bait", periods: periods, atNight: true)

    #expect(try report(for: [limit], at: "2027-06-15T23:00:00+02:00").status == status)
    #expect(try report(for: [limit], at: "2027-06-15T12:00:00+02:00").status == .open)
  }

  /// 15 June 2027 is a Tuesday.
  @Test(arguments: [
    ("2027-06-14T23:59:59+02:00", Status.open), ("2027-06-15T00:00:00+02:00", .closed),
    ("2027-06-15T12:00:00+02:00", .open), ("2027-06-15T23:59:59+02:00", .closed),
    ("2027-06-16T00:00:00+02:00", .open),
  ])
  func aBanAtNightOnOneWeekdayHoldsFromMidnightToMidnight(moment: String, status: Status) throws {
    let ban = InventedRuleBook.rule("ban", weekdays: ["tuesday"], atNight: true)

    #expect(try report(for: [ban], at: moment).status == status)
  }

  @Test func anOnSiteBanAtNightChangesNothing() throws {
    let ban = InventedRuleBook.rule("ban", atNight: true, onSite: true)

    #expect(try report(for: [ban], at: "2027-06-15T23:00:00+02:00").status == .open)
  }

  // MARK: The reason

  /// The times at the invented Water are from the same source too. In the first
  /// and the last night of a period or of the Season, the ban holds for a part of
  /// it.
  @Test(
    "at night a ban is the reason, with the times of the night in which it holds",
    arguments: [
      (
        nil, nil, "2027-06-15T23:00:00+02:00",
        "nachts verboten, heute Nacht von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr."
      ),
      (
        nil, nil, "2027-06-16T02:00:00+02:00",
        "nachts verboten, heute Nacht von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr."
      ),
      // The app has no Rules for the days before and after the Season.
      (
        nil, nil, "2027-01-01T02:00:00+01:00",
        "nachts verboten, heute Nacht von Mitternacht bis Sonnenaufgang um 8:38 Uhr."
      ),
      (
        nil, nil, "2027-01-02T02:00:00+01:00",
        "nachts verboten, heute Nacht von Sonnenuntergang um 16:25 Uhr bis Sonnenaufgang um 8:38 Uhr."
      ),
      (
        nil, nil, "2027-12-30T23:00:00+01:00",
        "nachts verboten, heute Nacht von Sonnenuntergang um 16:23 Uhr bis Sonnenaufgang um 8:38 Uhr."
      ),
      (
        nil, nil, "2027-12-31T23:00:00+01:00",
        "nachts verboten, heute Nacht von Sonnenuntergang um 16:24 Uhr bis Mitternacht."
      ),
      (
        [("05-01", "06-30")], nil, "2027-05-01T02:00:00+02:00",
        "nachts vom 1. Mai bis 30. Juni verboten, heute Nacht von Mitternacht bis Sonnenaufgang um 5:58 Uhr."
      ),
      (
        [("05-01", "06-30")], nil, "2027-06-30T23:00:00+02:00",
        "nachts vom 1. Mai bis 30. Juni verboten, heute Nacht von Sonnenuntergang um 21:54 Uhr bis Mitternacht."
      ),
      (
        nil, ["tuesday"], "2027-06-15T23:00:00+02:00",
        "dienstags nachts verboten, heute Nacht von Sonnenuntergang um 21:52 Uhr bis Mitternacht."
      ),
    ] as [([(String, String)]?, [String]?, String, String)])
  func atNightTheReasonNamesBothTimes(
    periods: [(String, String)]?, weekdays: [String]?, moment: String, reason: String
  ) throws {
    let ban = InventedRuleBook.rule("ban", periods: periods, weekdays: weekdays, atNight: true)

    #expect(try report(for: [ban], at: moment).reason == "Angeln ist \(reason)")
  }

  @Test func aLimitAtNightIsTheReasonToo() throws {
    let limit = InventedRuleBook.rule(
      "rods-and-bait", periods: [("06-01", "06-30")], atNight: true)

    #expect(
      try report(for: [limit], at: "2027-06-15T23:00:00+02:00").reason
        == "Ruten und Köder sind nachts vom 1. Juni bis 30. Juni eingeschränkt, "
        + "heute Nacht von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr.")
  }

  /// The ban at night holds in every night, but ends at the next sunrise.
  @Test(arguments: [
    ("2027-06-14T23:00:00+02:00", "vom 1. Juni bis 15. Juni verboten."),
    ("2027-06-15T02:00:00+02:00", "vom 1. Juni bis 15. Juni verboten."),
    (
      "2027-06-15T23:00:00+02:00",
      "nachts verboten, heute Nacht von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr."
    ),
  ])
  func ofABanAtNightAndAnotherTheOneThatEndsLastIsTheReason(
    moment: String, reason: String
  ) throws {
    let rules = [
      InventedRuleBook.rule("ban", atNight: true),
      InventedRuleBook.rule("ban", periods: [("06-01", "06-15")]),
    ]

    #expect(try report(for: rules, at: moment).reason == "Angeln ist \(reason)")
  }

  // MARK: The next change

  @Test(
    "the next change is at sunset or sunrise, with its time",
    arguments: [
      (
        "2027-06-15T12:00:00+02:00", "2027-06-15T19:52:00Z", Status.closed,
        NextChange.Cause.sunset, "Gesperrt ab Sonnenuntergang um 21:52 Uhr."
      ),
      (
        "2027-06-15T23:00:00+02:00", "2027-06-16T03:05:00Z", .open, .sunrise,
        "Frei ab Sonnenaufgang um 5:05 Uhr."
      ),
      (
        "2027-06-16T02:00:00+02:00", "2027-06-16T03:05:00Z", .open, .sunrise,
        "Frei ab Sonnenaufgang um 5:05 Uhr."
      ),
      // The night in which the clocks go forward.
      (
        "2027-03-27T23:00:00+01:00", "2027-03-28T05:13:00Z", .open, .sunrise,
        "Frei ab Sonnenaufgang um 7:13 Uhr."
      ),
    ])
  func theNextChangeAtSunsetOrSunrise(
    moment: String, change: String, status: Status, cause: NextChange.Cause, text: String
  ) throws {
    let ban = InventedRuleBook.rule("ban", atNight: true)

    let next = try #require(try report(for: [ban], at: moment).nextChange)

    #expect(next.moment == (try Date(change, strategy: .iso8601)))
    #expect(next.status == status)
    #expect(next.cause == cause)
    #expect(next.text == text)
  }

  /// The next sunrise and the next sunset need no date, a later one does.
  @Test(
    "a change at a later sunrise or sunset names its day",
    arguments: [
      // Closed by day until 15 June, and at night after it.
      (
        ("06-01", "06-15"), "2027-06-14T12:00:00+02:00",
        "Frei ab Sonnenaufgang am 16. Juni um 5:05 Uhr."
      ),
      (
        ("06-01", "06-15"), "2027-06-15T04:00:00+02:00",
        "Frei ab Sonnenaufgang am 16. Juni um 5:05 Uhr."
      ),
      (
        ("06-01", "06-15"), "2027-06-15T06:00:00+02:00",
        "Frei ab Sonnenaufgang um 5:05 Uhr."
      ),
    ])
  func aChangeAtALaterSunriseNamesItsDay(
    period: (String, String), moment: String, text: String
  ) throws {
    let rules = [
      InventedRuleBook.rule("ban", atNight: true),
      InventedRuleBook.rule("ban", periods: [period]),
    ]

    let next = try #require(try report(for: rules, at: moment).nextChange)

    #expect(next.moment == (try Date("2027-06-16T03:05:00Z", strategy: .iso8601)))
    #expect(next.cause == .sunrise)
    #expect(next.text == text)
  }

  /// A ban that holds at night only says so where its first day begins.
  @Test(
    "a ban at night begins and ends with a period or a weekday at midnight",
    arguments: [
      (
        [("05-01", "06-30")], nil, "2027-04-30T12:00:00+02:00", "2027-05-01T00:00:00+02:00",
        .closed, .date, "Gesperrt ab 1. Mai, denn nachts gilt ein Verbot."
      ),
      (
        [("05-01", "06-30")], nil, "2027-06-30T23:00:00+02:00", "2027-07-01T00:00:00+02:00",
        .open, .date, "Frei ab 1. Juli."
      ),
      (
        nil, ["tuesday"], "2027-06-14T12:00:00+02:00", "2027-06-15T00:00:00+02:00",
        .closed, .weekday,
        "Gesperrt ab Dienstag, 15. Juni, denn dienstags nachts gilt ein Verbot."
      ),
      (
        nil, ["tuesday"], "2027-06-15T23:00:00+02:00", "2027-06-16T00:00:00+02:00",
        .open, .weekday,
        "Frei ab Mittwoch, 16. Juni, denn das Verbot gilt dienstags nachts."
      ),
    ]
      as [(
        [(String, String)]?, [String]?, String, String, Status, NextChange.Cause, String
      )])
  func aBanAtNightBeginsAndEndsAtMidnight(
    periods: [(String, String)]?, weekdays: [String]?, moment: String, change: String,
    status: Status, cause: NextChange.Cause, text: String
  ) throws {
    let ban = InventedRuleBook.rule("ban", periods: periods, weekdays: weekdays, atNight: true)

    let next = try #require(try report(for: [ban], at: moment).nextChange)

    #expect(next.moment == (try Date(change, strategy: .iso8601)))
    #expect(next.status == status)
    #expect(next.cause == cause)
    #expect(next.text == text)
  }

  /// A ban by day and night that begins on the same day says it all.
  @Test func whereAnotherBanBeginsToTheTextDoesNotSpeakOfTheNight() throws {
    let rules = [
      InventedRuleBook.rule("ban", periods: [("06-15", "06-30")], atNight: true),
      InventedRuleBook.rule("ban", periods: [("06-15", "06-20")]),
    ]

    #expect(
      try report(for: rules, at: "2027-06-14T12:00:00+02:00").nextChange?.text
        == "Gesperrt ab 15. Juni.")
  }

  /// The last sunset of the Season is on 31 December at 15:24 UTC. The night goes
  /// on into a year that has Rules of its own.
  @Test func inTheLastNightOfTheSeasonNoChangeIsLeft() throws {
    let ban = InventedRuleBook.rule("ban", atNight: true)

    #expect(
      try report(for: [ban], at: "2027-12-31T15:23:00Z").nextChange?.text
        == "Gesperrt ab Sonnenuntergang um 16:24 Uhr.")
    #expect(try report(for: [ban], at: "2027-12-31T15:24:00Z").nextChange == nil)
  }
}
