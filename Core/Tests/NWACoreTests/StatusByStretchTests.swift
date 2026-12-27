import Foundation
import NWACore
import Testing

/// The Status of a Water that is made up of Stretches, and of each Stretch and
/// Bank of it.
@Suite("The Status by Stretch and Bank")
struct StatusByStretchTests {
  // MARK: Which Rules make it

  @Test(
    "two Banks with different periods have a Status each, and the Water follows from both",
    arguments: [
      ("2027-01-01T00:00:00+01:00", [.closed, .closed], .closed),
      ("2027-04-30T23:59:59+02:00", [.closed, .closed], .closed),
      ("2027-05-01T00:00:00+02:00", [.closed, .open], .limited),
      ("2027-06-30T23:59:59+02:00", [.closed, .open], .limited),
      ("2027-07-01T00:00:00+02:00", [.open, .open], .open),
      ("2027-10-31T23:59:59+01:00", [.open, .open], .open),
      ("2027-11-01T00:00:00+01:00", [.closed, .open], .limited),
      ("2027-12-31T23:59:59+01:00", [.closed, .open], .limited),
    ] as [(String, [Status], Status)])
  func twoBanksWithDifferentPeriods(moment: String, banks: [Status], status: Status) throws {
    let water = try waterWithTwoBanks(at: moment)

    #expect(water.partReports.map(\.bank) == [.left, .right])
    #expect(water.partReports.map(\.report.status) == banks)
    #expect(water.statusReport?.status == status)
  }

  @Test(
    "the Water has the Status that its Stretches share, and is limited where they differ",
    arguments: [
      ([.open], .open), ([.limited], .limited), ([.closed], .closed),
      ([.open, .open], .open), ([.limited, .limited], .limited), ([.closed, .closed], .closed),
      ([.open, .limited], .limited), ([.open, .closed], .limited), ([.limited, .closed], .limited),
      ([.closed, .closed, .open], .limited), ([.open, .limited, .closed], .limited),
    ] as [([Status], Status)])
  func theStatusOfTheWaterFollowsFromItsStretches(stretches: [Status], status: Status) throws {
    let water = try water(withStretches: stretches)

    #expect(water.partReports.map(\.report.status) == stretches)
    #expect(water.statusReport?.status == status)
  }

  @Test func aRuleForTheWholeWaterHoldsAtEachStretchBesideThoseOfItsOwn() throws {
    let stretches = [
      InventedRuleBook.stretch("Obere Strecke", banks: ["left", "right"]),
      InventedRuleBook.stretch("Untere Strecke"),
    ]
    let rules = [
      InventedRuleBook.rule(periods: [("10-15", "03-15")]),
      InventedRuleBook.rule(
        periods: [("10-15", "06-01")], stretches: ["Obere Strecke"], banks: ["left"]),
      InventedRuleBook.rule(
        "rods-and-bait", periods: [("03-16", "05-15")], stretches: ["Untere Strecke"]),
    ]

    for (day, parts, status) in [
      ("2027-03-15", [.closed, .closed, .closed], .closed),
      ("2027-03-16", [.closed, .open, .limited], .limited),
      ("2027-05-16", [.closed, .open, .open], .limited),
      ("2027-06-02", [.open, .open, .open], .open),
      ("2027-10-15", [.closed, .closed, .closed], .closed),
    ] as [(String, [Status], Status)] {
      let water = try water(of: stretches, rules: rules, at: "\(day)T12:00:00+02:00")
      #expect(water.partReports.map(\.report.status) == parts, "\(day)")
      #expect(water.statusReport?.status == status, "\(day)")
    }
  }

  @Test func aRuleForABankAloneHoldsAtThatBankOfEachStretch() throws {
    let water = try water(
      of: ["Obere Strecke", "Untere Strecke"].map {
        InventedRuleBook.stretch($0, banks: ["east", "west"])
      }, rules: [InventedRuleBook.rule(periods: [("06-01", "06-30")], banks: ["west"])])

    #expect(
      water.partReports.map(\.stretch.name) == [
        "Obere Strecke", "Obere Strecke", "Untere Strecke", "Untere Strecke",
      ])
    #expect(water.partReports.map(\.bank) == [.east, .west, .east, .west])
    #expect(water.partReports.map(\.report.status) == [.open, .closed, .open, .closed])
  }

  @Test func aWaterWithoutStretchesOrRulesListsNone() throws {
    #expect(try water(of: [], rules: [InventedRuleBook.rule()]).partReports.isEmpty)
    #expect(try water(of: [InventedRuleBook.stretch()], rules: nil).partReports.isEmpty)
    #expect(
      try water(
        of: [InventedRuleBook.stretch()], rules: [], at: "2028-06-15T12:00:00+02:00"
      ).partReports.isEmpty)
  }

  // MARK: A Stretch closed all year

  @Test(
    "a Stretch closed all year does not count, unless it is the whole Water",
    arguments: [
      ([.open], .open), ([.limited], .limited), ([.closed], .closed),
      ([.open, .closed], .limited), ([], .closed),
    ] as [([Status], Status)])
  func aStretchClosedAllYearDoesNotCount(others: [Status], status: Status) throws {
    let allYear = InventedRuleBook.rule(stretches: ["Am Wehr"])
    let water = try water(
      withStretches: others, and: [InventedRuleBook.stretch("Am Wehr")], rules: [allYear])

    #expect(water.partReports.map(\.report.status) == others + [.closed])
    #expect(water.statusReport?.status == status)
  }

  @Test func aBankClosedAllYearDoesNotCountEither() throws {
    let water = try water(
      of: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: [InventedRuleBook.rule(banks: ["left"])])

    #expect(water.partReports.map(\.report.status) == [.closed, .open])
    #expect(water.statusReport?.status == .open)
  }

  @Test func whereEachStretchIsClosedAllYearSoIsTheWater() throws {
    let water = try water(
      of: ["Obere Strecke", "Untere Strecke"].map { InventedRuleBook.stretch($0) },
      rules: [
        InventedRuleBook.rule(stretches: ["Obere Strecke"]),
        InventedRuleBook.rule(stretches: ["Untere Strecke"]),
      ])

    #expect(water.statusReport?.status == .closed)
    #expect(water.statusReport?.nextChange == nil)
  }

  /// The other Stretch is open. In the first cases the ban leaves no day of the
  /// year out, in the others it is closed on 15 June alone or for longer.
  @Test(
    "what closes a Stretch all year",
    arguments: [
      ([[("01-01", "12-31")]], nil, false, .open), ([[("03-16", "03-15")]], nil, false, .open),
      ([[("01-01", "06-30")], [("07-01", "12-31")]], nil, false, .open),
      ([[("01-01", "12-30")]], nil, false, .limited),
      ([[("01-01", "06-30")], [("07-02", "12-31")]], nil, false, .limited),
      ([[("01-01", "12-31")]], ["tuesday"], false, .limited),
      ([[("01-01", "12-31")]], nil, true, .limited),
    ] as [([[(String, String)]], [String]?, Bool, Status)])
  func whatClosesAStretchAllYear(
    bans: [[(String, String)]], weekdays: [String]?, atNight: Bool, status: Status
  ) throws {
    let water = try water(
      of: [InventedRuleBook.stretch("Am Wehr"), InventedRuleBook.stretch("Untere Strecke")],
      rules: bans.map {
        InventedRuleBook.rule(
          periods: $0, weekdays: weekdays, atNight: atNight, stretches: ["Am Wehr"])
      }, at: "2027-06-15T23:00:00+02:00")

    #expect(water.partReports.map(\.report.status) == [.closed, .open])
    #expect(water.statusReport?.status == status)
  }

  // MARK: The reason

  @Test(
    "where the Stretches differ, the reason says where fishing is allowed",
    arguments: [
      ([.open, .closed], "Angeln ist nur hier erlaubt: Strecke 1."),
      (
        [.open, .closed, .open, .open],
        "Angeln ist nur hier erlaubt: Strecke 1, Strecke 3 und Strecke 4."
      ),
      (
        [.closed, .limited, .open],
        "Angeln ist nur hier erlaubt: Strecke 2 (eingeschränkt) und Strecke 3."
      ),
      ([.closed, .limited], "Angeln ist nur hier erlaubt: Strecke 2 (eingeschränkt)."),
      (
        [.limited, .open, .limited],
        "Ohne zeitweise Einschränkung ist das Angeln nur hier erlaubt: Strecke 2."
      ),
    ] as [([Status], String)])
  func whereTheStretchesDifferTheReasonNamesThem(stretches: [Status], reason: String) throws {
    #expect(try water(withStretches: stretches).statusReport?.reason == reason)
  }

  @Test(
    "the reason names a Bank where the other one differs",
    arguments: [
      (
        ["left", "right"], "ban", ["left"], "Angeln ist nur hier erlaubt: Badeufer (rechtes Ufer)."
      ),
      (
        ["left", "right"], "rods-and-bait", ["right"],
        "Ohne zeitweise Einschränkung ist das Angeln nur hier erlaubt: Badeufer (linkes Ufer)."
      ),
      (["north", "south"], "ban", ["south"], "Angeln ist nur hier erlaubt: Badeufer (Nordufer)."),
      (["west", "east"], "ban", ["west"], "Angeln ist nur hier erlaubt: Badeufer (Ostufer)."),
      (["west", "east"], "ban", ["east"], "Angeln ist nur hier erlaubt: Badeufer (Westufer)."),
      (["north", "south"], "ban", ["north"], "Angeln ist nur hier erlaubt: Badeufer (Südufer)."),
    ] as [([String], String, [String], String)])
  func theReasonNamesABank(
    banks: [String], kind: String, ofBanks: [String], reason: String
  ) throws {
    let water = try water(
      of: [InventedRuleBook.stretch("Badeufer", banks: banks)],
      rules: [InventedRuleBook.rule(kind, periods: [("06-01", "06-30")], banks: ofBanks)])

    #expect(water.statusReport?.reason == reason)
  }

  /// No Rule tells the Banks apart. The reason names their Stretch because
  /// another one is closed.
  @Test(
    "two Banks that are alike are the whole Stretch, but one alone never is",
    arguments: [(["left", "right"], "Badeufer"), (["left"], "Badeufer (linkes Ufer)")])
  func theReasonNamesAStretchWithoutItsBanksWhereTheyAreAlike(
    banks: [String], name: String
  ) throws {
    let water = try water(
      of: [
        InventedRuleBook.stretch("Badeufer", banks: banks), InventedRuleBook.stretch("Bucht"),
      ],
      rules: [InventedRuleBook.rule(periods: [("06-01", "06-30")], stretches: ["Bucht"])])

    #expect(water.statusReport?.reason == "Angeln ist nur hier erlaubt: \(name).")
  }

  @Test func whereBothBanksAreAllowedButOneIsLimitedTheReasonNamesEach() throws {
    let water = try water(
      of: [
        InventedRuleBook.stretch("Obere Strecke", banks: ["left", "right"]),
        InventedRuleBook.stretch("Bucht"),
      ],
      rules: [
        InventedRuleBook.rule(
          "rods-and-bait", periods: [("06-01", "06-30")], stretches: ["Obere Strecke"],
          banks: ["left"]),
        InventedRuleBook.rule(periods: [("06-01", "06-30")], stretches: ["Bucht"]),
      ])

    #expect(
      water.statusReport?.reason
        == "Angeln ist nur hier erlaubt: Obere Strecke (linkes Ufer, eingeschränkt) "
        + "und Obere Strecke (rechtes Ufer).")
  }

  /// A sign at a closed Stretch says nothing about the others.
  @Test(arguments: [("Strecke 1", true), ("Strecke 2", false), (nil, true)])
  func aStretchWhereASignDecidesTooIsNeverPlainlyAllowed(
    stretch: String?, isNamed: Bool
  ) throws {
    let sign = InventedRuleBook.rule(onSite: true, stretches: stretch.map { [$0] })
    let water = try water(withStretches: [.open, .closed], rules: [sign])

    #expect(
      water.statusReport?.reason == "Angeln ist nur hier erlaubt: Strecke 1"
        + (isNamed ? ", es sei denn, ein Schild am Gewässer sagt etwas anderes." : "."))
  }

  /// In the first case the whole Water has a ban that ends before that of a
  /// Bank, in the second each Bank has one with the same dates.
  @Test(
    "where a ban with the same times closes each Stretch, it is the reason",
    arguments: [
      (nil, ("05-01", "06-30"), ("06-01", "07-31"), "vom 1. Mai bis 30. Juni verboten."),
      (["left"], ("06-01", "06-30"), ("06-01", "06-30"), "vom 1. Juni bis 30. Juni verboten."),
      (["left"], ("06-01", "06-30"), ("06-01", "07-31"), "zurzeit überall verboten."),
    ] as [([String]?, (String, String), (String, String), String)])
  func whereABanClosesEachStretchItIsTheReason(
    banks: [String]?, first: (String, String), second: (String, String), reason: String
  ) throws {
    let water = try water(
      of: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: [
        InventedRuleBook.rule(periods: [first], banks: banks),
        InventedRuleBook.rule(periods: [second], banks: ["right"]),
      ])

    #expect(water.statusReport?.reason == "Angeln ist \(reason)")
  }

  @Test func whereEachStretchHasALimitOfItsOwnTheReasonNamesNone() throws {
    let water = try water(
      of: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: [
        InventedRuleBook.rule("rods-and-bait", periods: [("06-01", "06-30")], banks: ["left"]),
        InventedRuleBook.rule("rods-and-bait", periods: [("06-01", "07-31")], banks: ["right"]),
      ])

    #expect(
      water.statusReport?.reason
        == "Ruten und Köder sind zurzeit überall eingeschränkt, wo Angeln erlaubt ist.")
  }

  @Test(
    "the reason names the Stretches closed all year, unless another one is closed too",
    arguments: [
      (
        [.open], nil,
        "Zurzeit ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt; "
          + "das ganze Jahr gesperrt: Am Wehr und Altarm."
      ),
      (
        [.open], true,
        "Zurzeit ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt, "
          + "es sei denn, ein Schild am Gewässer sagt etwas anderes; "
          + "das ganze Jahr gesperrt: Am Wehr und Altarm."
      ),
      (
        [.limited], nil,
        "Ruten und Köder sind vom 1. Juni bis 30. Juni eingeschränkt; "
          + "das ganze Jahr gesperrt: Am Wehr und Altarm."
      ),
      (
        [.open, .limited], nil,
        "Ohne zeitweise Einschränkung ist das Angeln nur hier erlaubt: Strecke 1; "
          + "das ganze Jahr gesperrt: Am Wehr und Altarm."
      ),
      (
        [.open, .limited], true,
        "Ohne zeitweise Einschränkung ist das Angeln nur hier erlaubt: Strecke 1, "
          + "es sei denn, ein Schild am Gewässer sagt etwas anderes; "
          + "das ganze Jahr gesperrt: Am Wehr und Altarm."
      ),
      ([.closed], nil, "Angeln ist vom 1. Juni bis 30. Juni verboten."),
      ([.open, .closed], nil, "Angeln ist nur hier erlaubt: Strecke 1."),
      (
        [.open, .limited, .closed], nil,
        "Angeln ist nur hier erlaubt: Strecke 1 und Strecke 2 (eingeschränkt)."
      ),
    ] as [([Status], Bool?, String)])
  func theReasonNamesTheStretchesClosedAllYear(
    others: [Status], hasSign: Bool?, reason: String
  ) throws {
    let water = try water(
      withStretches: others,
      and: ["Am Wehr", "Altarm"].map { InventedRuleBook.stretch($0) },
      rules: [
        InventedRuleBook.rule(stretches: ["Am Wehr", "Altarm"]),
        InventedRuleBook.rule("boats", onSite: hasSign),
      ])

    #expect(water.statusReport?.reason == reason)
  }

  @Test func eachBankHasAReasonOfItsOwn() throws {
    let water = try water(
      of: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: [
        InventedRuleBook.rule(periods: [("06-01", "06-30")], banks: ["left"]),
        InventedRuleBook.rule(onSite: true, banks: ["left"]),
      ])

    #expect(
      water.partReports.map(\.report.reason) == [
        "Angeln ist vom 1. Juni bis 30. Juni verboten.",
        "Zurzeit ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt.",
      ])
  }

  // MARK: The next change

  @Test(
    "the Water changes where its own Status does, and each Bank where its own does",
    arguments: [
      (
        "2027-01-01T12:00:00+01:00", "Eingeschränkt ab 1. Mai.",
        ["Frei ab 1. Juli.", "Frei ab 1. Mai."]
      ),
      ("2027-05-01T12:00:00+02:00", "Frei ab 1. Juli.", ["Frei ab 1. Juli.", nil]),
      (
        "2027-07-01T12:00:00+02:00", "Eingeschränkt ab 1. November.",
        ["Gesperrt ab 1. November.", nil]
      ),
      ("2027-11-01T12:00:00+01:00", nil, [nil, nil]),
    ] as [(String, String?, [String?])])
  func theWaterAndEachBankHaveANextChange(moment: String, ofWater: String?, ofBanks: [String?])
    throws
  {
    let water = try waterWithTwoBanks(at: moment)

    #expect(water.statusReport?.nextChange?.text == ofWater)
    #expect(water.partReports.map(\.report.nextChange?.text) == ofBanks)
  }

  /// One Stretch opens on the day on which the other one closes.
  @Test func aChangeOfTheStretchesThatLeavesTheWaterLimitedIsNoneOfIts() throws {
    let water = try water(
      of: ["Obere Strecke", "Untere Strecke"].map { InventedRuleBook.stretch($0) },
      rules: [
        InventedRuleBook.rule(periods: [("06-01", "06-30")], stretches: ["Obere Strecke"]),
        InventedRuleBook.rule(periods: [("07-01", "07-31")], stretches: ["Untere Strecke"]),
      ])

    let change = try #require(water.statusReport?.nextChange)
    #expect(change.moment == (try Date("2027-08-01T00:00:00+02:00", strategy: .iso8601)))
    #expect(change.status == .open)
    #expect(change.cause == .date)
  }

  /// 15 June 2027 is a Tuesday. In the third case the other Bank is closed by
  /// date already, and in the last one it closes by date on that day.
  @Test(
    "a change by weekday says whether it is one of the whole Water",
    arguments: [
      (
        "14", nil, .limited, .weekday,
        "Eingeschränkt ab Dienstag, 15. Juni, denn dienstags gilt an einem Teil ein Verbot."
      ),
      (
        "15", nil, .open, .weekday,
        "Frei ab Mittwoch, 16. Juni, denn das Verbot an einem Teil gilt dienstags."
      ),
      (
        "14", ("06-01", "06-30"), .closed, .weekday,
        "Gesperrt ab Dienstag, 15. Juni, denn dienstags gilt an einem Teil ein Verbot."
      ),
      ("14", ("06-15", "06-30"), .closed, .date, "Gesperrt ab 15. Juni."),
    ] as [(String, (String, String)?, Status, NextChange.Cause, String)])
  func aChangeByWeekday(
    day: String, otherBan: (String, String)?, status: Status, cause: NextChange.Cause, text: String
  ) throws {
    let others = otherBan.map { [InventedRuleBook.rule(periods: [$0], banks: ["right"])] }
    let water = try water(
      of: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: [InventedRuleBook.rule(weekdays: ["tuesday"], banks: ["left"])] + (others ?? []),
      at: "2027-06-\(day)T12:00:00+02:00")

    let change = try #require(water.statusReport?.nextChange)
    #expect(change.status == status)
    #expect(change.cause == cause)
    #expect(change.text == text)
  }

  @Test func aLimitByWeekdayAtABankSaysSoToo() throws {
    let rule = InventedRuleBook.rule("rods-and-bait", weekdays: ["tuesday"], banks: ["left"])

    for (day, text) in [
      (
        "14",
        "Eingeschränkt ab Dienstag, 15. Juni, denn dienstags gilt an einem Teil eine Einschränkung."
      ),
      ("15", "Frei ab Mittwoch, 16. Juni, denn die Einschränkung an einem Teil gilt dienstags."),
    ] {
      let water = try water(
        of: [InventedRuleBook.stretch(banks: ["left", "right"])], rules: [rule],
        at: "2027-06-\(day)T12:00:00+02:00")
      #expect(water.statusReport?.nextChange?.text == text)
      #expect(
        water.partReports.map(\.report.nextChange?.text) == [
          text.replacing(" an einem Teil", with: ""), nil,
        ])
    }
  }

  /// A Stretch closed all year is no Part that the text would have to leave out.
  @Test func aWeekdayOfEachStretchThatCountsIsOneOfTheWholeWater() throws {
    let water = try water(
      of: ["Am Wehr", "Obere Strecke", "Untere Strecke"].map { InventedRuleBook.stretch($0) },
      rules: [
        InventedRuleBook.rule(stretches: ["Am Wehr"]),
        InventedRuleBook.rule(weekdays: ["wednesday"], stretches: ["Obere Strecke"]),
        InventedRuleBook.rule(weekdays: ["wednesday"], stretches: ["Untere Strecke"]),
      ])

    #expect(
      water.statusReport?.nextChange?.text
        == "Gesperrt ab Mittwoch, 16. Juni, denn mittwochs gilt ein Verbot.")
  }

  /// The published times are those of the tests on the night.
  @Test func aBankClosedAtNightChangesTheWaterAtSunsetAndSunrise() throws {
    let rules = [InventedRuleBook.rule(atNight: true, banks: ["left"])]

    for (time, text) in [
      ("12:00", "Eingeschränkt ab Sonnenuntergang um 21:52 Uhr."),
      ("23:00", "Frei ab Sonnenaufgang um 5:05 Uhr."),
    ] {
      let water = try water(
        of: [InventedRuleBook.stretch(banks: ["left", "right"])], rules: rules,
        at: "2027-06-15T\(time):00+02:00")
      #expect(water.statusReport?.nextChange?.text == text)
    }
  }

  /// A Water whose left Bank is closed from 1 November to 30 June, and its right
  /// one from 1 January to 30 April.
  private func waterWithTwoBanks(at moment: String) throws -> WaterAtMoment {
    try water(
      of: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: [
        InventedRuleBook.rule(periods: [("11-01", "06-30")], banks: ["left"]),
        InventedRuleBook.rule(periods: [("01-01", "04-30")], banks: ["right"]),
      ], at: moment)
  }

  /// A Water whose Stretches have the Status given on 15 June 2027 through Rules
  /// that hold in June, named "Strecke 1" and so on, and others with their Rules.
  private func water(
    withStretches stretches: [Status], and others: [[String: Any]] = [],
    rules: [[String: Any]] = []
  ) throws -> WaterAtMoment {
    let named = stretches.enumerated().map { ("Strecke \($0.offset + 1)", $0.element) }
    let kinds = [Status.closed: "ban", .limited: "rods-and-bait"]
    return try water(
      of: named.map { InventedRuleBook.stretch($0.0) } + others,
      rules: rules
        + named.compactMap { name, status in
          kinds[status].map {
            InventedRuleBook.rule($0, periods: [("06-01", "06-30")], stretches: [name])
          }
        })
  }

  private func water(
    of stretches: [[String: Any]], rules: [[String: Any]]?,
    at moment: String = "2027-06-15T12:00:00+02:00"
  ) throws -> WaterAtMoment {
    let water = InventedRuleBook.water(505, kind: "river", stretches: stretches, rules: rules)
    let moment = try Date(moment, strategy: .iso8601)
    return try #require(try InventedRuleBook.ruleBook(of: [water]).water(505, at: moment))
  }
}
