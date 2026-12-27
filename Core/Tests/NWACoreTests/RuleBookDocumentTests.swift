import Foundation
import NWACore
import Testing

@Suite("The Rule book's document")
struct RuleBookDocumentTests {
  @Test func itNamesItsVersionAndHoldsTheWatersOfASeason() throws {
    let document = try RuleBookDocument(
      data: InventedRuleBook.document(
        version: 7,
        seasons: [
          2027: [
            InventedRuleBook.water(
              118, name: "Musterbach", kind: "river", state: "north-rhine-westphalia",
              latitude: 52.3, longitude: 7.9)
          ]
        ]))

    #expect(document.version == 7)
    #expect(document.ruleBooks.map(\.season) == [2027])
    let water = try #require(document.ruleBooks.first?.waters.first)
    #expect(water.number == 118)
    #expect(water.name == "Musterbach")
    #expect(water.kind == .river)
    #expect(water.state == .northRhineWestphalia)
    #expect(water.place.latitude == 52.3)
    #expect(water.place.longitude == 7.9)
    #expect(
      water.page.absoluteString
        == "https://www.nwaev.de/index.php?section=gew_einz&nr=118&gewaess=fliess")
  }

  @Test func aRuleHasItsTextKindTimesSourceAndNote() throws {
    let rule = try #require(
      try rules(of: [
        InventedRuleBook.rule(
          "rods-and-bait", text: "Nur eine Rute.",
          periods: [("03-16", "05-15"), ("10-01", "01-31")], weekdays: ["saturday", "sunday"],
          atNight: true, onSite: true, source: "https://www.example.com/regeln.pdf",
          note: "Zwei Quellen.")
      ])?.first)

    #expect(rule.text == "Nur eine Rute.")
    #expect(rule.kind == .rodsAndBait)
    #expect(rule.periods.map(\.from.description) == ["03-16", "10-01"])
    #expect(rule.periods.map(\.to.description) == ["05-15", "01-31"])
    #expect(rule.weekdays == [.saturday, .sunday])
    #expect(rule.isAtNight)
    #expect(rule.isOnSite)
    #expect(rule.source.absoluteString == "https://www.example.com/regeln.pdf")
    #expect(rule.note == "Zwei Quellen.")
  }

  @Test func aRuleThatNamesNoTimeSignOrNoteHasNone() throws {
    let rule = try #require(try rules(of: [InventedRuleBook.rule()])?.first)

    #expect(rule.periods.isEmpty)
    #expect(rule.weekdays.isEmpty)
    #expect(!rule.isAtNight)
    #expect(!rule.isOnSite)
    #expect(rule.note == nil)
  }

  @Test(arguments: [
    ("ban", RuleKind.ban), ("rods-and-bait", .rodsAndBait), ("boats", .boats),
    ("access", .access), ("other", .other),
  ])
  func aRuleIsOfOneOfFiveKinds(name: String, kind: RuleKind) throws {
    #expect(try rules(of: [InventedRuleBook.rule(name)])?.map(\.kind) == [kind])
  }

  // MARK: Stretches and Banks

  @Test func aStretchHasItsNameDescriptionBanksAndTheMarkOfAnApproximateEnd() throws {
    let stretches = try water(
      InventedRuleBook.water(stretches: [
        InventedRuleBook.stretch(
          "Obere Strecke", description: "Vom Wehr bis zur Steinbrücke.", banks: ["right", "left"],
          approximateEnd: true),
        InventedRuleBook.stretch("Badebucht"),
      ])
    ).stretches

    #expect(stretches.map(\.name) == ["Obere Strecke", "Badebucht"])
    #expect(stretches.first?.description == "Vom Wehr bis zur Steinbrücke.")
    #expect(stretches.map(\.banks) == [[.left, .right], []])
    #expect(stretches.map(\.hasApproximateEnd) == [true, false])
  }

  @Test func aWaterMayHaveNoStretches() throws {
    #expect(try water(InventedRuleBook.water(stretches: nil)).stretches.isEmpty)
    #expect(try water(InventedRuleBook.water(stretches: [])).stretches.isEmpty)
  }

  @Test func aRuleNamesTheStretchesAndBanksItHoldsForOrNone() throws {
    let rules = try #require(
      try rules(of: [
        InventedRuleBook.rule(stretches: ["Obere Strecke", "Badebucht"], banks: ["west"]),
        InventedRuleBook.rule(),
      ]))

    #expect(rules.map(\.stretches) == [["Obere Strecke", "Badebucht"], []])
    #expect(rules.map(\.banks) == [[.west], []])
  }

  // MARK: Lines

  @Test func itHoldsTheLinesOfItsRiversWithTheirCredit() throws {
    let document = try RuleBookDocument(
      data: InventedRuleBook.document(lines: [
        InventedRuleBook.line(of: 118, [[52.1, 7.5], [52.2, 7.6], [52.3, 7.4]]),
        InventedRuleBook.line(of: 142, [[52.4, 8.1], [52.5, 8.2]]),
      ]))

    #expect(document.lines.map(\.water) == [118, 142])
    #expect(document.lines.first?.points.map(\.latitude) == [52.1, 52.2, 52.3])
    #expect(document.lines.first?.points.map(\.longitude) == [7.5, 7.6, 7.4])
    #expect(document.creditOfLines == "© Musterkarte")
  }

  @Test func itMayHoldNoLines() throws {
    let document = try RuleBookDocument(data: InventedRuleBook.document(lines: nil))

    #expect(document.lines.isEmpty)
    #expect(document.creditOfLines == nil)
  }

  @Test func aStretchMayHaveItsEndsOnALine() throws {
    let stretches = try water(
      InventedRuleBook.water(stretches: [
        InventedRuleBook.stretch("Obere Strecke", from: [52.1, 7.5], to: [52.2, 7.6]),
        InventedRuleBook.stretch("Badebucht"),
      ])
    ).stretches

    let ends = try #require(stretches[0].ends)
    #expect([ends.from.latitude, ends.from.longitude] == [52.1, 7.5])
    #expect([ends.to.latitude, ends.to.longitude] == [52.2, 7.6])
    #expect(stretches[1].ends == nil)
  }

  /// A Water that has no Rules of its own differs from one whose Rules nobody
  /// has entered.
  @Test func aWaterSaysWhetherItsRulesAreEntered() throws {
    #expect(try rules(of: nil) == nil)
    #expect(try rules(of: []) == [])
  }

  @Test func aWaterSaysWhereItsDepthMapLiesWhereItHasOne() throws {
    let address = "https://www.nwaev.de/00/script_bild.php?schub=42&bild=muster.jpg"

    #expect(
      try water(InventedRuleBook.water(depthMap: address)).depthMap?.absoluteString == address)
    #expect(try water(InventedRuleBook.water(depthMap: nil)).depthMap == nil)
  }

  @Test(arguments: ["", "muster.jpg", "http://www.nwaev.de/muster.jpg", "https:///muster.jpg"])
  func aDepthMapWithoutAnHTTPSAddressIsAnErrorWhichNamesTheWater(address: String) throws {
    let water = InventedRuleBook.water(505, name: "Mustersee", depthMap: address)

    #expect {
      try InventedRuleBook.ruleBook(of: [water])
    } throws: { error in
      guard case .broken(let fault) = error as? RuleBookDocumentError else { return false }
      return fault.contains("505 Mustersee") && fault.contains("depthMap")
    }
  }

  @Test("a Rule that is broken is an error, which names its Water", arguments: BrokenRule.allCases)
  func aRuleThatIsBrokenIsAnError(_ broken: BrokenRule) throws {
    let water = InventedRuleBook.water(505, name: "Mustersee", rules: [broken.rule])
    let data = try InventedRuleBook.document(seasons: [2027: [water]])

    #expect {
      try RuleBookValidation.faults(in: data)
    } throws: { error in
      guard case .broken(let fault) = error as? RuleBookDocumentError else { return false }
      return fault.contains("505 Mustersee") && fault.contains(broken.fault)
    }
  }

  @Test func theFishHaveTheirSourcesAndANote() throws {
    let fish = InventedRuleBook.fish(
      sources: ["https://www.example.com/masse.pdf", "https://www.example.com/zeiten.pdf"],
      note: "Zwei Quellen.")

    for fish in try [
      #require(InventedRuleBook.ruleBook(of: [InventedRuleBook.water()], fish: fish).fish),
      #require(InventedRuleBook.ruleBook(of: [InventedRuleBook.water(fish: fish)]).waters[0].fish),
    ] {
      #expect(fish.species.map(\.name) == ["Zander"])
      #expect(
        fish.sources.map(\.absoluteString)
          == ["https://www.example.com/masse.pdf", "https://www.example.com/zeiten.pdf"])
      #expect(fish.note == "Zwei Quellen.")
    }
  }

  @Test(
    "fish that are broken are an error, which names the Water they are entered at",
    arguments: BrokenFish.allCases)
  func fishThatAreBrokenAreAnError(_ broken: BrokenFish) throws {
    let water = InventedRuleBook.water(505, name: "Mustersee", fish: broken.fish)

    for (water, fish, place) in [
      (InventedRuleBook.water(), broken.fish, "ruleBooks[0].fish"),
      (water, InventedRuleBook.fish(), "505 Mustersee"),
    ] {
      #expect {
        try InventedRuleBook.ruleBook(of: [water], fish: fish)
      } throws: { error in
        guard case .broken(let fault) = error as? RuleBookDocumentError else { return false }
        return fault.contains(place) && fault.contains(broken.fault)
      }
    }
  }

  @Test func aPredatorRuleOfAWaterThatIsBrokenIsAnErrorWhichNamesTheWater() throws {
    let water = InventedRuleBook.water(
      505, name: "Mustersee", predatorRules: [InventedRuleBook.rule(source: nil)])

    #expect {
      try InventedRuleBook.ruleBook(of: [water])
    } throws: { error in
      guard case .broken(let fault) = error as? RuleBookDocumentError else { return false }
      return fault.contains("505 Mustersee") && fault.contains("source")
    }
  }

  @Test func oneWithoutARuleBookIsReadAsEmpty() throws {
    let document = try RuleBookDocument(data: InventedRuleBook.document(seasons: [:]))

    #expect(document.ruleBooks.isEmpty)
  }

  @Test("one that is broken is an error", arguments: BrokenDocument.allCases)
  func oneThatIsBrokenIsAnError(_ broken: BrokenDocument) throws {
    let data = try broken.data()

    #expect {
      try RuleBookDocument(data: data)
    } throws: { error in
      guard case .broken = error as? RuleBookDocumentError else { return false }
      return true
    }
  }

  @Test func aPlaceAtTheEdgeOfTheGlobeIsRead() throws {
    let edges = [InventedRuleBook.water(latitude: 90, longitude: -180)]

    let document = try RuleBookDocument(data: InventedRuleBook.document(seasons: [2027: edges]))

    #expect(document.ruleBooks.first?.waters.first?.place.latitude == 90)
  }

  @Test(arguments: [0, 2])
  func oneOfAnUnknownFormatIsAnError(format: Int) throws {
    // Nothing else in it can be read either: what a format holds is its own.
    let data = Data(#"{"format": \#(format), "books": "elsewhere"}"#.utf8)

    #expect(throws: RuleBookDocumentError.unknownFormat(format)) {
      try RuleBookDocument(data: data)
    }
  }

  private func rules(of rules: [[String: Any]]?) throws -> [Rule]? {
    try water(InventedRuleBook.water(rules: rules)).rules
  }

  private func water(_ water: [String: Any]) throws -> Water {
    try #require(try InventedRuleBook.ruleBook(of: [water]).waters.first)
  }
}

enum BrokenRule: CaseIterable {
  case withoutSource, sourceWithoutHTTPS, unknownKind, unknownWeekday, unknownBank
  case dayThatIsNone, monthThatIsNone, dayZero, dayInWords

  var rule: [String: Any] {
    switch self {
    case .withoutSource: InventedRuleBook.rule(source: nil)
    case .sourceWithoutHTTPS: InventedRuleBook.rule(source: "http://www.example.com/regeln")
    case .unknownKind: InventedRuleBook.rule("tents")
    case .unknownWeekday: InventedRuleBook.rule(weekdays: ["someday"])
    case .unknownBank: InventedRuleBook.rule(banks: ["upper"])
    case .dayThatIsNone: InventedRuleBook.rule(periods: [("02-01", "02-30")])
    case .monthThatIsNone: InventedRuleBook.rule(periods: [("13-01", "12-31")])
    case .dayZero: InventedRuleBook.rule(periods: [("01-00", "02-01")])
    case .dayInWords: InventedRuleBook.rule(periods: [("1. März", "05-01")])
    }
  }

  /// What the error says about it.
  var fault: String {
    switch self {
    case .withoutSource, .sourceWithoutHTTPS: "source"
    case .unknownKind: "tents"
    case .unknownWeekday: "someday"
    case .unknownBank: "upper"
    case .dayThatIsNone: "02-30"
    case .monthThatIsNone: "13-01"
    case .dayZero: "01-00"
    case .dayInWords: "1. März"
    }
  }
}

enum BrokenFish: CaseIterable {
  case withoutSources, noSource, sourceWithoutHTTPS, withoutSpecies, withoutName
  case unknownKeeping, unknownState, dayThatIsNone, sizeInWords

  var fish: [String: Any] {
    switch self {
    case .withoutSources: ["species": [InventedRuleBook.species("Zander", ["minimumSize": 45])]]
    case .noSource: InventedRuleBook.fish(sources: [])
    case .sourceWithoutHTTPS:
      InventedRuleBook.fish(sources: ["https://www.example.com/", "http://www.example.com/"])
    case .withoutSpecies: ["sources": ["https://www.example.com/"]]
    case .withoutName: InventedRuleBook.fish([["minimumSize": 45]])
    case .unknownKeeping: withZander(["keeping": "perhaps"])
    case .unknownState:
      InventedRuleBook.fish([
        InventedRuleBook.species("Zander", inStates: ["bavaria": ["minimumSize": 45]])
      ])
    case .dayThatIsNone:
      withZander(["closedSeason": InventedRuleBook.period("02-01", "02-30")])
    case .sizeInWords: withZander(["minimumSize": "45 cm"])
    }
  }

  /// What the error says about it.
  var fault: String {
    switch self {
    case .withoutSources, .noSource, .sourceWithoutHTTPS: "sources"
    case .withoutSpecies: "species"
    case .withoutName: "name"
    case .unknownKeeping: "perhaps"
    case .unknownState: "bavaria"
    case .dayThatIsNone: "02-30"
    case .sizeInWords: "minimumSize"
    }
  }

  private func withZander(_ values: [String: Any]) -> [String: Any] {
    InventedRuleBook.fish([InventedRuleBook.species("Zander", values)])
  }
}

enum BrokenDocument: CaseIterable {
  case empty, noJSON, cutOff, withoutFormat, unknownKind, unknownState
  case latitudeOffTheGlobe, longitudeOffTheGlobe, pageWithoutHTTPS, pageWithoutHost
  case stretchWithoutName, stretchWithoutDescription, unknownBank, stretchWithOneEnd
  case linesWithoutCredit, lineOfOnePoint, linePointWithoutLongitude, linePointOffTheGlobe

  func data() throws -> Data {
    switch self {
    case .empty: Data()
    case .noJSON: Data("<html></html>".utf8)
    case .cutOff: try InventedRuleBook.document().dropLast(20)
    case .withoutFormat: Data(#"{"version": 1, "ruleBooks": []}"#.utf8)
    case .unknownKind: try document(InventedRuleBook.water(kind: "sea"))
    case .unknownState: try document(InventedRuleBook.water(state: "bavaria"))
    case .latitudeOffTheGlobe: try document(InventedRuleBook.water(latitude: 90.1))
    case .longitudeOffTheGlobe: try document(InventedRuleBook.water(longitude: -180.1))
    case .pageWithoutHTTPS:
      try document(InventedRuleBook.water(page: "http://www.nwaev.de/index.php?nr=505"))
    case .pageWithoutHost: try document(InventedRuleBook.water(page: "https:index.php"))
    case .stretchWithoutName:
      try document(InventedRuleBook.water(stretches: [["description": "Vom Wehr an."]]))
    case .stretchWithoutDescription:
      try document(InventedRuleBook.water(stretches: [["name": "Obere Strecke"]]))
    case .unknownBank:
      try document(
        InventedRuleBook.water(stretches: [InventedRuleBook.stretch(banks: ["upper"])]))
    case .stretchWithOneEnd:
      try document(
        InventedRuleBook.water(stretches: [InventedRuleBook.stretch(from: [52.1, 7.5])]))
    case .linesWithoutCredit:
      Data(#"{"format": 1, "version": 1, "ruleBooks": [], "openStreetMap": {"lines": []}}"#.utf8)
    case .lineOfOnePoint: try document(lineThrough: [[52.1, 7.5]])
    case .linePointWithoutLongitude: try document(lineThrough: [[52.1, 7.5], [52.2]])
    case .linePointOffTheGlobe: try document(lineThrough: [[52.1, 7.5], [52.2, 180.1]])
    }
  }

  private func document(lineThrough points: [[Double]]) throws -> Data {
    try InventedRuleBook.document(lines: [InventedRuleBook.line(of: 505, points)])
  }

  private func document(_ water: [String: Any]) throws -> Data {
    try InventedRuleBook.document(seasons: [2027: [water]])
  }
}
