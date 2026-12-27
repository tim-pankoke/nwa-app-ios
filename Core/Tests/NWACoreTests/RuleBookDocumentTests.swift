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
}

enum BrokenDocument: CaseIterable {
  case empty, noJSON, cutOff, withoutFormat, unknownKind, unknownState
  case latitudeOffTheGlobe, longitudeOffTheGlobe, pageWithoutHTTPS, pageWithoutHost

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
    }
  }

  private func document(_ water: [String: Any]) throws -> Data {
    try InventedRuleBook.document(seasons: [2027: [water]])
  }
}
