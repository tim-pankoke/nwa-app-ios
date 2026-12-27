import Foundation
import NWACore
import Testing

@Suite("The sheet of a Water")
struct WaterSheetTests {
  @Test func itNamesTheWaterWithItsNumberAndKind() throws {
    let sheet = try sheet(of: InventedRuleBook.water(505, name: "Mustersee"))

    #expect(sheet.name == "Mustersee")
    #expect(sheet.numberAndKind == "Nr. 505 · Stillgewässer")
  }

  // MARK: The answer

  @Test func itSaysWhetherFishingIsAllowedWhyAndUntilWhen() throws {
    let sheet = try sheet(
      withRules: [InventedRuleBook.rule("ban", periods: [("06-01", "06-30")])],
      at: "2027-06-15T12:00:00+02:00")

    #expect(sheet.look == .status(.closed))
    #expect(sheet.answer.title == "Gesperrt")
    #expect(sheet.answer.text == "Angeln ist vom 1. Juni bis 30. Juni verboten.")
    #expect(sheet.answer.nextChange == "Frei ab 1. Juli.")
    #expect(sheet.answer.link == nil)
  }

  /// By day it says when the ban at night begins.
  @Test(arguments: [
    (
      "2027-06-15T12:00:00+02:00", WaterPin.Look.status(.open), "Frei",
      "Gesperrt ab Sonnenuntergang um 21:52 Uhr."
    ),
    (
      "2027-06-15T23:00:00+02:00", .status(.closed), "Gesperrt",
      "Frei ab Sonnenaufgang um 5:05 Uhr."
    ),
  ])
  func whereTheNightIsBannedItSaysWhenThatChanges(
    moment: String, look: WaterPin.Look, title: String, nextChange: String
  ) throws {
    let sheet = try sheet(withRules: [InventedRuleBook.rule("ban", atNight: true)], at: moment)

    #expect(sheet.look == look)
    #expect(sheet.answer.title == title)
    #expect(sheet.answer.nextChange == nextChange)
  }

  @Test(arguments: [
    ("ban", "Gesperrt"), ("rods-and-bait", "Eingeschränkt"), ("boats", "Frei"),
  ])
  func itSaysWhereTheSeasonHasNoChangeLeft(kind: String, title: String) throws {
    let sheet = try sheet(
      withRules: [InventedRuleBook.rule(kind, periods: [("06-01", "12-31")])],
      at: "2027-06-15T12:00:00+02:00")

    #expect(sheet.answer.title == title)
    #expect(sheet.answer.nextChange == "Das bleibt bis zum Ende der Saison 2027 so.")
  }

  /// Without Rules there is nothing to say about a change, and none to list.
  @Test func whereTheRulesAreNotEnteredItSaysSo() throws {
    let sheet = try sheet(withRules: nil, at: "2027-06-15T12:00:00+02:00")

    #expect(sheet.look == .status(.unknown))
    #expect(sheet.answer.title == "Status unbekannt")
    #expect(sheet.answer.text.hasPrefix("Die Regeln dieses Gewässers sind in der App noch nicht"))
    #expect(sheet.answer.nextChange == nil)
    #expect(sheet.rules == nil)
  }

  @Test func inAYearWithoutARuleBookItShowsNoRulesOfAnotherOne() throws {
    let sheet = try sheet(
      withRules: [InventedRuleBook.rule()], at: "2026-12-27T12:00:00+01:00")

    #expect(sheet.look == .status(.unknown))
    #expect(sheet.answer.text == "Die App hat für 2026 keine Regeln, es gilt der Erlaubnisschein.")
    #expect(sheet.answer.nextChange == nil)
    #expect(sheet.rules == nil)
  }

  @Test func atACanalWaterItSaysThatTheAVNIssuesThePermitAndMakesTheRules() throws {
    let sheet = try sheet(of: InventedRuleBook.water(kind: "canal"))

    #expect(sheet.numberAndKind == "Nr. 505 · Kanalstrecke")
    #expect(sheet.look == .canal)
    #expect(sheet.answer.title == "Hier gelten die Regeln des AVN")
    #expect(
      sheet.answer.text
        == "An den Kanalstrecken gibt der Anglerverband Niedersachsen (AVN) den Erlaubnisschein aus und macht die Regeln, nicht die NWA."
    )
    #expect(sheet.answer.nextChange == nil)
    #expect(sheet.answer.link?.title == "Regeln des AVN")
    #expect(
      sheet.answer.link?.address.absoluteString
        == "https://www.av-nds.de/angeln/verbandsgewaesser/mittellandkanal")
    #expect(sheet.rules == nil)
  }

  /// The validation refuses a document that has some.
  @Test func atACanalWaterItShowsNoRulesAlsoWhereSomeAreEntered() throws {
    let sheet = try sheet(
      of: InventedRuleBook.water(kind: "canal", rules: [InventedRuleBook.rule()]))

    #expect(sheet.look == .canal)
    #expect(sheet.rules == nil)
  }

  // MARK: The Rules

  /// An On-site Rule is not among them, since no date decides whether it holds.
  @Test func itListsTheRulesOfTheYearThoseThatHoldOnTheDayFirst() throws {
    let rules = [
      InventedRuleBook.rule("ban", text: "Im Winter.", periods: [("10-15", "03-15")]),
      InventedRuleBook.rule("ban", text: "Nach Schild.", onSite: true),
      InventedRuleBook.rule("access", text: "Immer."),
      InventedRuleBook.rule("ban", text: "Mittwochs.", weekdays: ["wednesday"]),
      InventedRuleBook.rule("boats", text: "Im Sommer.", periods: [("06-01", "08-31")]),
    ]

    // A Tuesday.
    let list = try #require(try sheet(withRules: rules, at: "2027-06-15T12:00:00+02:00").rules)

    #expect(list.title == "Regeln 2027")
    #expect(list.hint == nil)
    #expect(
      list.rules.map(\.text) == [
        "Immer.", "Im Sommer.", "Im Winter.", "Nach Schild.", "Mittwochs.",
      ])
    #expect(list.rules.map(\.holding) == ["Gilt heute", "Gilt heute", nil, nil, nil])
    #expect(list.rules.allSatisfy { $0.nightTimes == nil })
  }

  @Test(
    "each Rule is listed with its dates",
    arguments: [
      (nil, nil, "Ganzjährig"),
      ([("02-15", "03-15")], nil, "15. Februar bis 15. März"),
      ([("10-15", "03-15")], nil, "15. Oktober bis 15. März"),
      ([("05-01", "05-01")], nil, "1. Mai"),
      (
        [("01-01", "03-15"), ("10-01", "12-31")], nil,
        "1. Januar bis 15. März, 1. Oktober bis 31. Dezember"
      ),
      (nil, ["sunday", "monday"], "Montags und sonntags"),
      ([("11-01", "12-31")], ["tuesday"], "Dienstags, 1. November bis 31. Dezember"),
    ] as [([(String, String)]?, [String]?, String)])
  func eachRuleIsListedWithItsDates(
    periods: [(String, String)]?, weekdays: [String]?, times: String
  ) throws {
    let rule = InventedRuleBook.rule("ban", periods: periods, weekdays: weekdays)

    let sheet = try sheet(withRules: [rule], at: "2027-06-15T12:00:00+02:00")

    #expect(sheet.rules?.rules.map(\.times) == [times])
  }

  @Test(
    "a Rule that holds at night only is listed with the times of the night",
    arguments: [
      // The coming night by day, and else the one it is.
      (
        "2027-06-15T12:00:00+02:00",
        "Von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr"
      ),
      (
        "2027-06-15T23:00:00+02:00",
        "Von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr"
      ),
      (
        "2027-06-16T02:00:00+02:00",
        "Von Sonnenuntergang um 21:52 Uhr bis Sonnenaufgang um 5:05 Uhr"
      ),
      ("2027-06-30T12:00:00+02:00", "Von Sonnenuntergang um 21:54 Uhr bis Mitternacht"),
      ("2027-07-01T02:00:00+02:00", nil),
    ])
  func aRuleAtNightIsListedWithTheTimesOfTheNight(moment: String, tonight: String?) throws {
    let rules = [
      InventedRuleBook.rule("ban", periods: [("05-01", "06-30")], atNight: true),
      InventedRuleBook.rule("ban", periods: [("12-01", "12-31")], atNight: true),
      InventedRuleBook.rule("ban", atNight: true, onSite: true),
      InventedRuleBook.rule("boats", weekdays: ["monday"], atNight: true),
    ]

    let list = try #require(try sheet(withRules: rules, at: moment).rules)

    #expect(
      list.rules.map(\.times) == [
        "Nachts, 1. Mai bis 30. Juni", "Nachts, 1. Dezember bis 31. Dezember", "Nachts",
        "Montags nachts",
      ])
    #expect(list.rules.map(\.nightTimes) == [tonight, nil, nil, nil])
    #expect(
      list.rules.map(\.holding) == [tonight == nil ? nil : "Gilt heute Nacht", nil, nil, nil])
  }

  /// The app has no Rules for the morning after it.
  @Test func onTheLastDayOfTheSeasonTheListedNightEndsAtMidnight() throws {
    let rules = [InventedRuleBook.rule("ban", atNight: true)]

    let list = try #require(try sheet(withRules: rules, at: "2027-12-31T12:00:00+01:00").rules)

    #expect(list.rules.map(\.nightTimes) == ["Von Sonnenuntergang um 16:24 Uhr bis Mitternacht"])
  }

  /// No date decides whether one holds, so the sheet does not say that it does.
  @Test func anOnSiteRuleIsMarkedWithTheRequestToHeedTheSigns() throws {
    let rules = [
      InventedRuleBook.rule("ban", onSite: true),
      InventedRuleBook.rule("ban", periods: [("06-01", "06-30")], onSite: true),
      InventedRuleBook.rule("ban"),
    ]

    let list = try #require(try sheet(withRules: rules, at: "2027-06-15T12:00:00+02:00").rules)

    #expect(list.rules.map(\.times) == ["Ganzjährig", nil, "1. Juni bis 30. Juni"])
    #expect(list.rules.map(\.holding) == ["Gilt heute", nil, nil])
    let signs = "Regel vor Ort: Bitte die Schilder am Gewässer beachten."
    #expect(list.rules.map(\.signs) == [nil, signs, signs])
  }

  @Test func aRuleShowsItsNoteWhereItHasOne() throws {
    let rules = [
      InventedRuleBook.rule(note: "Der Erlaubnisschein nennt den 1. Mai."), InventedRuleBook.rule(),
    ]

    let list = try #require(try sheet(withRules: rules, at: "2027-06-15T12:00:00+02:00").rules)

    #expect(list.rules.map(\.note) == ["Der Erlaubnisschein nennt den 1. Mai.", nil])
  }

  @Test func whereAWaterHasNoRulesOfItsOwnTheListSaysSo() throws {
    let sheet = try sheet(withRules: [], at: "2027-06-15T12:00:00+02:00")

    #expect(sheet.answer.title == "Frei")
    #expect(sheet.rules?.rules == [])
    #expect(
      sheet.rules?.hint
        == "Dieses Gewässer hat keine eigenen Regeln. Es gelten die allgemeinen des Erlaubnisscheins."
    )
  }

  // MARK: Stretches and Banks

  @Test func itListsEachStretchWithItsDescriptionStatusAndRules() throws {
    let sheet = try sheet(
      withRules: [
        InventedRuleBook.rule(
          text: "Im Juni.", periods: [("06-01", "06-30")], stretches: ["Obere Strecke"]),
        InventedRuleBook.rule("boats", text: "An beiden.", stretches: ["Obere Strecke", "Bucht"]),
      ],
      at: [
        InventedRuleBook.stretch("Obere Strecke", description: "Vom Wehr bis zur Steinbrücke."),
        InventedRuleBook.stretch("Bucht", description: "Hinter dem Steg."),
      ])

    let list = try #require(sheet.stretches)
    #expect(list.title == "Regeln 2027 nach Strecke")
    #expect(list.stretches.map(\.name) == ["Obere Strecke", "Bucht"])
    #expect(
      list.stretches.map(\.description) == ["Vom Wehr bis zur Steinbrücke.", "Hinter dem Steg."])
    #expect(list.stretches.map { $0.parts.map(\.bank) } == [[nil], [nil]])
    #expect(
      list.stretches.map { $0.parts.map(\.look) } == [[.status(.closed)], [.status(.open)]])
    #expect(list.stretches.map { $0.parts.map(\.answer.title) } == [["Gesperrt"], ["Frei"]])
    #expect(
      list.stretches.map { $0.parts.map(\.answer.text) } == [
        ["Angeln ist vom 1. Juni bis 30. Juni verboten."],
        ["Zurzeit ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt."],
      ])
    #expect(
      list.stretches.map { $0.parts.map(\.answer.nextChange) } == [
        ["Frei ab 1. Juli."], ["Das bleibt bis zum Ende der Saison 2027 so."],
      ])
    #expect(
      list.stretches.map { $0.rules.map(\.text) } == [["Im Juni.", "An beiden."], ["An beiden."]])
    #expect(list.stretches.allSatisfy { $0.parts.allSatisfy(\.rules.isEmpty) })
    #expect(sheet.look == .status(.limited))
    #expect(sheet.answer.text == "Angeln ist nur hier erlaubt: Bucht.")
  }

  /// The Rules of one Bank are listed with it, and those of both with the Stretch.
  @Test func itListsTheStatusAndTheRulesByBank() throws {
    let sheet = try sheet(
      withRules: [
        InventedRuleBook.rule(
          "boats", text: "Links im Mai.", periods: [("05-01", "05-31")], banks: ["left"]),
        InventedRuleBook.rule(
          text: "Links im Juni.", periods: [("06-01", "06-30")], banks: ["left"]),
        InventedRuleBook.rule("boats", text: "Beide.", banks: ["left", "right"]),
        InventedRuleBook.rule("access", text: "Die Strecke.", stretches: ["Obere Strecke"]),
      ],
      at: [InventedRuleBook.stretch("Obere Strecke", banks: ["left", "right"])])

    let list = try #require(sheet.stretches)
    let stretch = try #require(list.stretches.first)
    #expect(list.title == "Regeln 2027 nach Strecke und Ufer")
    #expect(
      stretch.parts.map(\.bank) == [
        "Linkes Ufer (flussabwärts gesehen)", "Rechtes Ufer (flussabwärts gesehen)",
      ])
    #expect(stretch.parts.map(\.look) == [.status(.closed), .status(.open)])
    #expect(
      stretch.parts.map { $0.rules.map(\.text) } == [["Links im Juni.", "Links im Mai."], []])
    #expect(stretch.parts.first?.rules.map(\.holding) == ["Gilt heute", nil])
    #expect(stretch.rules.map(\.text) == ["Beide.", "Die Strecke."])
    #expect(sheet.rules == nil)
  }

  @Test func aBankNamedByTheCompassNeedsNoDirectionOfTheWater() throws {
    let sheet = try sheet(
      withRules: [InventedRuleBook.rule(banks: ["east"])],
      at: [
        InventedRuleBook.stretch("Obere Strecke", banks: ["west", "east"]),
        InventedRuleBook.stretch("Untere Strecke", banks: ["south", "north", "east"]),
      ])

    #expect(
      sheet.stretches?.stretches.map { $0.parts.map(\.bank) } == [
        ["Ostufer", "Westufer"], ["Nordufer", "Ostufer", "Südufer"],
      ])
  }

  /// A Stretch that is one Bank alone is all of what it is.
  @Test func theRulesOfAStretchOfASingleBankAreThoseOfTheStretch() throws {
    let sheet = try sheet(
      withRules: [InventedRuleBook.rule(text: "Kein Angeln.", banks: ["right"])],
      at: [InventedRuleBook.stretch(banks: ["right"])])

    let stretch = try #require(sheet.stretches?.stretches.first)
    #expect(stretch.parts.map(\.bank) == ["Rechtes Ufer (flussabwärts gesehen)"])
    #expect(stretch.parts.map(\.rules) == [[]])
    #expect(stretch.rules.map(\.text) == ["Kein Angeln."])
  }

  @Test func whereAnEndIsApproximateItSaysSoAndThatTheSignsCount() throws {
    let sheet = try sheet(
      withRules: [],
      at: [
        InventedRuleBook.stretch("Obere Strecke", approximateEnd: true),
        InventedRuleBook.stretch("Untere Strecke"),
      ])

    #expect(
      sheet.stretches?.stretches.map(\.approximateEnd) == [
        "Ein Ende dieser Strecke ist nur ungefähr angegeben. Es zählen die Schilder am Gewässer.",
        nil,
      ])
  }

  @Test func theRulesOfTheWholeWaterAreListedOnTheirOwn() throws {
    let sheet = try sheet(
      withRules: [
        InventedRuleBook.rule(text: "Überall.", periods: [("10-15", "03-15")]),
        InventedRuleBook.rule(text: "Oben.", stretches: ["Obere Strecke"]),
      ],
      at: ["Obere Strecke", "Untere Strecke"].map { InventedRuleBook.stretch($0) })

    #expect(sheet.stretches?.stretches.map { $0.rules.map(\.text) } == [["Oben."], []])
    #expect(sheet.rules?.title == "Regeln 2027 am ganzen Gewässer")
    #expect(sheet.rules?.rules.map(\.text) == ["Überall."])
    #expect(sheet.rules?.hint == nil)
  }

  @Test func aWaterWithStretchesButWithoutRulesSaysSo() throws {
    let sheet = try sheet(withRules: [], at: [InventedRuleBook.stretch()])

    #expect(sheet.stretches?.stretches.map(\.rules) == [[]])
    #expect(sheet.rules?.rules == [])
    #expect(sheet.rules?.hint?.hasPrefix("Dieses Gewässer hat keine eigenen Regeln.") == true)
  }

  /// Without Rules there is no Status to list by Stretch.
  @Test func itListsNoStretchesWhereItHasNoneOrTheAppNoRules() throws {
    let rules = [InventedRuleBook.rule()]

    #expect(try sheet(withRules: rules, at: []).stretches == nil)
    #expect(try sheet(withRules: nil, at: [InventedRuleBook.stretch()]).stretches == nil)
  }

  // MARK: The Depth map

  @Test func itHasTheDepthMapOfALakeAndNamesTheClubAsItsSource() throws {
    let address = "https://www.nwaev.de/00/script_bild.php?schub=42&bild=muster.jpg"
    let sheet = try sheet(of: InventedRuleBook.water(505, name: "Mustersee", depthMap: address))

    #expect(sheet.depthMap?.title == "Tiefenkarte")
    #expect(sheet.depthMap?.address.absoluteString == address)
    #expect(sheet.depthMap?.source == "Quelle: Website der NWA (nwaev.de)")
    #expect(sheet.depthMap?.accessibilityLabel == "Tiefenkarte: Mustersee")
  }

  @Test func aWaterWithoutADepthMapShowsNone() throws {
    #expect(try sheet(of: InventedRuleBook.water(depthMap: nil)).depthMap == nil)
  }

  /// How deep a lake is depends on no Rule.
  @Test(
    "the Depth map is there on every day, whether the Rules are entered or not",
    arguments: [true, false], ["2026-12-27T12:00:00+01:00", "2027-06-15T12:00:00+02:00"])
  func theDepthMapIsThereWithoutRules(areEntered: Bool, moment: String) throws {
    let water = InventedRuleBook.water(
      rules: areEntered ? [InventedRuleBook.rule()] : nil,
      depthMap: "https://www.nwaev.de/muster.jpg")

    #expect(try sheet(of: water, at: moment).depthMap != nil)
  }

  // MARK: The Check

  /// It still shows its Status and its Rules.
  @Test func aWaterThatNobodyHasCheckedSaysSo() throws {
    let sheet = try sheet(
      withRules: [InventedRuleBook.rule("ban")], at: "2027-06-15T12:00:00+02:00")

    #expect(sheet.check == "Noch nicht geprüft")
    #expect(sheet.answer.title == "Gesperrt")
    #expect(sheet.rules?.rules.map(\.text) == ["Kein Angeln."])
  }

  @Test func aWaterWhoseRulesAreNotEnteredIsNotCheckedEither() throws {
    let sheet = try sheet(withRules: nil, at: "2027-06-15T12:00:00+02:00")

    #expect(sheet.check == "Noch nicht geprüft")
  }

  /// The app has no Rules to check there.
  @Test func aCanalWaterAndAYearWithoutARuleBookHaveNoCheck() throws {
    let canal = try sheet(of: InventedRuleBook.water(kind: "canal"))
    let yearBefore = try sheet(
      withRules: [InventedRuleBook.rule()], at: "2026-12-31T12:00:00+01:00")

    #expect(canal.check == nil)
    #expect(yearBefore.check == nil)
  }

  // MARK: The way there

  @Test func directionsLeadToItsPlaceInAppleMaps() throws {
    let sheet = try sheet(of: InventedRuleBook.water(latitude: 52.43219, longitude: 8.04321))

    #expect(
      sheet.directions.absoluteString
        == "https://maps.apple.com/directions?destination=52.43219,8.04321&mode=driving")
  }

  @Test func theClubsPageIsTheWatersOwn() throws {
    let sheet = try sheet(of: InventedRuleBook.water(505))

    #expect(sheet.clubsPage.title == "Seite der NWA zu diesem Gewässer")
    #expect(
      sheet.clubsPage.address.absoluteString
        == "https://www.nwaev.de/index.php?section=gew_einz&nr=505&gewaess=still")
  }

  private func sheet(withRules rules: [[String: Any]]?, at moment: String) throws -> WaterSheet {
    try sheet(of: InventedRuleBook.water(rules: rules), at: moment)
  }

  private func sheet(
    withRules rules: [[String: Any]]?, at stretches: [[String: Any]]
  ) throws -> WaterSheet {
    try sheet(of: InventedRuleBook.water(kind: "river", stretches: stretches, rules: rules))
  }

  private func sheet(
    of water: [String: Any], at moment: String = "2027-06-15T12:00:00+02:00"
  ) throws -> WaterSheet {
    let ruleBook = try InventedRuleBook.ruleBook(of: [water])
    let now = try Date(moment, strategy: .iso8601)
    return WaterSheet(try #require(ruleBook.water(ruleBook.waters[0].number, at: now)))
  }
}
