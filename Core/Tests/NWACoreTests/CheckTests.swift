import Foundation
import NWACore
import Testing

/// Which Checks count, by what the sheet of an invented Water says.
@Suite("The User's Check of a Water")
struct CheckTests {
  private static let checked = "Regeln zuletzt geprüft am 10. Januar 2027"
  private static let unchecked = "Noch nicht geprüft"

  /// Each installed app works the fingerprint out by itself, so a change of how that is
  /// done would lapse every Check in the apps not yet updated.
  @Test func aCheckWithTheFingerprintOfTheRulesCounts() throws {
    #expect(try check(of: CheckedWater()) == Self.checked)
  }

  @Test("what changes no Rule of the Water lapses no Check", arguments: SameRules.allCases)
  func whatChangesNoRuleOfTheWaterLapsesNoCheck(_ same: SameRules) throws {
    #expect(try check(of: same.water, beside: same.otherWater) == Self.checked)
  }

  @Test func theLayoutOfTheDocumentLapsesNoCheck() throws {
    let document = try JSONSerialization.jsonObject(with: data(CheckedWater().water))

    let laidOut = try JSONSerialization.data(
      withJSONObject: document, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])

    #expect(try check(in: laidOut) == Self.checked)
  }

  @Test("a change to the Rules of the Water lapses its Check", arguments: ChangedRules.allCases)
  func aChangeToTheRulesOfTheWaterLapsesItsCheck(_ changed: ChangedRules) throws {
    #expect(try check(of: changed.water) == Self.unchecked)
  }

  @Test(arguments: ["2027-02-29", "2027-1-10", "10. Januar 2027", ""])
  func aDateThatIsNoneIsAnErrorWhichNamesTheWater(date: String) throws {
    let water = CheckedWater.with {
      $0.check = ["date": date, "fingerprint": CheckedWater.fingerprint]
    }

    #expect {
      try check(of: water)
    } throws: { error in
      guard case .broken(let fault) = error as? RuleBookDocumentError else { return false }
      return fault.contains("505 Mustersee") && fault.contains("\(date) is no day")
    }
  }

  private func check(
    of water: CheckedWater, beside other: [String: Any] = InventedRuleBook.water(506)
  ) throws -> String? {
    try check(in: data(other, water.water))
  }

  private func data(_ waters: [String: Any]...) throws -> Data {
    try InventedRuleBook.document(seasons: [2027: waters])
  }

  private func check(in document: Data) throws -> String? {
    let ruleBook = try #require(try RuleBookDocument(data: document).ruleBooks.first)
    let now = try Date("2027-06-15T12:00:00+02:00", strategy: .iso8601)
    return WaterSheet(try #require(ruleBook.water(505, at: now))).check
  }
}

/// What may change in a document without a change to the Rules of the checked Water.
enum SameRules: CaseIterable {
  case orderOfTheRules, orderOfTheStretches, orderOfTheTimes, orderOfTheSpecies
  case place, rulesOfAnotherWater

  var water: CheckedWater {
    .with {
      switch self {
      case .orderOfTheRules: $0.rules?.reverse()
      case .orderOfTheStretches: $0.stretches.reverse()
      case .orderOfTheTimes:
        $0.rules?[0]["periods"] = [
          InventedRuleBook.period("10-01", "12-31"), InventedRuleBook.period("02-15", "03-15"),
        ]
        $0.rules?[0]["weekdays"] = ["friday", "tuesday"]
      case .orderOfTheSpecies: $0.species.reverse()
      case .place: $0.latitude = 52.5
      case .rulesOfAnotherWater: break
      }
    }
  }

  var otherWater: [String: Any] {
    InventedRuleBook.water(
      506, rules: self == .rulesOfAnotherWater ? [InventedRuleBook.rule()] : [])
  }
}

/// What a Check of the Water covers, each with a change.
enum ChangedRules: CaseIterable {
  case firstDay, text, kind, weekday, night, sign, source, note, bankOfARule, stretchOfARule
  case newRule, noRules, notEntered
  case nameOfAStretch, description, bank, endOnTheMap, approximateEnd, newStretch
  case size, closedSeason, sourceOfTheFish, noteOnTheFish, noFish
  case dateOfThePredatorRule, noPredatorRule, theGeneralPredatorRule
  case anotherFingerprint

  var water: CheckedWater {
    .with {
      switch self {
      case .firstDay:
        $0.rules?[0]["periods"] = [
          InventedRuleBook.period("02-16", "03-15"), InventedRuleBook.period("10-01", "12-31"),
        ]
      case .text: $0.rules?[0]["text"] = "Kein Angeln!"
      case .kind: $0.rules?[0]["kind"] = "boats"
      case .weekday: $0.rules?[0]["weekdays"] = ["tuesday", "saturday"]
      case .night: $0.rules?[0]["atNight"] = true
      case .sign: $0.rules?[0]["onSite"] = true
      case .source: $0.rules?[0]["source"] = "https://www.example.com/neu"
      case .note: $0.rules?[1]["note"] = nil
      case .bankOfARule: $0.rules?[0]["banks"] = ["right"]
      case .stretchOfARule: $0.rules?[0]["stretches"] = nil
      case .newRule: $0.rules?.append(InventedRuleBook.rule("boats", text: "Keine Boote."))
      case .noRules: $0.rules = []
      case .notEntered: $0.rules = nil
      case .nameOfAStretch: $0.stretches[1]["name"] = "Bucht"
      case .description: $0.stretches[1]["description"] = "Hinter dem Steg."
      case .bank: $0.stretches[0]["banks"] = ["left"]
      case .endOnTheMap: $0.stretches[0]["to"] = ["latitude": 52.20001, "longitude": 7.6]
      case .approximateEnd: $0.stretches[1]["approximateEnd"] = nil
      case .newStretch: $0.stretches.append(InventedRuleBook.stretch("Bucht"))
      case .size: $0.species[0]["maximumSize"] = 86
      case .closedSeason: $0.species[1]["closedSeason"] = InventedRuleBook.period("03-15", "05-16")
      case .sourceOfTheFish: $0.sourceOfTheFish = "https://www.example.com/neu"
      case .noteOnTheFish: $0.noteOnTheFish = "Zwei Quellen."
      case .noFish: $0.hasFish = false
      case .dateOfThePredatorRule:
        $0.predatorRules?[0]["periods"] = [InventedRuleBook.period("02-01", "05-01")]
      case .noPredatorRule: $0.predatorRules = []
      case .theGeneralPredatorRule: $0.predatorRules = nil
      case .anotherFingerprint: $0.check?["fingerprint"] = ""
      }
    }
  }
}
