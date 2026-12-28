import Foundation
import NWACore
import Testing

/// The notice on the map and in the sheet of a Water, while the Predator Rule of an
/// invented Rule book holds.
@MainActor @Suite("The notice on lures")
struct LureNoticeTests {
  private static let general = "Unabhängig davon gilt bis 15. Mai: Keine Kunstköder."
  private static let onTheMap = "An den meisten Gewässern gilt bis 15. Mai: Keine Kunstköder."

  /// The first and the last day of its period are part of it, and count in Berlin.
  @Test(arguments: [
    ("2027-01-31T22:59:59Z", false), ("2027-01-31T23:00:00Z", true),
    ("2027-05-15T21:59:59Z", true), ("2027-05-15T22:00:00Z", false),
  ])
  func itShowsWhileTheRuleHolds(moment: String, holds: Bool) throws {
    let map = try map(of: [InventedRuleBook.water(505)], at: moment)

    #expect(map.openSheet?.lureNotice?.text == (holds ? Self.general : nil))
    #expect(map.notice?.text == (holds ? Self.onTheMap : nil))
    #expect(map.notice?.link == nil)
  }

  // MARK: A Water's own

  /// One with other dates of its own names these, also where the General Rule
  /// doesn't hold yet or no longer does.
  @Test(arguments: [
    ("2027-01-01T12:00:00+01:00", true, false), ("2027-02-01T12:00:00+01:00", true, true),
    ("2027-04-30T12:00:00+02:00", true, true), ("2027-05-01T12:00:00+02:00", false, true),
  ])
  func aWatersOwnPredatorRuleReplacesTheGeneralOne(
    moment: String, atTheWater: Bool, onTheMap: Bool
  ) throws {
    let water = InventedRuleBook.water(505, predatorRules: [Self.rule("01-01", "04-30")])

    let map = try map(of: [water], at: moment)

    #expect(
      map.openSheet?.lureNotice?.text
        == (atTheWater ? "Unabhängig davon gilt bis 30. April: Keine Kunstköder." : nil))
    #expect(map.notice?.text == (onTheMap ? Self.onTheMap : nil))
  }

  @Test func aWaterWithoutAPredatorRuleHasNoNotice() throws {
    let map = try map(
      of: [InventedRuleBook.water(505, predatorRules: [])], at: "2027-04-10T12:00:00+02:00")

    #expect(map.openSheet?.lureNotice?.text == nil)
    #expect(map.notice?.text == Self.onTheMap)
  }

  /// Its sheet says so, and the map only what holds at most Waters.
  @Test func whereTheSourcesDisagreeOnAPredatorRuleANoteSaysSo() throws {
    let note = "Die Seite des Sees erlaubt Kunstköder. Die App folgt der strengeren Regel."
    let water = InventedRuleBook.water(
      505, predatorRules: [Self.rule("02-01", "05-15", note: note)])

    let with = try map(of: [water], at: "2027-04-10T12:00:00+02:00")
    let without = try map(of: [InventedRuleBook.water(505)], at: "2027-04-10T12:00:00+02:00")

    #expect(with.openSheet?.lureNotice?.text == Self.general)
    #expect(with.openSheet?.lureNotice?.note == note)
    #expect(with.notice?.text == Self.onTheMap)
    #expect(without.openSheet?.lureNotice?.note == nil)
  }

  /// It holds at a Water whether or not anybody has entered the Rules of it.
  @Test(arguments: [nil, [], ["ban"]] as [[String]?])
  func itChangesNoStatus(rules: [String]?) throws {
    let own = InventedRuleBook.water(
      505, rules: rules?.map { InventedRuleBook.rule($0) },
      predatorRules: [Self.rule("01-01", "04-30")])
    let general = InventedRuleBook.water(505, rules: rules?.map { InventedRuleBook.rule($0) })

    let before = try map(of: [general], at: "2027-01-31T12:00:00+01:00")
    let with = try map(of: [general], at: "2027-04-10T12:00:00+02:00")
    let withItsOwn = try map(of: [own], at: "2027-04-10T12:00:00+02:00")

    #expect(with.openSheet?.lureNotice?.text == Self.general)
    #expect(with.pins.map(\.look) == before.pins.map(\.look))
    #expect(with.openSheet?.answer == before.openSheet?.answer)
    #expect(withItsOwn.pins.map(\.look) == before.pins.map(\.look))
    #expect(withItsOwn.openSheet?.answer == before.openSheet?.answer)
  }

  // MARK: Where it is absent

  /// The sheet of the Water has its own. Only there and then does the text leave no room.
  @Test func inAMuchLargerTextItGivesWayToAWaterFromTheSearch() throws {
    let map = try map(of: [InventedRuleBook.water(505)], at: "2027-04-10T12:00:00+02:00")
    #expect(map.notice(inAMuchLargerText: true)?.text == Self.onTheMap)

    _ = map.goTo(505)
    #expect(map.notice(inAMuchLargerText: true) == nil)
    #expect(map.notice(inAMuchLargerText: false)?.text == Self.onTheMap)
    #expect(map.openSheet?.lureNotice?.text == Self.general)

    map.close()
    #expect(map.notice(inAMuchLargerText: true)?.text == Self.onTheMap)
  }

  @Test func atACanalWaterItIsAbsent() throws {
    let map = try map(
      of: [InventedRuleBook.water(505, kind: "canal")], at: "2027-04-10T12:00:00+02:00")

    #expect(map.openSheet?.lureNotice?.text == nil)
  }

  /// There the map says that the year has no Rules instead.
  @Test func inAYearWithoutARuleBookItIsAbsent() throws {
    let map = try map(of: [InventedRuleBook.water(505)], at: "2028-04-10T12:00:00+02:00")

    #expect(map.openSheet?.lureNotice?.text == nil)
    #expect(map.notice?.text.hasPrefix("Die App hat für 2028 keine Regeln") == true)
  }

  @Test(arguments: [nil, []] as [[String]?])
  func aRuleBookWithoutAPredatorRuleHasNoNotice(rules: [String]?) throws {
    let map = try map(
      of: [InventedRuleBook.water(505)],
      predatorRules: rules?.map { InventedRuleBook.rule($0) }, at: "2027-04-10T12:00:00+02:00")

    #expect(map.openSheet?.lureNotice?.text == nil)
    #expect(map.notice == nil)
  }

  /// Also where its period spells that out.
  @Test(arguments: [nil, [("01-01", "12-31")]] as [[(String, String)]?])
  func aPredatorRuleOfAllYearNamesNoLastDay(periods: [(String, String)]?) throws {
    let rule = InventedRuleBook.rule("rods-and-bait", text: "Keine Kunstköder.", periods: periods)

    let map = try map(
      of: [InventedRuleBook.water(505)], predatorRules: [rule], at: "2027-04-10T12:00:00+02:00")

    #expect(
      map.openSheet?.lureNotice?.text == "Unabhängig davon gilt ganzjährig: Keine Kunstköder.")
  }

  private func map(
    of waters: [[String: Any]], predatorRules: [[String: Any]]? = [rule("02-01", "05-15")],
    at moment: String
  ) throws -> MapModel {
    let now = try Date(moment, strategy: .iso8601)
    let document = try InventedRuleBook.document(
      seasons: [2027: waters], predatorRules: predatorRules)
    let map = MapModel(launch: .invented(with: document, now: { now }))
    map.open(505)
    return map
  }

  private static func rule(
    _ from: String, _ to: String, note: String? = nil
  ) -> [String: Any] {
    InventedRuleBook.rule(
      "rods-and-bait", text: "Keine Kunstköder.", periods: [(from, to)], note: note)
  }
}
