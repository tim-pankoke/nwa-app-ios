import Foundation
import NWACore
import Testing

@Suite("The validation of the document")
struct RuleBookValidationTests {
  @Test func aDocumentWithTheClubsListHasNoFault() throws {
    #expect(try faults(in: InventedRuleBook.clubsWaters()) == [])
  }

  @Test func aMissingWaterIsNamed() throws {
    let waters = InventedRuleBook.clubsWaters().filter { $0["number"] as? Int != 505 }

    #expect(try faults(in: waters) == ["2027: 505: is missing"])
  }

  @Test func aRuleBookWithoutWatersMissesAll60() throws {
    let faults = try faults(in: [])

    #expect(faults.count == 60)
    #expect(faults.first == "2027: 101: is missing")
  }

  @Test func aWaterListedTwiceIsNamedOnce() throws {
    let waters = InventedRuleBook.clubsWaters() + [InventedRuleBook.water(505)]

    #expect(try faults(in: waters) == ["2027: 505 Muster 505: is there 2 times"])
  }

  @Test func aNumberThatIsNotTheClubsIsNamed() throws {
    let waters = InventedRuleBook.clubsWaters() + [InventedRuleBook.water(999, name: "Fremdsee")]

    #expect(try faults(in: waters) == ["2027: 999 Fremdsee: is no number of the club's list"])
  }

  /// Each Water with the kind of the club's list gives the counts of the list:
  /// 30 still waters, 23 rivers and 7 Canal Waters.
  @Test func aWaterOfAnotherKindThanOnTheClubsListIsNamed() throws {
    let waters = InventedRuleBook.clubsWaters(
      replacing: InventedRuleBook.water(504, name: "Zuleiter", kind: "still"))

    #expect(
      try faults(in: waters) == [
        "2027: 504 Zuleiter: is of the kind still, on the club's list river"
      ])
  }

  @Test(arguments: [(51.999, 8.0), (52.801, 8.0), (52.4, 7.299), (52.4, 8.701), (8.0, 52.4)])
  func aPlaceOutsideTheClubsRegionIsNamed(latitude: Double, longitude: Double) throws {
    let waters = InventedRuleBook.clubsWaters(
      replacing: InventedRuleBook.water(505, latitude: latitude, longitude: longitude))

    #expect(
      try faults(in: waters) == [
        "2027: 505 Mustersee: has its place at \(latitude), \(longitude), outside the club's region"
      ])
  }

  @Test(arguments: [(52.0, 7.3), (52.8, 8.7)])
  func aPlaceAtTheEdgeOfTheClubsRegionIsNone(latitude: Double, longitude: Double) throws {
    let waters = InventedRuleBook.clubsWaters(
      replacing: InventedRuleBook.water(505, latitude: latitude, longitude: longitude))

    #expect(try faults(in: waters) == [])
  }

  @Test(
    "a link to another page than the Water's own is named",
    arguments: [
      "https://www.nwaev.de/index.php?section=gew_einz&nr=506&gewaess=still",
      "https://www.nwaev.de/index.php?section=gew_einz&nr=505&gewaess=fliess",
      "https://www.nwaev.de/index.php?section=nachr&nr=505&gewaess=still",
      "https://www.nwaev.de/index.php",
      "https://www.example.com/index.php?section=gew_einz&nr=505&gewaess=still",
    ])
  func aLinkToAnotherPageIsNamed(page: String) throws {
    let waters = InventedRuleBook.clubsWaters(replacing: InventedRuleBook.water(505, page: page))

    #expect(
      try faults(in: waters) == ["2027: 505 Mustersee: links to \(page), not to its own page"])
  }

  @Test(
    "a Depth map that does not lie on the club's website is a fault",
    arguments: [
      ("https://www.nwaev.de/00/script_bild.php?schub=42&bild=muster.jpg", true),
      ("https://nwaev.de/muster.jpg", true), ("https://WWW.NWAEV.DE/muster.jpg", true),
      ("https://www.example.com/muster.jpg", false),
      ("https://nwaev.de.example.com/muster.jpg", false),
      ("https://examplenwaev.de/muster.jpg", false), ("https://login.nwaev.de/muster.jpg", false),
      ("https://www.nwaev.de@example.com/muster.jpg", false),
      ("https://raw.githubusercontent.com/muster.jpg", false),
    ])
  func aDepthMapElsewhereIsAFault(address: String, isTheClubs: Bool) throws {
    let faults = try faults(
      in: InventedRuleBook.clubsWaters(replacing: InventedRuleBook.water(505, depthMap: address)))

    #expect(
      faults
        == (isTheClubs
          ? []
          : ["2027: 505 Mustersee: has its Depth map at \(address), not on the club's website"])
    )
  }

  @Test func aRuleWithEverythingItNeedsIsNoFault() throws {
    let rules = [
      InventedRuleBook.rule("boats", periods: [("02-28", "03-01")], weekdays: ["monday"])
    ]

    #expect(try faults(in: InventedRuleBook.clubsWaters(replacing: water(with: rules))) == [])
  }

  /// 2028 is a leap year, 2027 is none.
  @Test(arguments: [("02-29", "03-15"), ("02-01", "02-29")])
  func a29FebruaryIsAFaultWhereTheSeasonHasNone(from: String, to: String) throws {
    let waters = InventedRuleBook.clubsWaters(
      replacing: water(with: [
        InventedRuleBook.rule(), InventedRuleBook.rule(periods: [(from, to)]),
      ]))

    #expect(
      try faults(in: waters)
        == ["2027: 505 Mustersee: its Rule 2 names 02-29, which 2027 does not have"])
    #expect(try faults(in: waters, season: 2028) == [])
  }

  @Test(arguments: ["", " \n"])
  func aRuleWithoutATextIsAFault(text: String) throws {
    let waters = InventedRuleBook.clubsWaters(
      replacing: water(with: [InventedRuleBook.rule(text: text)]))

    #expect(try faults(in: waters) == ["2027: 505 Mustersee: its Rule 1 has no text"])
  }

  // MARK: Stretches and Banks

  @Test func aRuleForAStretchThatDoesNotExistIsAFault() throws {
    let rules = [
      InventedRuleBook.rule(stretches: ["Obere Strecke"]),
      InventedRuleBook.rule(stretches: ["Obere Strecke", "Mittlere Strecke", "Altarm"]),
    ]

    #expect(
      try faults(of: rules, at: [InventedRuleBook.stretch("Obere Strecke")]) == [
        "2027: 505 Mustersee: its Rule 2 names the Stretch Altarm, which it does not have",
        "2027: 505 Mustersee: its Rule 2 names the Stretch Mittlere Strecke, which it does not have",
      ])
    #expect(
      try faults(of: [rules[0]], at: []) == [
        "2027: 505 Mustersee: its Rule 1 names the Stretch Obere Strecke, which it does not have"
      ])
  }

  /// A Rule without Stretches holds for each, so that each needs its Banks.
  @Test(
    "a Rule for a Bank that one of its Stretches does not have is a fault",
    arguments: [
      (["Obere Strecke"], ["left"], nil), (["Obere Strecke"], ["left", "right"], nil),
      (nil, nil, nil), (["Untere Strecke"], nil, nil),
      (["Obere Strecke"], ["east"], "names the Bank east, which its Stretch Obere Strecke"),
      (["Untere Strecke"], ["left"], "names the Bank left, which its Stretch Untere Strecke"),
      (nil, ["left"], "names the Bank left, which its Stretch Untere Strecke"),
    ] as [([String]?, [String]?, String?)])
  func aRuleForABankThatDoesNotExistIsAFault(
    stretches: [String]?, banks: [String]?, fault: String?
  ) throws {
    let faults = try faults(
      of: [InventedRuleBook.rule(stretches: stretches, banks: banks)],
      at: [
        InventedRuleBook.stretch("Obere Strecke", banks: ["left", "right"]),
        InventedRuleBook.stretch("Untere Strecke"),
      ])

    #expect(
      faults == (fault.map { ["2027: 505 Mustersee: its Rule 1 \($0) does not have"] } ?? []))
  }

  @Test func aRuleForABankOfAWaterWithoutStretchesIsAFault() throws {
    #expect(
      try faults(of: [InventedRuleBook.rule(banks: ["left"])], at: []) == [
        "2027: 505 Mustersee: its Rule 1 names Banks, but it has no Stretches"
      ])
  }

  @Test func twoStretchesOfTheSameNameAreAFaultNamedOnce() throws {
    let stretches = ["Bucht", "Damm", "Bucht"].map { InventedRuleBook.stretch($0) }

    #expect(
      try faults(of: [], at: stretches)
        == ["2027: 505 Mustersee: has 2 Stretches with the name Bucht"])
  }

  @Test(arguments: ["", " \n"])
  func aStretchWithoutANameOrADescriptionIsAFault(text: String) throws {
    #expect(
      try faults(of: [], at: [InventedRuleBook.stretch(text)])
        == ["2027: 505 Mustersee: its Stretch 1 has no name"])
    #expect(
      try faults(of: [], at: [InventedRuleBook.stretch(description: text)])
        == ["2027: 505 Mustersee: its Stretch 1 has no description"])
  }

  // MARK: Lines

  /// The river runs north, with its place on it. A hundred-thousandth of a degree
  /// of latitude is 1.1 m, and one of longitude 0.7 m.
  private static let river = [[52.40, 8.0], [52.41, 8.0], [52.42, 8.0]]

  @Test func aLineWithItsStretchesFromOneEndToTheOtherIsNoFault() throws {
    #expect(
      try faults(
        of: Self.river, at: [([52.40, 8.0], [52.415, 8.0]), ([52.415, 8.0], [52.42, 8.0])])
        == [])
    #expect(try faults(of: Self.river, at: []) == [])
  }

  @Test(
    "a Line that is more than 50 m away from the place of its Water is a fault",
    arguments: [(8.0007, true), (8.0008, false), (7.9993, true), (7.9992, false)])
  func aLineAwayFromItsWaterIsAFault(longitude: Double, isThere: Bool) throws {
    let faults = try faults(of: Self.river.map { [$0[0], longitude] }, at: [])

    #expect(faults == (isThere ? [] : ["2027: 142 Musterbach: its Line 1 is away from it"]))
  }

  /// The place is beside the first Line, and the arm joins it further down.
  @Test func aSideArmLiesAtItsWaterWhereItMeetsAnotherLine() throws {
    let arm = [[52.419, 8.01], [52.419, 8.0]]
    let elsewhere = [[52.419, 8.03], [52.419, 8.02]]

    #expect(try faults(of: [Self.river, arm], at: []) == [])
    #expect(
      try faults(of: [Self.river, elsewhere, arm], at: [])
        == ["2027: 142 Musterbach: its Line 2 is away from it"])
  }

  @Test(
    "a Stretch with an end more than 10 m off the Line is a fault",
    arguments: [
      ([52.40, 8.00014], [52.41, 8.0], true), ([52.40, 8.00016], [52.41, 8.0], false),
      ([52.40, 8.0], [52.41, 7.99986], true), ([52.40, 8.0], [52.41, 7.99984], false),
      ([52.41, 8.0], [52.42008, 8.0], true), ([52.41, 8.0], [52.4201, 8.0], false),
    ])
  func aStretchOffItsLineIsAFault(from: [Double], to: [Double], isOnIt: Bool) throws {
    let faults = try faults(of: Self.river, at: [(from, to)])

    #expect(
      faults == (isOnIt ? [] : ["2027: 142 Musterbach: its Stretch 1 lies on none of its Lines"]))
  }

  @Test func bothEndsOfAStretchLieOnTheSameLine() throws {
    let arm = [[52.419, 8.01], [52.419, 8.0]]

    #expect(
      try faults(of: [Self.river, arm], at: [([52.40, 8.0], [52.419, 8.01])])
        == ["2027: 142 Musterbach: its Stretch 1 lies on none of its Lines"])
    #expect(try faults(of: [Self.river, arm], at: [([52.419, 8.01], [52.419, 8.001])]) == [])
  }

  @Test(arguments: [([52.41, 8.0], [52.40, 8.0]), ([52.41, 8.0], [52.41, 8.0])])
  func aStretchThatDoesNotRunDownstreamIsAFault(from: [Double], to: [Double]) throws {
    #expect(
      try faults(of: Self.river, at: [(from, to)])
        == ["2027: 142 Musterbach: its Stretch 1 does not run downstream"])
  }

  @Test func aStretchNeedsItsEndsWhereItsWaterHasALineAndNoneElsewhere() throws {
    let without = InventedRuleBook.stretch("Strecke 1")
    let with = InventedRuleBook.stretch("Strecke 1", from: [52.40, 8.0], to: [52.41, 8.0])

    #expect(
      try faults(ofLines: [Self.river], at: [without])
        == ["2027: 142 Musterbach: its Stretch 1 has no ends on a Line"])
    #expect(try faults(ofLines: [], at: [without]) == [])
    #expect(
      try faults(ofLines: [], at: [with])
        == ["2027: 142 Musterbach: its Stretch 1 lies on none of its Lines"])
  }

  @Test func aLineOfNoWaterOfTheClubIsAFault() throws {
    let document = try InventedRuleBook.document(
      seasons: [2027: InventedRuleBook.clubsWaters()],
      lines: [InventedRuleBook.line(of: 999, Self.river)])

    #expect(
      try RuleBookValidation.faults(in: document)
        == ["The document has a Line of 999, which is no number of the club's list"])
  }

  /// The faults of a river with these Lines and Stretches, each from its upper end
  /// to its lower one.
  private func faults(
    of lines: [[[Double]]], at stretches: [(from: [Double], to: [Double])]
  ) throws -> [String] {
    try faults(
      ofLines: lines,
      at: stretches.enumerated().map {
        InventedRuleBook.stretch(
          "Strecke \($0.offset + 1)", from: $0.element.from, to: $0.element.to)
      })
  }

  private func faults(
    of line: [[Double]], at stretches: [(from: [Double], to: [Double])]
  ) throws -> [String] {
    try faults(of: [line], at: stretches)
  }

  private func faults(
    ofLines lines: [[[Double]]], at stretches: [[String: Any]]
  ) throws -> [String] {
    let river = InventedRuleBook.water(
      142, name: "Musterbach", kind: "river", latitude: 52.405, longitude: 8.0,
      stretches: stretches)
    return try RuleBookValidation.faults(
      in: InventedRuleBook.document(
        seasons: [2027: InventedRuleBook.clubsWaters(replacing: river)],
        lines: lines.map { InventedRuleBook.line(of: 142, $0) }))
  }

  @Test(arguments: [0, 1])
  func aCanalWaterWithItsRulesEnteredIsAFault(count: Int) throws {
    let rules = Array(repeating: InventedRuleBook.rule(), count: count)
    let waters = InventedRuleBook.clubsWaters(
      replacing: InventedRuleBook.water(300, name: "Musterkanal", kind: "canal", rules: rules))

    #expect(
      try faults(in: waters) == [
        "2027: 300 Musterkanal: is a Canal Water, and has its Rules entered"
      ]
    )
  }

  @Test func aDocumentMustStayBelow1MB() throws {
    let document = try InventedRuleBook.document(
      seasons: [2027: InventedRuleBook.clubsWaters()])
    let largest = document + Data(repeating: 0x20, count: 999_999 - document.count)
    let tooLarge = largest + Data([0x20])

    #expect(try RuleBookValidation.faults(in: largest) == [])
    #expect(
      try RuleBookValidation.faults(in: tooLarge)
        == ["The document has 1000000 bytes, and must stay below 1000000"])
  }

  @Test func aDocumentWithoutARuleBookIsAFault() throws {
    let empty = try InventedRuleBook.document(seasons: [:])

    #expect(try RuleBookValidation.faults(in: empty) == ["The document holds no Rule book"])
  }

  /// It is the only fault then, though the Rule books here name days, which such a year may
  /// not have.
  @Test(
    "a Season that is not from 2027 to 2100 is a fault",
    arguments: [
      (2026, false), (2027, true), (2100, true), (2101, false), (20270, false),
      (1_000_000, false), (.max, false), (.min, false), (0, false),
    ])
  func aSeasonOutOfRangeIsAFault(season: Int, isInRange: Bool) throws {
    let faults = try faults(
      in: InventedRuleBook.clubsWaters(
        replacing: water(with: [InventedRuleBook.rule(periods: [("03-01", "04-30")])])),
      season: season)

    #expect(faults == (isInRange ? [] : ["\(season): is no Season from 2027 to 2100"]))
  }

  @Test func aDocumentThatCannotBeReadIsAnError() {
    #expect(throws: RuleBookDocumentError.self) {
      try RuleBookValidation.faults(in: Data())
    }
  }

  private func faults(
    of rules: [[String: Any]], at stretches: [[String: Any]]
  ) throws -> [String] {
    let water = InventedRuleBook.water(505, stretches: stretches, rules: rules)
    return try faults(in: InventedRuleBook.clubsWaters(replacing: water))
  }

  private func water(with rules: [[String: Any]]) -> [String: Any] {
    InventedRuleBook.water(505, rules: rules)
  }

  private func faults(in waters: [[String: Any]], season: Int = 2027) throws -> [String] {
    try RuleBookValidation.faults(in: InventedRuleBook.document(seasons: [season: waters]))
  }
}
