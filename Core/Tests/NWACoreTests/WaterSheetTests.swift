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
    #expect(list.rules.map(\.today) == ["Gilt heute", "Gilt heute", nil, nil, nil])
    #expect(list.rules.allSatisfy { $0.tonight == nil })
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
    #expect(list.rules.map(\.tonight) == [tonight, nil, nil, nil])
    #expect(list.rules.map(\.today) == [tonight == nil ? nil : "Gilt heute Nacht", nil, nil, nil])
  }

  /// The app has no Rules for the morning after it.
  @Test func onTheLastDayOfTheSeasonTheListedNightEndsAtMidnight() throws {
    let rules = [InventedRuleBook.rule("ban", atNight: true)]

    let list = try #require(try sheet(withRules: rules, at: "2027-12-31T12:00:00+01:00").rules)

    #expect(list.rules.map(\.tonight) == ["Von Sonnenuntergang um 16:24 Uhr bis Mitternacht"])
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
    #expect(list.rules.map(\.today) == ["Gilt heute", nil, nil])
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
    of water: [String: Any], at moment: String = "2027-06-15T12:00:00+02:00"
  ) throws -> WaterSheet {
    let ruleBook = try InventedRuleBook.ruleBook(of: [water])
    let now = try Date(moment, strategy: .iso8601)
    return WaterSheet(try #require(ruleBook.water(ruleBook.waters[0].number, at: now)))
  }
}
