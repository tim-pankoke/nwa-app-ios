import Foundation
import NWACore
import Testing

@MainActor @Suite("Another day on the map")
struct PickedDayTests {
  // MARK: The button

  @Test func theButtonShowsTodayUntilADayIsPicked() throws {
    let map = try map(at: "2027-06-15T23:00:00+02:00")
    #expect(map.dayChoice?.title == "Heute")
    #expect(map.dayChoice?.accessibilityLabel == "Heute")
    #expect(map.dayChoice?.isPickedDay == false)

    map.pick(try day("2027-07-03"))

    #expect(map.dayChoice?.title == "Sa., 3. Juli 2027")
    #expect(map.dayChoice?.accessibilityLabel == "Gewählter Tag: Samstag, 3. Juli 2027")
    #expect(map.dayChoice?.isPickedDay == true)
  }

  // MARK: The days there are to pick

  @Test func theChoiceGoesFromTheFirstDayOfTheSeasonsToTheLast() throws {
    let map = try map(seasons: [2027, 2028], at: "2027-06-15T12:00:00+02:00")

    let days = try #require(map.dayChoice?.days)
    #expect(days.lowerBound == (try Date("2027-01-01T00:00:00+01:00", strategy: .iso8601)))
    #expect(days.upperBound == (try Date("2028-12-31T23:59:59+01:00", strategy: .iso8601)))
  }

  /// It begins with the day the map shows or, where that has no Rules, with the
  /// closest one that has.
  @Test(arguments: [
    ("2026-12-27", nil, "2027-01-01"), ("2027-06-15", nil, "2027-06-15"),
    ("2027-06-15", "2027-07-03", "2027-07-03"), ("2026-12-27", "2027-07-03", "2027-07-03"),
    ("2029-01-01", nil, "2028-12-31"),
  ])
  func theChoiceBeginsWithTheDayOnTheMap(today: String, picked: String?, initial: String) throws {
    let map = try map(seasons: [2027, 2028], at: "\(today)T20:30:00Z")

    if let picked { map.pick(try day(picked)) }

    let choice = try #require(map.dayChoice)
    #expect(choice.initialDay == (try day(initial, at: "12:00")))
    #expect(choice.days.contains(choice.initialDay))
  }

  /// The first and the last day of a Season are days like the others. Where no
  /// Season has the day, the map stays as it is.
  @Test(arguments: [
    ("2026-12-31", nil), ("2027-01-01", "Fr., 1. Januar 2027"),
    ("2027-12-31", "Fr., 31. Dezember 2027"), ("2028-01-01", nil), ("2028-12-31", nil),
    ("2029-01-01", "Mo., 1. Januar 2029"),
  ])
  func onlyADayOfASeasonCanBePicked(picked: String, title: String?) throws {
    let map = try map(seasons: [2027, 2029], at: "2027-06-15T12:00:00+02:00")

    map.pick(try day(picked))

    #expect(map.dayChoice?.title == title ?? "Heute")
    #expect(map.pins.map(\.look) == [.status(.open)])
    #expect(map.notice == nil)
  }

  /// The calendar has no gap between two Seasons, so the app says why a day there
  /// cannot be picked. Today can be, wherever it is.
  @Test(arguments: [
    ("2026-12-31", 2026), ("2027-01-01", nil), ("2027-12-31", nil), ("2028-01-01", 2028),
    ("2028-06-15", nil), ("2028-12-31", 2028), ("2029-01-01", nil), ("2030-01-01", 2030),
  ])
  func aDayWithoutARuleBookSaysWhyItCannotBePicked(picked: String, year: Int?) throws {
    let map = try map(seasons: [2027, 2029], at: "2028-06-15T12:00:00+02:00")

    let hint = map.hintAgainstPicking(try day(picked))

    #expect(
      hint
        == year.map { "Die App hat für \($0) keine Regeln, es gilt der Erlaubnisschein." })
  }

  /// A day of the Season after it, whose Rules are others.
  @Test func aPickedDayHasTheRulesOfItsOwnSeason() throws {
    let document = try InventedRuleBook.document(seasons: [
      2027: [InventedRuleBook.water(505, rules: [])],
      2028: [InventedRuleBook.water(505, rules: [InventedRuleBook.rule("ban")])],
    ])
    let now = try day("2027-12-31")
    let map = MapModel(launch: .invented(with: document, now: { now }))
    map.open(505)

    map.pick(try day("2028-01-01"))

    #expect(map.pins.map(\.look) == [.status(.closed)])
    #expect(map.openSheet?.rules?.title == "Regeln 2028")
  }

  /// At the end of 2026 the only Rule book is that of 2027.
  @Test func beforeTheFirstSeasonADayOfItCanBePicked() throws {
    let map = try map(seasons: [2027], at: "2026-12-27T12:00:00+01:00")
    #expect(map.pins.map(\.look) == [.status(.unknown)])

    map.pick(try day("2027-01-01"))
    #expect(map.pins.map(\.look) == [.status(.open)])
    #expect(map.notice == nil)

    map.returnToToday()
    #expect(map.pins.map(\.look) == [.status(.unknown)])
    #expect(map.notice != nil)
  }

  @Test func withoutARuleBookThereIsNoDayToPick() throws {
    let documents = [Data(), try InventedRuleBook.document(seasons: [:])]
    for document in documents {
      let now = try day("2027-06-15")
      let map = MapModel(launch: .invented(with: document, now: { now }))
      #expect(map.dayChoice == nil)

      map.pick(try day("2027-07-03"))
      #expect(map.dayChoice == nil)
    }
  }

  // MARK: What follows it

  /// The Water has a ban in July, a boat season in June, a Closed season in July
  /// and, as every Water, the general Predator Rule from February to 15 May.
  @Test func theMapAndAnOpenWaterFollowThePickedDay() throws {
    let map = try map(of: [Self.waterClosedInJuly], at: "2027-06-15T12:00:00+02:00")
    map.open(505)
    let (pinsToday, sheetToday) = (map.pins, map.openSheet)
    #expect(map.pins.map(\.look) == [.status(.open)])

    map.pick(try day("2027-07-03"))

    #expect(map.pins.map(\.look) == [.status(.closed)])
    #expect(map.notice == nil)
    let closed = try #require(map.openSheet)
    #expect(closed.pickedDay == "Samstag, 3. Juli 2027")
    #expect(closed.look == .status(.closed))
    #expect(closed.answer.title == "Gesperrt")
    #expect(closed.answer.text == "Angeln ist vom 1. Juli bis 31. Juli verboten.")
    #expect(closed.answer.nextChange == "Frei ab 1. August.")
    #expect(closed.rules?.rules.map(\.text) == ["Kein Angeln.", "Nur Belly-Boote."])
    #expect(closed.fish?.tables.first?.lines.map(\.species) == ["Zander"])
    #expect(closed.lureNotice == nil)

    map.pick(try day("2027-05-15"))

    #expect(map.pins.map(\.look) == [.status(.open)])
    #expect(map.notice?.text == "An den meisten Gewässern gilt bis 15. Mai: Kein Angeln.")
    let withNotice = try #require(map.openSheet)
    #expect(withNotice.pickedDay == "Samstag, 15. Mai 2027")
    #expect(withNotice.fish?.tables.first?.lines == [])
    #expect(withNotice.lureNotice?.text == "Unabhängig davon gilt bis 15. Mai: Kein Angeln.")

    map.returnToToday()

    #expect(map.pins == pinsToday)
    #expect(map.openSheet == sheetToday)
    #expect(map.openSheet?.pickedDay == nil)
    #expect(map.notice == nil)
  }

  @Test func aWaterOpenedLaterShowsThePickedDayToo() throws {
    let map = try map(of: [Self.waterClosedInJuly], at: "2027-06-15T12:00:00+02:00")
    map.pick(try day("2027-07-03"))
    #expect(map.openSheet == nil)

    map.open(505)

    #expect(map.openSheet?.pickedDay == "Samstag, 3. Juli 2027")
    #expect(map.openSheet?.look == .status(.closed))
  }

  /// As the app does at each turn of the real time.
  @Test func thePickedDayStaysWhileTheTimeGoesOn() async throws {
    let clock = Clock(try Date("2027-06-15T12:00:00+02:00", strategy: .iso8601))
    let map = try map(of: [Self.waterClosedInJuly], now: { clock.now })
    map.pick(try day("2027-07-03"))
    map.open(505)
    let (dayChoice, pins, sheet) = (map.dayChoice, map.pins, map.openSheet)

    clock.now = try Date("2027-06-16T23:00:00+02:00", strategy: .iso8601)
    map.update()

    #expect(map.dayChoice == dayChoice)
    #expect(map.pins == pins)
    #expect(map.openSheet == sheet)
  }

  // MARK: Its Status

  /// The app is open at 23:00, and the clocks change on 28 March and 31 October.
  @Test(arguments: ["2027-01-01", "2027-03-28", "2027-06-15", "2027-10-31", "2027-12-31"])
  func itsStatusIsThatAtNoon(picked: String) throws {
    let water = InventedRuleBook.water(505, rules: [InventedRuleBook.rule("ban", atNight: true)])
    let map = try map(of: [water], at: "2027-07-20T23:00:00+02:00")
    #expect(map.pins.map(\.look) == [.status(.closed)])

    map.pick(try day(picked))

    #expect(map.pins.map(\.look) == [.status(.open)])
  }

  /// A Tuesday, with the days beside it.
  @Test(arguments: [("14", Status.open), ("15", .closed), ("16", .open)])
  func aBanOnOneWeekdayCountsOnThatDayAlone(picked: String, status: Status) throws {
    let answer = try answer(
      on: "2027-06-\(picked)", rules: [InventedRuleBook.rule("ban", weekdays: ["tuesday"])])

    #expect(answer.title == (status == .closed ? "Gesperrt" : "Frei"))
  }

  // MARK: The nights before and after it

  /// The published times at the invented Water are those of the US Naval
  /// Observatory: https://aa.usno.navy.mil/api/rstt/oneday. In the night to 28
  /// March the clocks go forward, and in that to 31 October back.
  @Test(
    "where a ban holds in the night before or after the day, its times are named",
    arguments: [
      (
        "2027-06-15",
        [
          "15. Juni ist das Angeln von Sonnenuntergang um 21:51 Uhr bis Sonnenaufgang um 5:05 Uhr",
          "16. Juni ist das Angeln von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr",
        ]
      ),
      (
        "2027-03-28",
        [
          "28. März ist das Angeln von Sonnenuntergang um 18:53 Uhr bis Sonnenaufgang um 7:13 Uhr",
          "29. März ist das Angeln von Sonnenuntergang um 19:55 Uhr bis Sonnenaufgang um 7:10 Uhr",
        ]
      ),
      (
        "2027-10-31",
        [
          "31. Oktober ist das Angeln von Sonnenuntergang um 18:03 Uhr bis Sonnenaufgang um 7:22 Uhr",
          "1. November ist das Angeln von Sonnenuntergang um 17:01 Uhr bis Sonnenaufgang um 7:23 Uhr",
        ]
      ),
      // The app has no Rules for the days before and after the Season.
      (
        "2027-01-01",
        [
          "1. Januar ist das Angeln von Mitternacht bis Sonnenaufgang um 8:38 Uhr",
          "2. Januar ist das Angeln von Sonnenuntergang um 16:25 Uhr bis Sonnenaufgang um 8:38 Uhr",
        ]
      ),
      (
        "2027-12-31",
        [
          "31. Dezember ist das Angeln von Sonnenuntergang um 16:23 Uhr bis Sonnenaufgang um 8:38 Uhr",
          "1. Januar ist das Angeln von Sonnenuntergang um 16:24 Uhr bis Mitternacht",
        ]
      ),
    ])
  func theNightsWithABanAreNamedWithTheirTimes(picked: String, nights: [String]) throws {
    let answer = try answer(on: picked, rules: [InventedRuleBook.rule("ban", atNight: true)])

    #expect(answer.title == "Frei")
    #expect(answer.nightBans == nights.map { "In der Nacht zum \($0) verboten." })
  }

  /// 15 June 2027 is a Tuesday.
  @Test(
    "a ban in a part of a night is named with the times of that part",
    arguments: [
      ("2027-04-29", [("05-01", "06-30")], nil, []),
      (
        "2027-04-30", [("05-01", "06-30")], nil,
        ["1. Mai ist das Angeln von Mitternacht bis Sonnenaufgang um 5:58 Uhr"]
      ),
      (
        "2027-05-01", [("05-01", "06-30")], nil,
        [
          "1. Mai ist das Angeln von Mitternacht bis Sonnenaufgang um 5:58 Uhr",
          "2. Mai ist das Angeln von Sonnenuntergang um 20:54 Uhr bis Sonnenaufgang um 5:56 Uhr",
        ]
      ),
      (
        "2027-06-30", [("05-01", "06-30")], nil,
        [
          "30. Juni ist das Angeln von Sonnenuntergang um 21:54 Uhr bis Sonnenaufgang um 5:09 Uhr",
          "1. Juli ist das Angeln von Sonnenuntergang um 21:54 Uhr bis Mitternacht",
        ]
      ),
      (
        "2027-07-01", [("05-01", "06-30")], nil,
        ["1. Juli ist das Angeln von Sonnenuntergang um 21:54 Uhr bis Mitternacht"]
      ),
      ("2027-07-02", [("05-01", "06-30")], nil, []),
      (
        "2027-06-14", nil, ["tuesday"],
        ["15. Juni ist das Angeln von Mitternacht bis Sonnenaufgang um 5:05 Uhr"]
      ),
      (
        "2027-06-15", nil, ["tuesday"],
        [
          "15. Juni ist das Angeln von Mitternacht bis Sonnenaufgang um 5:05 Uhr",
          "16. Juni ist das Angeln von Sonnenuntergang um 21:52 Uhr bis Mitternacht",
        ]
      ),
    ] as [(String, [(String, String)]?, [String]?, [String])])
  func aBanInAPartOfANightIsNamedWithItsTimes(
    picked: String, periods: [(String, String)]?, weekdays: [String]?, nights: [String]
  ) throws {
    let ban = InventedRuleBook.rule("ban", periods: periods, weekdays: weekdays, atNight: true)

    let answer = try answer(on: picked, rules: [ban])

    #expect(answer.nightBans == nights.map { "In der Nacht zum \($0) verboten." })
  }

  /// In the night to 1 January the Rules of one Season follow those of another, if
  /// the document has both. The times are published ones too.
  @Test(
    "a night at the turn of the year has the bans of both Seasons",
    arguments: [
      (.nightly, .nightly, "von Sonnenuntergang um 16:24 Uhr bis Sonnenaufgang um 8:38 Uhr"),
      (.nightly, .none, "von Sonnenuntergang um 16:24 Uhr bis Mitternacht"),
      (.none, .nightly, "von Mitternacht bis Sonnenaufgang um 8:38 Uhr"),
      (.none, .none, nil), (.always, .always, nil),
    ] as [(Bans, Bans, String?)])
  func theTurnOfTheYearHasTheBansOfBothSeasons(
    in2027: Bans, in2028: Bans, times: String?
  ) throws {
    for picked in ["2027-12-31", "2028-01-01"] {
      let answer = try answer(
        on: picked,
        seasons: [
          2027: InventedRuleBook.water(505, rules: in2027.rules),
          2028: InventedRuleBook.water(505, rules: in2028.rules),
        ])

      let nights = answer.nightBans.filter { $0.hasPrefix("In der Nacht zum 1. Januar ") }
      let night = times.map { "In der Nacht zum 1. Januar ist das Angeln \($0) verboten." }
      #expect(nights == [night].compactMap(\.self), "\(picked)")
    }
  }

  /// The app then knows nothing of the time from midnight on.
  @Test func aSeasonWithoutRulesOfTheWaterEndsTheNightAtMidnight() throws {
    let seasons = [
      2027: InventedRuleBook.water(505, rules: Bans.nightly.rules),
      2028: InventedRuleBook.water(505, rules: Bans.notEntered.rules),
    ]

    #expect(
      try answer(on: "2027-12-31", seasons: seasons).nightBans.last
        == "In der Nacht zum 1. Januar ist das Angeln von Sonnenuntergang um 16:24 Uhr bis "
        + "Mitternacht verboten.")
    let unknown = try answer(on: "2028-01-01", seasons: seasons)
    #expect(unknown.title == "Status unbekannt")
    #expect(unknown.nightBans == [])
  }

  /// Which bans a Season has.
  enum Bans {
    case nightly, always, none, notEntered

    var rules: [[String: Any]]? {
      switch self {
      case .nightly: [InventedRuleBook.rule("ban", atNight: true)]
      case .always: [InventedRuleBook.rule("ban")]
      case .none: []
      case .notEntered: nil
      }
    }
  }

  /// The next Season may split a Water into other Stretches and Banks. A ban at one
  /// that is new says nothing about the others, nor about what it is a part of.
  @Test(
    arguments: [
      (["Obere Strecke"], "ab Mitternacht"), (["Untere Strecke"], nil), ([], nil),
    ] as [([String], String?)])
  func aBanAtANewPartOfTheNextSeasonIsNotNamed(stretches: [String], times: String?) throws {
    let answer = try answer(
      on: "2027-12-31",
      seasons: [
        2027: InventedRuleBook.water(
          505, kind: "river", stretches: stretches.map { InventedRuleBook.stretch($0) }, rules: []),
        2028: InventedRuleBook.water(
          505, kind: "river",
          stretches: [
            InventedRuleBook.stretch("Obere Strecke"), InventedRuleBook.stretch("Am Wehr"),
            InventedRuleBook.stretch("Untere Strecke", banks: ["left", "right"]),
          ],
          rules: [
            InventedRuleBook.rule("ban", stretches: ["Obere Strecke"]),
            InventedRuleBook.rule("ban", atNight: true, stretches: ["Am Wehr"]),
            InventedRuleBook.rule("ban", stretches: ["Untere Strecke"], banks: ["left"]),
          ]),
      ])

    #expect(
      answer.nightBans
        == [times].compactMap(\.self).map {
          "In der Nacht zum 1. Januar ist das Angeln \($0) verboten."
        })
  }

  /// Such a ban has no beginning or no end in the night.
  @Test(
    "a ban on the day before or after it is named with the part of the night it takes",
    arguments: [
      ("06-14", false, ["15. Juni ist das Angeln bis Mitternacht"]),
      ("06-16", false, ["16. Juni ist das Angeln ab Mitternacht"]),
      (
        "06-14", true,
        [
          "15. Juni ist das Angeln bis Sonnenaufgang um 5:05 Uhr",
          "16. Juni ist das Angeln von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr",
        ]
      ),
      (
        "06-16", true,
        [
          "15. Juni ist das Angeln von Sonnenuntergang um 21:51 Uhr bis Sonnenaufgang um 5:05 Uhr",
          "16. Juni ist das Angeln ab Sonnenuntergang um 21:52 Uhr",
        ]
      ),
    ])
  func aBanOnTheDayBesideItIsNamed(
    banned: String, isEveryNightBanned: Bool, nights: [String]
  ) throws {
    let everyNight = InventedRuleBook.rule("ban", atNight: true)
    let ban = InventedRuleBook.rule("ban", periods: [(banned, banned)])

    let answer = try answer(
      on: "2027-06-15", rules: isEveryNightBanned ? [everyNight, ban] : [ban])

    #expect(answer.title == "Frei")
    #expect(answer.nightBans == nights.map { "In der Nacht zum \($0) verboten." })
  }

  /// 15 June 2027 is a Tuesday. Where the ban of the day goes on in the night, the
  /// ban of the night has no end or no beginning there, and with two such days in a
  /// row neither.
  @Test(
    "a night with a ban other than that of a closed day is named",
    arguments: [
      (
        [nil], [["tuesday"]],
        [
          "15. Juni ist das Angeln ab Sonnenuntergang um 21:51 Uhr",
          "16. Juni ist das Angeln bis Sonnenaufgang um 5:05 Uhr",
        ]
      ),
      ([], [["monday"], ["tuesday"]], ["15. Juni ist das Angeln durchgehend"]),
      ([["monday"]], [["tuesday"]], ["15. Juni ist das Angeln ab Sonnenuntergang um 21:51 Uhr"]),
      ([["wednesday"]], [["tuesday"]], ["16. Juni ist das Angeln bis Sonnenaufgang um 5:05 Uhr"]),
    ] as [(nights: [[String]?], days: [[String]], [String])])
  func aNightBesideAClosedDayIsNamed(
    nightBans: [[String]?], dayBans: [[String]], nights: [String]
  ) throws {
    let rules =
      nightBans.map { InventedRuleBook.rule("ban", weekdays: $0, atNight: true) }
      + dayBans.map { InventedRuleBook.rule("ban", weekdays: $0) }

    let answer = try answer(on: "2027-06-15", rules: rules)

    #expect(answer.title == "Gesperrt")
    #expect(answer.nightBans == nights.map { "In der Nacht zum \($0) verboten." })
  }

  /// A ban of the day that goes on in the night needs no name of its own: the reason
  /// and the next change say it all.
  @Test func noNightIsNamedWithoutABanOfItsOwn() throws {
    let everyNight = InventedRuleBook.rule("ban", atNight: true)
    for rules in [
      [],
      [InventedRuleBook.rule("ban")],
      [InventedRuleBook.rule("ban", weekdays: ["tuesday"])],
      [InventedRuleBook.rule("ban", weekdays: ["monday", "tuesday"])],
      [everyNight, InventedRuleBook.rule("ban")],
      [everyNight, InventedRuleBook.rule("ban", periods: [("06-14", "06-16")])],
      [InventedRuleBook.rule("ban", atNight: true, onSite: true)],
      [InventedRuleBook.rule("rods-and-bait", periods: [("06-01", "06-30")], atNight: true)],
    ] {
      #expect(try answer(on: "2027-06-15", rules: rules).nightBans == [], "\(rules)")
    }
  }

  /// The right Bank is closed by day too, or not at all.
  @Test(arguments: [(true, ""), (false, " an einem Teil des Gewässers")])
  func whereTheBanksDifferEachNamesItsOwnNights(isRightClosed: Bool, scope: String) throws {
    var rules = [InventedRuleBook.rule("ban", atNight: true, banks: ["left"])]
    if isRightClosed {
      rules.append(InventedRuleBook.rule("ban", periods: [("06-01", "06-30")], banks: ["right"]))
    }
    let water = InventedRuleBook.water(
      505, kind: "river", stretches: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: rules)
    let map = try map(of: [water], at: "2027-07-20T12:00:00+02:00")

    map.pick(try day("2027-06-15"))
    map.open(505)

    let sheet = try #require(map.openSheet)
    let nights = [
      "von Sonnenuntergang um 21:51 Uhr bis Sonnenaufgang um 5:05 Uhr verboten.",
      "von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr verboten.",
    ]
    func named(_ scope: String) -> [String] {
      zip([15, 16], nights).map { "In der Nacht zum \($0). Juni ist das Angeln\(scope) \($1)" }
    }
    #expect(sheet.answer.nightBans == named(scope))
    #expect(sheet.stretches?.stretches.first?.parts.map(\.answer.nightBans) == [named(""), []])
  }

  /// Both Banks have the night ban, and the right one is closed on Tuesdays too,
  /// such as on the day. The Water's ban ends where that of one Bank does.
  @Test func aBankClosedOnTheDayNamesItsNightsToo() throws {
    let water = InventedRuleBook.water(
      505, kind: "river", stretches: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: [
        InventedRuleBook.rule("ban", atNight: true),
        InventedRuleBook.rule("ban", weekdays: ["tuesday"], banks: ["right"]),
      ])
    let map = try map(of: [water], at: "2027-07-20T12:00:00+02:00")

    map.pick(try day("2027-06-15"))
    map.open(505)

    let sheet = try #require(map.openSheet)
    func named(_ nights: [String]) -> [String] {
      zip([15, 16], nights).map { "In der Nacht zum \($0). Juni ist das Angeln \($1) verboten." }
    }
    let ofTheOpenBank = named([
      "von Sonnenuntergang um 21:51 Uhr bis Sonnenaufgang um 5:05 Uhr",
      "von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr",
    ])
    let ofTheClosedBank = named([
      "ab Sonnenuntergang um 21:51 Uhr", "bis Sonnenaufgang um 5:05 Uhr",
    ])
    #expect(sheet.answer.nightBans == ofTheOpenBank)
    #expect(
      sheet.stretches?.stretches.first?.parts.map(\.answer.nightBans)
        == [ofTheOpenBank, ofTheClosedBank])
  }

  /// Today's Status turns with the night, and its next change says when.
  @Test func todayNamesNoNight() throws {
    let water = InventedRuleBook.water(505, rules: [InventedRuleBook.rule("ban", atNight: true)])
    let map = try map(of: [water], at: "2027-06-15T12:00:00+02:00")

    map.open(505)

    #expect(map.openSheet?.answer.nightBans == [])
  }

  // MARK: Its texts

  /// None of them speaks of now or today, which another day is not.
  @Test func theSheetSpeaksOfThePickedDayAndNotOfToday() throws {
    let rules = [
      InventedRuleBook.rule("access", text: "Immer."),
      InventedRuleBook.rule("boats", text: "Nachts.", atNight: true),
      InventedRuleBook.rule("boats", text: "Im Mai.", periods: [("05-01", "05-31")]),
    ]
    let map = try map(
      of: [InventedRuleBook.water(505, rules: rules)], at: "2027-07-20T12:00:00+02:00")
    map.pick(try day("2027-06-15"))
    map.open(505)

    let sheet = try #require(map.openSheet)
    #expect(
      sheet.answer.text
        == "Tagsüber ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt.")
    #expect(
      sheet.rules?.rules.map(\.holding) == [
        "Gilt am 15. Juni", "Gilt in der Nacht zum 16. Juni", nil,
      ])
    #expect(
      sheet.rules?.rules.map(\.nightTimes) == [
        nil, "Von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr", nil,
      ])
    #expect(sheet.fish?.tables.first?.hints == ["An diesem Tag ist keine Art in der Schonzeit."])
  }

  /// Both Banks are, each by a Rule of its own.
  @Test(arguments: [
    ("ban", "Angeln ist an diesem Tag überall verboten."),
    (
      "rods-and-bait",
      "Ruten und Köder sind an diesem Tag überall eingeschränkt, wo Angeln erlaubt ist."
    ),
  ])
  func theReasonForBothBanksSpeaksOfThePickedDay(kind: String, reason: String) throws {
    let water = InventedRuleBook.water(
      505, kind: "river", stretches: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: [
        InventedRuleBook.rule(kind, periods: [("06-01", "06-30")], banks: ["left"]),
        InventedRuleBook.rule(kind, periods: [("06-01", "07-31")], banks: ["right"]),
      ])
    let map = try map(of: [water], at: "2027-07-20T12:00:00+02:00")

    map.pick(try day("2027-06-15"))
    map.open(505)

    #expect(map.openSheet?.answer.text == reason)
  }

  /// Else a sunrise of the day after it would read as that of the day itself.
  @Test(
    arguments: [
      (nil, "Gesperrt ab Sonnenuntergang am 15. Juni um 21:52 Uhr."),
      ([("06-01", "06-15")], "Frei ab Sonnenaufgang am 16. Juni um 5:05 Uhr."),
    ] as [([(String, String)]?, String)])
  func theNextChangeNamesTheDayOfItsSunriseOrSunset(
    closed: [(String, String)]?, text: String
  ) throws {
    var rules = [InventedRuleBook.rule("ban", atNight: true)]
    if let closed { rules.append(InventedRuleBook.rule("ban", periods: closed)) }

    #expect(try answer(on: "2027-06-15", rules: rules).nextChange == text)
  }

  // MARK: The return to today

  @Test func oneTapReturnsToToday() throws {
    let map = try map(at: "2027-06-15T23:00:00+02:00")
    let today = map.dayChoice
    map.pick(try day("2027-07-03"))

    map.returnToToday()

    #expect(map.dayChoice == today)
  }

  /// Also at a time of the day at which its Status is another one than at 12:00.
  @Test func pickingTodayItselfReturnsToToday() throws {
    let water = InventedRuleBook.water(505, rules: [InventedRuleBook.rule("ban", atNight: true)])
    let map = try map(of: [water], at: "2027-06-15T23:00:00+02:00")
    map.open(505)
    let (today, sheet) = (map.dayChoice, map.openSheet)
    #expect(sheet?.look == .status(.closed))

    map.pick(try day("2027-06-15"))
    #expect(map.dayChoice == today)
    #expect(map.openSheet == sheet)

    map.pick(try day("2027-07-03"))
    map.pick(try day("2027-06-15"))
    #expect(map.dayChoice == today)
    #expect(map.openSheet == sheet)
  }

  /// Today may lie between two Seasons, in a year without Rules.
  @Test func todayCanBePickedWhereItsYearHasNoRulesToo() throws {
    let map = try map(seasons: [2027, 2029], at: "2028-06-15T12:00:00+02:00")
    map.pick(try day("2029-07-03"))
    #expect(map.dayChoice?.isPickedDay == true)

    map.pick(try day("2028-06-15"))

    #expect(map.dayChoice?.isPickedDay == false)
    #expect(map.pins.map(\.look) == [.status(.unknown)])
  }

  @Test func aPickedDayThatHasComeIsToday() throws {
    let clock = Clock(try Date("2027-07-02T23:59:59+02:00", strategy: .iso8601))
    let map = try map(of: [InventedRuleBook.water()], now: { clock.now })
    map.pick(try day("2027-07-03"))
    map.update()
    #expect(map.dayChoice?.isPickedDay == true)

    clock.now = try Date("2027-07-03T00:00:00+02:00", strategy: .iso8601)
    map.update()
    #expect(map.dayChoice?.title == "Heute")

    clock.now = try Date("2027-07-04T00:00:00+02:00", strategy: .iso8601)
    map.update()
    #expect(map.dayChoice?.title == "Heute")
  }

  @Test func theAppOpensOnTodayAgain() throws {
    let document = try InventedRuleBook.document(seasons: [2027: [Self.waterClosedInJuly]])
    let now = try day("2027-06-15")
    let launch = Launch.invented(with: document, now: { now })
    let before = MapModel(launch: launch)
    before.pick(try day("2027-07-03"))
    #expect(before.pins.map(\.look) == [.status(.closed)])

    let after = MapModel(launch: launch)

    #expect(after.dayChoice?.title == "Heute")
    #expect(after.pins.map(\.look) == [.status(.open)])
  }

  private static let waterClosedInJuly = InventedRuleBook.water(
    505,
    rules: [
      InventedRuleBook.rule("boats", text: "Nur Belly-Boote.", periods: [("06-01", "06-30")]),
      InventedRuleBook.rule("ban", periods: [("07-01", "07-31")]),
    ],
    fish: InventedRuleBook.fish([
      InventedRuleBook.species(
        "Zander", ["closedSeason": InventedRuleBook.period("07-01", "07-31")])
    ]))

  private func map(
    of waters: [[String: Any]] = [InventedRuleBook.water()], at now: String
  ) throws -> MapModel {
    let now = try Date(now, strategy: .iso8601)
    return try map(of: waters, now: { now })
  }

  private func map(
    of waters: [[String: Any]], now: @escaping @Sendable () -> Date
  ) throws -> MapModel {
    let document = try InventedRuleBook.document(seasons: [2027: waters])
    return MapModel(launch: .invented(with: document, now: now))
  }

  /// With one Water in each Season, which is open all year.
  private func map(seasons: [Int], at now: String) throws -> MapModel {
    let now = try Date(now, strategy: .iso8601)
    let waters = [InventedRuleBook.water(rules: [])]
    let document = try InventedRuleBook.document(
      seasons: Dictionary(uniqueKeysWithValues: seasons.map { ($0, waters) }))
    return MapModel(launch: .invented(with: document, now: { now }))
  }

  /// What the sheet of a Water with these Rules says first on a Picked day.
  private func answer(
    on picked: String, rules: [[String: Any]]
  ) throws -> WaterSheet.Answer {
    try answer(on: picked, seasons: [2027: InventedRuleBook.water(505, rules: rules)])
  }

  /// What the sheet of the Water 505, as each Season has it, says first on a Picked
  /// day.
  private func answer(
    on picked: String, seasons: [Int: [String: Any]]
  ) throws -> WaterSheet.Answer {
    let now = try day("2027-07-20")
    let document = try InventedRuleBook.document(seasons: seasons.mapValues { [$0] })
    let map = MapModel(launch: .invented(with: document, now: { now }))
    map.pick(try day(picked))
    map.open(505)
    return try #require(map.openSheet).answer
  }

  /// A moment of the day such as "2027-07-03" in Berlin, as the choice hands it over.
  private func day(_ day: String, at time: String = "09:30") throws -> Date {
    var style = Date.ISO8601FormatStyle(
      timeZone: try #require(TimeZone(identifier: "Europe/Berlin")))
    style = style.year().month().day().time(includingFractionalSeconds: false)
    return try Date("\(day)T\(time):00", strategy: style)
  }
}
