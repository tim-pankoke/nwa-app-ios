import Foundation
import NWACore
import Testing

@Suite("The validation of the fish and the Predator Rules")
struct FishValidationTests {
  // MARK: The General Rules

  @Test func aSpeciesWithEverythingItMayHaveIsNoFault() throws {
    let species = [
      InventedRuleBook.species(
        "Zander", ["minimumSize": 1, "dailyLimit": 1, "noMinimumSizeAsBait": true],
        inStates: ["lower-saxony": ["closedSeason": InventedRuleBook.period("12-15", "02-28")]]),
      InventedRuleBook.species("Quappe", inStates: ["north-rhine-westphalia": ["dailyLimit": 2]]),
      InventedRuleBook.species("Sonnenbarsch", ["keeping": "required"]),
    ]

    #expect(try faults(withSpecies: species) == [])
  }

  @Test func aRuleBookWithoutSpeciesIsAFault() throws {
    #expect(try faults(withSpecies: []) == ["2027: holds no species"])
    #expect(
      try RuleBookValidation.faults(
        in: InventedRuleBook.document(
          seasons: [2027: InventedRuleBook.clubsWaters()], fish: nil))
        == ["2027: holds no species"])
  }

  @Test("a species that says nothing right is named", arguments: WrongSpecies.allCases)
  func aSpeciesThatSaysNothingRightIsNamed(_ wrong: WrongSpecies) throws {
    #expect(try faults(withSpecies: wrong.species) == ["2027: \(wrong.fault)"])
  }

  /// 2028 is a leap year, 2027 is none.
  @Test func a29FebruaryInAClosedSeasonIsAFaultWhereTheSeasonHasNone() throws {
    let species = [
      InventedRuleBook.species("Aal", ["closedSeason": InventedRuleBook.period("02-01", "02-29")]),
      InventedRuleBook.species(
        "Zander",
        inStates: ["lower-saxony": ["closedSeason": InventedRuleBook.period("02-29", "05-15")]]),
    ]

    #expect(
      try faults(withSpecies: species) == [
        "2027: its species Aal names 02-29, which 2027 does not have",
        "2027: its species Zander names 02-29, which 2027 does not have",
      ])
    #expect(try faults(withSpecies: species, season: 2028) == [])
  }

  @Test(arguments: [nil, []] as [[String]?])
  func aRuleBookWithoutAPredatorRuleIsAFault(rules: [String]?) throws {
    let rules = rules?.map { InventedRuleBook.rule($0) }

    #expect(try faults(withPredatorRules: rules) == ["2027: holds no Predator Rule"])
  }

  @Test func aPredatorRuleWithoutATextOrWithADateOfNoYearIsAFault() throws {
    let rules = [
      InventedRuleBook.rule("rods-and-bait", periods: [("02-01", "05-15")]),
      InventedRuleBook.rule("rods-and-bait", text: " ", periods: [("02-29", "05-15")]),
    ]

    #expect(
      try faults(withPredatorRules: rules) == [
        "2027: its Predator Rule 2 has no text",
        "2027: its Predator Rule 2 names 02-29, which 2027 does not have",
      ])
  }

  /// Not even one of the Water's own: the notice would show for all of it.
  @Test(arguments: [(["Obere Strecke"], nil), (nil, ["left"])] as [([String]?, [String]?)])
  func aPredatorRuleForAStretchOrABankIsAFault(stretches: [String]?, banks: [String]?) throws {
    let rule = InventedRuleBook.rule("rods-and-bait", stretches: stretches, banks: banks)
    let water = InventedRuleBook.water(
      505, stretches: [InventedRuleBook.stretch("Obere Strecke", banks: ["left", "right"])],
      predatorRules: [rule])
    let fault = "its Predator Rule 1 names Stretches or Banks, but holds for the whole Water"

    #expect(try faults(withPredatorRules: [rule]) == ["2027: \(fault)"])
    #expect(try faults(withWater: water) == ["2027: 505 Mustersee: \(fault)"])
  }

  // MARK: A Water's own

  @Test func aWatersOwnFishAndPredatorRulesAreNoFault() throws {
    let water = InventedRuleBook.water(
      505, predatorRules: [],
      fish: InventedRuleBook.fish([InventedRuleBook.species("Zander", ["dailyLimit": 1])]))

    #expect(try faults(withWater: water) == [])
  }

  /// A name that is spelled in another way would replace nothing.
  @Test func aWatersOwnSpeciesThatTheRuleBookDoesNotHaveIsNamed() throws {
    let water = InventedRuleBook.water(
      505, fish: InventedRuleBook.fish([InventedRuleBook.species("Zandr", ["minimumSize": 50])]))

    #expect(
      try faults(withWater: water)
        == ["2027: 505 Mustersee: its species Zandr is none of the Rule book's"])
  }

  /// The general minimum size of the Zander is 45 cm.
  @Test(arguments: [(44, true), (45, true), (46, false)])
  func aSizeWindowThatNoFishFitsInIsAFault(maximum: Int, isFault: Bool) throws {
    let water = InventedRuleBook.water(
      505,
      fish: InventedRuleBook.fish([InventedRuleBook.species("Zander", ["maximumSize": maximum])]))

    #expect(
      try faults(withWater: water)
        == (isFault
          ? [
            "2027: 505 Mustersee: its species Zander has a maximum size not above its minimum size"
          ]
          : []))
  }

  @Test func whatAWatersOwnFishAndPredatorRulesHaveWrongIsNamed() throws {
    let water = InventedRuleBook.water(
      505, predatorRules: [InventedRuleBook.rule(text: "")],
      fish: InventedRuleBook.fish([InventedRuleBook.species("Zander", ["dailyLimit": 0])]))

    #expect(
      try faults(withWater: water) == [
        "2027: 505 Mustersee: its species Zander has a size or a daily limit below 1",
        "2027: 505 Mustersee: its Predator Rule 1 has no text",
      ])
  }

  @Test func aCanalWaterWithFishOrPredatorRulesOfItsOwnIsAFault() throws {
    let fault = "2027: 300 Musterkanal: is a Canal Water, and has fish or Predator Rules entered"
    let withFish = InventedRuleBook.water(
      300, name: "Musterkanal", kind: "canal", fish: InventedRuleBook.fish())
    let withPredatorRules = InventedRuleBook.water(
      300, name: "Musterkanal", kind: "canal", predatorRules: [])

    #expect(try faults(withWater: withFish) == [fault])
    #expect(try faults(withWater: withPredatorRules) == [fault])
  }

  private func faults(
    withSpecies species: [[String: Any]], season: Int = 2027
  ) throws -> [String] {
    try RuleBookValidation.faults(
      in: InventedRuleBook.document(
        seasons: [season: InventedRuleBook.clubsWaters()], fish: InventedRuleBook.fish(species)))
  }

  private func faults(withPredatorRules rules: [[String: Any]]?) throws -> [String] {
    try RuleBookValidation.faults(
      in: InventedRuleBook.document(
        seasons: [2027: InventedRuleBook.clubsWaters()], predatorRules: rules))
  }

  /// The Rule book has one species, the Zander.
  private func faults(withWater water: [String: Any]) throws -> [String] {
    try RuleBookValidation.faults(
      in: InventedRuleBook.document(
        seasons: [2027: InventedRuleBook.clubsWaters(replacing: water)]))
  }
}

enum WrongSpecies: CaseIterable {
  case withoutName, withoutValues, thereTwice
  case minimumSizeZero, maximumSizeZero, dailyLimitZero, dailyLimitZeroInAState
  case maximumSizeAlone, maximumSizeBelowMinimumSizeInAState

  var species: [[String: Any]] {
    switch self {
    case .withoutName: [InventedRuleBook.species(" ", ["minimumSize": 45])]
    case .withoutValues: [InventedRuleBook.species("Zander")]
    case .thereTwice:
      [
        InventedRuleBook.species("Zander", ["minimumSize": 45]),
        InventedRuleBook.species("Zander", ["dailyLimit": 3]),
      ]
    case .minimumSizeZero: [InventedRuleBook.species("Zander", ["minimumSize": 0])]
    case .maximumSizeZero:
      [InventedRuleBook.species("Zander", ["minimumSize": -1, "maximumSize": 0])]
    case .dailyLimitZero: [InventedRuleBook.species("Zander", ["dailyLimit": 0])]
    case .dailyLimitZeroInAState:
      [InventedRuleBook.species("Zander", inStates: ["lower-saxony": ["dailyLimit": 0]])]
    case .maximumSizeAlone: [InventedRuleBook.species("Zander", ["maximumSize": 75])]
    case .maximumSizeBelowMinimumSizeInAState:
      [
        InventedRuleBook.species(
          "Zander", ["minimumSize": 45], inStates: ["lower-saxony": ["maximumSize": 40]])
      ]
    }
  }

  var fault: String {
    switch self {
    case .withoutName: "its species 1 has no name"
    case .withoutValues: "its species Zander has no value"
    case .thereTwice: "its species Zander is there 2 times"
    case .minimumSizeZero, .maximumSizeZero, .dailyLimitZero, .dailyLimitZeroInAState:
      "its species Zander has a size or a daily limit below 1"
    case .maximumSizeAlone: "its species Zander has a maximum size without a minimum size"
    case .maximumSizeBelowMinimumSizeInAState:
      "its species Zander has a maximum size not above its minimum size"
    }
  }
}
