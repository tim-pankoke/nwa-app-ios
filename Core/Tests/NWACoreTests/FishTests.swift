import Foundation
import NWACore
import Testing

/// What the sheet of a Water says about its fish, on an invented Rule book.
@Suite("The fish of a Water")
struct FishTests {
  // MARK: Closed seasons

  /// The first and the last day of a Closed season are part of it.
  @Test(arguments: [
    ("2027-01-31T23:59:59+01:00", []),
    ("2027-02-01T00:00:00+01:00", ["Hecht: bis 15. Mai"]),
    ("2027-05-15T23:59:59+02:00", ["Hecht: bis 15. Mai"]),
    ("2027-05-16T00:00:00+02:00", []),
  ])
  func aSpeciesIsInItsClosedSeasonFromTheFirstToTheLastDay(
    moment: String, closed: [String]
  ) throws {
    let hecht = InventedRuleBook.species(
      "Hecht", ["closedSeason": InventedRuleBook.period("02-01", "05-15")])

    #expect(try table("In der Schonzeit", of: [hecht], at: moment).entries == closed)
  }

  @Test(arguments: [
    ("2027-10-14T12:00:00+02:00", []), ("2027-10-15T12:00:00+02:00", ["Forellen: bis 15. März"]),
    ("2027-12-31T12:00:00+01:00", ["Forellen: bis 15. März"]),
    ("2027-01-01T12:00:00+01:00", ["Forellen: bis 15. März"]),
    ("2027-03-15T12:00:00+01:00", ["Forellen: bis 15. März"]), ("2027-03-16T12:00:00+01:00", []),
  ])
  func aClosedSeasonMayRunOverTheTurnOfTheYear(moment: String, closed: [String]) throws {
    let forellen = InventedRuleBook.species(
      "Forellen", ["closedSeason": InventedRuleBook.period("10-15", "03-15")])

    #expect(try table("In der Schonzeit", of: [forellen], at: moment).entries == closed)
  }

  @Test(arguments: ["2027-01-01T00:00:00+01:00", "2027-12-31T23:59:59+01:00"])
  func aClosedSeasonOfAllYearHasNoEnd(moment: String) throws {
    let karausche = InventedRuleBook.species(
      "Karausche", ["closedSeason": InventedRuleBook.period("01-01", "12-31")])

    #expect(
      try table("In der Schonzeit", of: [karausche], at: moment).entries
        == ["Karausche: ganzjährig"])
  }

  @Test func theSpeciesInClosedSeasonComeInTheDocumentsOrder() throws {
    let closed = try table(
      "In der Schonzeit",
      of: [
        InventedRuleBook.species(
          "Zander", ["closedSeason": InventedRuleBook.period("03-15", "05-15")]),
        InventedRuleBook.species("Aal", ["minimumSize": 50]),
        InventedRuleBook.species(
          "Hecht", ["closedSeason": InventedRuleBook.period("02-01", "05-31")]),
      ], at: "2027-04-10T12:00:00+02:00")

    #expect(closed.entries == ["Zander: bis 15. Mai", "Hecht: bis 31. Mai"])
    #expect(closed.hints == [])
  }

  @Test func onADayWithoutAClosedSeasonTheSheetSaysSo() throws {
    let hecht = InventedRuleBook.species(
      "Hecht", ["closedSeason": InventedRuleBook.period("02-01", "05-15")])

    let closed = try table(
      "In der Schonzeit", of: [hecht], at: "2027-06-15T12:00:00+02:00")

    #expect(closed.entries == [])
    #expect(closed.hints == ["Zurzeit ist keine Art in der Schonzeit."])
  }

  // MARK: The state, and the Water's own

  @Test(arguments: [
    ("lower-saxony", "2027-03-31T12:00:00+02:00", ["Zander: bis 15. Mai"]),
    ("lower-saxony", "2027-05-16T12:00:00+02:00", []),
    ("north-rhine-westphalia", "2027-03-31T12:00:00+02:00", []),
    ("north-rhine-westphalia", "2027-05-16T12:00:00+02:00", ["Zander: bis 31. Mai"]),
  ])
  func theStateOfTheWaterDecidesWhereTheyDiffer(
    state: String, moment: String, closed: [String]
  ) throws {
    let zander = InventedRuleBook.species(
      "Zander",
      inStates: [
        "lower-saxony": ["closedSeason": InventedRuleBook.period("03-15", "05-15")],
        "north-rhine-westphalia": ["closedSeason": InventedRuleBook.period("04-01", "05-31")],
      ])
    let water = InventedRuleBook.water(state: state)

    #expect(
      try table("In der Schonzeit", of: [zander], at: moment, in: water).entries == closed)
  }

  /// It replaces that of the state too, and leaves the other species as they are.
  @Test func aWatersOwnClosedSeasonReplacesTheGeneralOne() throws {
    let general = [
      InventedRuleBook.species(
        "Hecht", ["closedSeason": InventedRuleBook.period("02-01", "05-15")]),
      InventedRuleBook.species(
        "Karausche", ["closedSeason": InventedRuleBook.period("01-01", "12-31")]),
      InventedRuleBook.species(
        "Zander",
        inStates: ["lower-saxony": ["closedSeason": InventedRuleBook.period("03-15", "05-15")]]),
    ]
    let water = InventedRuleBook.water(
      fish: InventedRuleBook.fish([
        InventedRuleBook.species(
          "Zander", ["closedSeason": InventedRuleBook.period("01-01", "04-30")]),
        InventedRuleBook.species(
          "Hecht", ["closedSeason": InventedRuleBook.period("01-01", "04-30")]),
      ]))

    func closed(at moment: String) throws -> [String] {
      try table("In der Schonzeit", of: general, at: moment, in: water).entries
    }

    #expect(
      try closed(at: "2027-01-01T12:00:00+01:00")
        == ["Hecht: bis 30. April", "Karausche: ganzjährig", "Zander: bis 30. April"])
    #expect(try closed(at: "2027-05-01T12:00:00+02:00") == ["Karausche: ganzjährig"])
  }

  /// What one state or Water says about a species leaves its other values alone.
  @Test func eachValueIsReplacedOnItsOwn() throws {
    let zander = InventedRuleBook.species(
      "Zander", ["minimumSize": 45, "dailyLimit": 3],
      inStates: ["lower-saxony": ["closedSeason": InventedRuleBook.period("06-01", "06-30")]])
    let water = InventedRuleBook.water(
      fish: InventedRuleBook.fish([InventedRuleBook.species("Zander", ["minimumSize": 50])]))

    let fish = try #require(try fish(of: [zander], in: water))

    #expect(
      fish.tables.map(\.entries) == [["Zander: bis 30. Juni"], ["Zander: 50 cm"], ["Zander: 3"]])
  }

  // MARK: Sizes

  @Test func theMinimumSizesAreListedInTheDocumentsOrder() throws {
    let sizes = try table(
      "Mindestmaße",
      of: [
        InventedRuleBook.species("Aal", ["minimumSize": 50]),
        InventedRuleBook.species("Karausche", ["dailyLimit": 1]),
        InventedRuleBook.species("Zander", ["minimumSize": 45]),
      ])

    #expect(sizes.entries == ["Aal: 50 cm", "Zander: 45 cm"])
    #expect(sizes.hints == [])
  }

  /// Also where the Water names the maximum size alone.
  @Test(arguments: [
    ["minimumSize": 45, "maximumSize": 75], ["maximumSize": 75],
  ])
  func aSizeWindowShowsTheMaximumSizeToo(own: [String: Int]) throws {
    let water = InventedRuleBook.water(
      fish: InventedRuleBook.fish([
        InventedRuleBook.species("Hecht", own), InventedRuleBook.species("Zander", own),
      ]))

    let sizes = try table(
      "Mindest- und Höchstmaße",
      of: [
        InventedRuleBook.species("Aal", ["minimumSize": 50]),
        InventedRuleBook.species("Hecht", ["minimumSize": 45]),
        InventedRuleBook.species("Zander", ["minimumSize": 45]),
      ], in: water)

    #expect(sizes.entries == ["Aal: 50 cm", "Hecht: 45 bis 75 cm", "Zander: 45 bis 75 cm"])
    #expect(
      sizes.hints == [
        "Entnahmefenster für Hecht und Zander: Nur Fische zwischen den beiden Maßen dürfen entnommen werden."
      ])
  }

  /// A Water may take that back. A Size window alone doesn't.
  @Test func theSizesNameTheSpeciesThatHaveNoneAsBait() throws {
    let general = ["Barsch", "Güster", "Plötze"].map {
      InventedRuleBook.species($0, ["minimumSize": 20, "noMinimumSizeAsBait": true])
    }
    let withoutException = InventedRuleBook.water(
      fish: InventedRuleBook.fish([
        InventedRuleBook.species("Barsch", ["noMinimumSizeAsBait": false])
      ]))
    let window = InventedRuleBook.water(
      fish: InventedRuleBook.fish([InventedRuleBook.species("Barsch", ["maximumSize": 40])]))

    #expect(
      try table("Mindestmaße", of: general).hints
        == ["Kein Mindestmaß als Köderfisch: Barsch, Güster und Plötze."])
    #expect(
      try table("Mindestmaße", of: general, in: withoutException).hints
        == ["Kein Mindestmaß als Köderfisch: Güster und Plötze."])
    #expect(
      try table("Mindest- und Höchstmaße", of: general, in: window).hints == [
        "Entnahmefenster für Barsch: Nur Fische zwischen den beiden Maßen dürfen entnommen werden.",
        "Kein Mindestmaß als Köderfisch: Barsch, Güster und Plötze.",
      ])
  }

  // MARK: Daily limits

  @Test func theDailyLimitsAreListedInTheDocumentsOrder() throws {
    let limits = try table(
      "Höchstens pro Tag",
      of: [
        InventedRuleBook.species("Weißfische", ["dailyLimit": 10]),
        InventedRuleBook.species("Aal", ["minimumSize": 50]),
        InventedRuleBook.species("Hecht", ["dailyLimit": 1]),
      ])

    #expect(limits.entries == ["Weißfische: 10", "Hecht: 1"])
    #expect(limits.hints == [])
  }

  /// Nobody may keep one, so that a size or a daily limit would mislead.
  @Test func aSpeciesInClosedSeasonAllYearHasNeitherSizeNorLimit() throws {
    let species = [
      InventedRuleBook.species(
        "Quappe", ["minimumSize": 40, "dailyLimit": 2],
        inStates: [
          "north-rhine-westphalia": ["closedSeason": InventedRuleBook.period("01-01", "12-31")]
        ]),
      InventedRuleBook.species("Zander", ["minimumSize": 45, "dailyLimit": 3]),
    ]

    func tables(in state: String) throws -> [[String]] {
      try #require(try fish(of: species, in: InventedRuleBook.water(state: state)))
        .tables.map(\.entries)
    }

    #expect(
      try tables(in: "lower-saxony")
        == [[], ["Quappe: 40 cm", "Zander: 45 cm"], ["Quappe: 2", "Zander: 3"]])
    #expect(
      try tables(in: "north-rhine-westphalia")
        == [["Quappe: ganzjährig"], ["Zander: 45 cm"], ["Zander: 3"]])
  }

  // MARK: Species that must be taken out, or may not be kept

  /// Its season, its size and its daily limit count no more where the Water says
  /// so of its own.
  @Test func aSpeciesToBeTakenOutHasNeitherSeasonNorSize() throws {
    let general = [
      InventedRuleBook.species("Sonnenbarsch", ["keeping": "required"]),
      InventedRuleBook.species(
        "Wels",
        [
          "closedSeason": InventedRuleBook.period("06-01", "06-30"), "minimumSize": 50,
          "dailyLimit": 1,
        ]),
    ]
    let water = InventedRuleBook.water(
      fish: InventedRuleBook.fish([InventedRuleBook.species("Wels", ["keeping": "required"])]))

    let everywhere = try #require(try fish(of: general))
    #expect(
      everywhere.tables.map(\.title) == [
        "In der Schonzeit", "Mindestmaße", "Höchstens pro Tag", "Immer entnehmen",
      ])
    #expect(everywhere.tables.last?.entries == ["Sonnenbarsch"])

    let there = try #require(try fish(of: general, in: water))
    #expect(there.tables.map(\.title) == ["In der Schonzeit", "Immer entnehmen"])
    #expect(there.tables.map(\.entries) == [[], ["Sonnenbarsch", "Wels"]])
    #expect(
      there.tables.last?.hints == [
        "Nie zurücksetzen, und Fische sofort töten. Für diese Arten gibt es weder Schonzeit noch Mindestmaß."
      ])
  }

  /// It comes right after the Closed seasons, as it has to be put back too.
  @Test func aWaterMayForbidToKeepASpecies() throws {
    let general = [
      InventedRuleBook.species("Karpfen", ["minimumSize": 40, "dailyLimit": 2]),
      InventedRuleBook.species("Zander", ["minimumSize": 45, "dailyLimit": 3]),
    ]
    let water = InventedRuleBook.water(
      fish: InventedRuleBook.fish([InventedRuleBook.species("Karpfen", ["keeping": "forbidden"])]))

    let fish = try #require(try fish(of: general, in: water))

    #expect(
      fish.tables.map(\.title) == [
        "In der Schonzeit", "Nicht entnehmen", "Mindestmaße", "Höchstens pro Tag",
      ])
    #expect(
      fish.tables.map(\.entries) == [[], ["Karpfen"], ["Zander: 45 cm"], ["Zander: 3"]])
    #expect(fish.tables.map(\.hints).contains(["Immer zurücksetzen."]))
  }

  @Test func aWaterMayHaveADailyLimitOfItsOwn() throws {
    let general = [
      InventedRuleBook.species("Karpfen", ["dailyLimit": 2]),
      InventedRuleBook.species("Zander", ["dailyLimit": 3]),
    ]
    let water = InventedRuleBook.water(
      fish: InventedRuleBook.fish([InventedRuleBook.species("Karpfen", ["dailyLimit": 1])]))

    #expect(
      try table("Höchstens pro Tag", of: general, in: water).entries
        == ["Karpfen: 1", "Zander: 3"])
  }

  // MARK: Where the sheet has them

  /// The fish of each Water are entered, also where its Rules are not.
  @Test(arguments: [nil, [], ["ban"]] as [[String]?])
  func theFishAreThereWhetherOrNotTheRulesAreEntered(rules: [String]?) throws {
    let water = InventedRuleBook.water(rules: rules?.map { InventedRuleBook.rule($0) })

    let fish = try #require(
      try fish(of: [InventedRuleBook.species("Aal", ["minimumSize": 50])], in: water))

    #expect(fish.title == "Fische")
    #expect(fish.tables.map(\.entries) == [[], ["Aal: 50 cm"]])
    #expect(fish.note == nil)
  }

  @Test func whereTheSourcesDisagreeOnAWatersFishANoteSaysSo() throws {
    let water = InventedRuleBook.water(
      fish: InventedRuleBook.fish([], note: "Der Erlaubnisschein nennt noch 10 Fische pro Tag."))

    let fish = try #require(
      try fish(of: [InventedRuleBook.species("Aal", ["minimumSize": 50])], in: water))

    #expect(fish.note == "Der Erlaubnisschein nennt noch 10 Fische pro Tag.")
    #expect(fish.tables.map(\.entries) == [[], ["Aal: 50 cm"]])
  }

  @Test(arguments: ["2026-12-31T23:59:59+01:00", "2028-01-01T00:00:00+01:00"])
  func outsideTheSeasonOfTheRuleBookThereAreNone(moment: String) throws {
    #expect(try fish(of: [InventedRuleBook.species("Aal", ["minimumSize": 50])], at: moment) == nil)
  }

  @Test func atACanalWaterThereAreNone() throws {
    let canal = InventedRuleBook.water(kind: "canal")

    #expect(try fish(of: [InventedRuleBook.species("Aal", ["minimumSize": 50])], in: canal) == nil)
  }

  @Test func aRuleBookWithoutFishHasNoneToShow() throws {
    let ruleBook = try InventedRuleBook.ruleBook(of: [InventedRuleBook.water()], fish: nil)
    let now = try Date("2027-06-15T12:00:00+02:00", strategy: .iso8601)

    #expect(WaterSheet(try #require(ruleBook.water(505, at: now))).fish == nil)
  }

  private func table(
    _ title: String, of species: [[String: Any]], at moment: String = "2027-06-15T12:00:00+02:00",
    in water: [String: Any] = InventedRuleBook.water()
  ) throws -> WaterSheet.FishTable {
    let fish = try #require(try fish(of: species, at: moment, in: water))
    return try #require(fish.tables.first { $0.title == title })
  }

  private func fish(
    of species: [[String: Any]], at moment: String = "2027-06-15T12:00:00+02:00",
    in water: [String: Any] = InventedRuleBook.water()
  ) throws -> WaterSheet.FishList? {
    let ruleBook = try InventedRuleBook.ruleBook(
      of: [water], fish: InventedRuleBook.fish(species))
    let now = try Date(moment, strategy: .iso8601)
    return WaterSheet(try #require(ruleBook.water(505, at: now))).fish
  }
}

extension WaterSheet.FishTable {
  /// Its lines, such as "Hecht: bis 15. Mai".
  var entries: [String] {
    lines.map { line in [line.species, line.value].compactMap(\.self).joined(separator: ": ") }
  }
}
