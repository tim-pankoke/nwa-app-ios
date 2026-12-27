import Foundation
import NWACore
import Testing

/// The command that enters a Check, on invented documents and on the shipped one.
@Suite("Entering a Check")
struct CheckEntryTests {
  /// The day is that in Berlin, where the 10th has begun.
  private static let moment = "2027-01-09T23:30:00Z"
  private static let checked = "Regeln zuletzt geprüft am 10. Januar 2027"
  private static let unchecked = "Noch nicht geprüft"

  @Test func theGivenWatersAreCheckedOnTheDayAndNoOther() throws {
    let document = try InventedRuleBook.document(
      seasons: [2027: [505, 506, 520].map { InventedRuleBook.water($0, rules: []) }])

    let entered = try enter([520, 505, 520], in: document)

    #expect(try checks(in: entered) == [505: Self.checked, 506: Self.unchecked, 520: Self.checked])
  }

  /// It writes a Check behind the link to the club's page, laid out like the Water.
  @Test func nothingElseOfTheDocumentChangesButItsVersion() throws {
    func document(version: Int, checks: (String, String) = ("", "")) -> String {
      """
      { "format": 1, "version":  \(version), "ruleBooks": [
        { "season": 2027, "waters": [
          {
            "number": 505, "name": "\\"Muster\\\\\\"]} see",
            "kind": "still", "state": "lower-saxony",
            "place": { "latitude": 52.40, "longitude": 8 },
            "page": "https://www.example.com/505"\(checks.0),
            "rules": []
          },
          { "number": 506, "name": "Teich", "kind": "still", "state": "lower-saxony",
            "place": { "latitude": 52.40, "longitude": 8 },
            "rules": [], "page": "https://www.example.com/506"\(checks.1) }
        ] }
      ] }

      """
    }

    let entered = try enter([506, 505], in: Data(document(version: 9).utf8))

    // The fingerprint is the SHA-256 of `{"rules":[]}`.
    let fingerprint = "da506c8a9c8a9f31aa00eaeef23d49764b9ace97158a1a0a7aa628e6d446b0fb"
    let checks = (
      """
      ,
            "check": {
              "date": "2027-01-10",
              "fingerprint": "\(fingerprint)"
            }
      """, #", "check": { "date": "2027-01-10", "fingerprint": "\#(fingerprint)" }"#
    )
    #expect(String(decoding: entered, as: UTF8.self) == document(version: 10, checks: checks))
  }

  @Test func aNewCheckTakesThePlaceOfTheFormerOne() throws {
    let document = try InventedRuleBook.document(seasons: [2027: [CheckedWater().water]])

    let entered = try enter([505], at: "2027-03-01T12:00:00+01:00", in: document)

    #expect(try checks(in: entered) == [505: "Regeln zuletzt geprüft am 1. März 2027"])
    #expect(String(decoding: entered, as: UTF8.self).ranges(of: #""check""#).count == 1)
  }

  @Test func itChecksTheRulesOfTheNewestSeason() throws {
    let waters = [InventedRuleBook.water(505, rules: [])]
    let document = try InventedRuleBook.document(seasons: [2027: waters, 2028: waters])

    let entered = try enter([505], in: document)

    #expect(try checks(in: entered, season: 2027) == [505: Self.unchecked])
    #expect(try checks(in: entered, season: 2028) == [505: Self.checked])
  }

  @Test(arguments: [
    ([999], "999 is no Water of the Rule book"),
    ([506], "506 Mustersee has no Rules entered"),
    ([300], "300 Mustersee is a Canal Water, for which the app has no Rules"),
  ])
  func itRefusesAWaterThatCannotBeChecked(numbers: [Int], reason: String) throws {
    let document = try InventedRuleBook.document(
      seasons: [
        2027: [
          InventedRuleBook.water(505, rules: []), InventedRuleBook.water(506),
          InventedRuleBook.water(300, kind: "canal"),
        ]
      ])

    // Beside one that can be checked, none is entered either.
    for numbers in [numbers, [505] + numbers] {
      #expect(throws: CheckRefusal([reason])) { try enter(numbers, in: document) }
    }
  }

  /// The User has to name what they have compared.
  @Test(arguments: [CheckScope.all, .unchecked, .waters([])])
  func itRefusesToCheckWatersThatNobodyNames(scope: CheckScope) throws {
    let document = try InventedRuleBook.document(
      seasons: [2027: [InventedRuleBook.water(505, rules: [])]])

    #expect(throws: CheckRefusal(["Name the Waters by their numbers"])) {
      try CheckEntry.document(document, withChecksOf: scope, at: .now)
    }
  }

  @Test func itNamesEveryWaterItRefuses() throws {
    let document = try InventedRuleBook.document(seasons: [2027: [InventedRuleBook.water(506)]])

    #expect(
      throws: CheckRefusal([
        "506 Mustersee has no Rules entered", "999 is no Water of the Rule book",
      ])
    ) { try enter([506, 999], in: document) }
  }

  @Test func withoutARuleBookNoneIsEntered() throws {
    let document = try InventedRuleBook.document(seasons: [:])

    #expect(throws: CheckRefusal(["The document holds no Rule book"])) {
      try enter([505], in: document)
    }
  }

  /// Every line of it stays as it is but that of the version.
  @Test func inTheShippedDocumentEachWaterWithRulesCanBeChecked() throws {
    let document = try RuleBookDocument.shippedData()
    let waters = try #require(try RuleBookDocument(data: document).ruleBooks.last).waters
    let numbers = waters.filter { $0.rules != nil }.map(\.number)

    let entered = try enter(numbers, in: document)

    #expect(try RuleBookValidation.faults(in: entered) == [])
    #expect(try Set(checks(in: entered).filter { $0.value == Self.checked }.keys) == Set(numbers))
    #expect(try withoutChecks(entered) == withoutChecks(document))
  }

  /// The lines of a document without those of its Checks and of its version.
  private func withoutChecks(_ document: Data) throws -> [Substring] {
    String(decoding: document, as: UTF8.self)
      .replacing(/\n *"check": \{[^}]*\},/, with: "")
      .replacing(/"version": \d+/, with: "").split(separator: "\n")
  }

  private func enter(
    _ numbers: [Int], at moment: String = moment, in document: Data
  ) throws -> Data {
    try CheckEntry.document(
      document, withChecksOf: .waters(numbers), at: Date(moment, strategy: .iso8601))
  }

  /// The numbers of a Season's Waters, each with what its sheet says about the Check.
  private func checks(in document: Data, season: Int = 2027) throws -> [Int: String?] {
    let ruleBook = try #require(
      try RuleBookDocument(data: document).ruleBooks.first { $0.season == season })
    let moment = try Date("\(season)-06-15T12:00:00+02:00", strategy: .iso8601)
    return try Dictionary(
      uniqueKeysWithValues: ruleBook.waters.map { water in
        (water.number, WaterSheet(try #require(ruleBook.water(water.number, at: moment))).check)
      })
  }
}
