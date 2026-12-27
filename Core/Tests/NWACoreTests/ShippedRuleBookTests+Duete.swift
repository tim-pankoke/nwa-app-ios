import Foundation
import NWACore
import Testing

// The two Waters of the Düte in the Rule book that ships with the app: 115 in Lower
// Saxony and 118 in North Rhine-Westphalia, with the same periods.

extension ShippedRuleBookTests {
  /// It is limited too while two rods are allowed, since that Rule holds for a part
  /// of the year.
  @Test(
    "the Düte has three periods: closed, one rod with lures, two rods",
    arguments: [115, 118],
    [
      ("2027-01-01T00:00:00+01:00", .closed, nil), ("2027-03-15T23:59:59+01:00", .closed, nil),
      ("2027-03-16T00:00:00+01:00", .limited, oneRodWithLures),
      ("2027-05-15T23:59:59+02:00", .limited, oneRodWithLures),
      ("2027-05-16T00:00:00+02:00", .limited, twoRods),
      ("2027-10-14T23:59:59+02:00", .limited, twoRods),
      ("2027-10-15T00:00:00+02:00", .closed, nil), ("2027-12-31T23:59:59+01:00", .closed, nil),
    ] as [(String, Status, String?)])
  func theDuete(number: Int, at time: (moment: String, status: Status, limit: String?)) throws {
    #expect(try report(on: number, at: time.moment).status == time.status)
    #expect(
      try limitsOfAPeriod(at: number, holdingAt: time.moment) == [time.limit].compactMap(\.self))
  }

  static let oneRodWithLures =
    "Höchstens 1 Rute, und nur mit Kunstködern. "
    + "Nachbildungen von Maden oder Würmern sind nicht erlaubt."
  static let twoRods =
    "Höchstens 2 Ruten mit beliebigem Köder, "
    + "oder stattdessen 1 Spinnrute, 1 Senke oder 1 Krebsteller."

  /// In summer, when no period closes the rest. What is closed on one Bank alone is
  /// open on the other.
  @Test func atTheDuete115TheClosedPartsAreThoseOfTheClubsSketch() throws {
    #expect(
      try closedParts(of: 115, at: "2027-06-15T12:00:00+02:00") == [
        "Stahlwerk bis Malberger Straße",
        "Am Reiterhof in Holzhausen, left",
        "Im Dütetal bis Hermann-Ehlers-Straße",
        "Mühlenarm am Gut Sutthausen",
        "Umflut am Gut Sutthausen",
        "An der Dütekolksiedlung",
        "Vor der Lengericher Landstraße",
        "Vor dem Tecklenburger Fußweg, right",
        "Vor der Mündung des Wilkenbachs, right",
        "Am Hüninger Weg, right",
        "Sohlgleite in Atter",
      ])
  }

  @Test func theDuete118IsClosedAllYearAroundItsTwoMills() throws {
    #expect(
      try closedParts(of: 118, at: "2027-06-15T12:00:00+02:00") == [
        "Vor der Holzbrücke an Tüchters Mühle", "An der Mühle Bohle",
      ])
  }

  /// The club closes 50 m on either side, about 30 m above the two bridges, and 30 m
  /// below the mill, whose bridge is about 25 m above the end of its pool.
  @Test(arguments: [
    (115, "Sohlgleite in Atter", 170.0...190),
    (118, "Vor der Holzbrücke an Tüchters Mühle", 28...32),
    (118, "An der Mühle Bohle", 65...95),
  ])
  func aClosedPartIsAsLongAsTheClubSays(
    number: Int, name: String, metres: ClosedRange<Double>
  ) throws {
    let stretch = try #require(try water(number).stretches.first { $0.name == name })

    #expect(stretch.hasApproximateEnd)
    #expect(metres.contains(try length(of: stretch, of: number)))
  }

  /// The mill arm and the western one around the manor of Sutthausen, by the two
  /// bridges of the Von-Korff-Allee in OpenStreetMap. The club closes both down to it.
  @Test func theDuete115HasBothArmsAtSutthausen() throws {
    let arms = try lines(of: 115).map { FlatLine($0.points) }
    let bridges = [[52.23487, 8.01440], [52.23395, 8.01173]].map(FlatLine.point)

    try #require(arms.count == 2)
    for (arm, bridge) in zip(arms, bridges) { #expect(arm.distance(to: bridge) < 3) }
    #expect(arms[0].distance(to: bridges[1]) > 100)
    #expect(arms[1].distance(to: bridges[0]) > 100)
    let ends = try water(115).stretches
      .filter { ["Mühlenarm am Gut Sutthausen", "Umflut am Gut Sutthausen"].contains($0.name) }
      .compactMap(\.ends)
    for (end, bridge) in zip(ends, bridges) {
      #expect(FlatLine([end.from, end.to]).distance(to: bridge) < 3)
    }
    #expect(ends.count == 2 && ends.first?.from == ends.last?.from)
  }

  /// The club names a ramp without its place. The app has it where the river falls
  /// over one, and says so.
  @Test func atTheRampTheBankIsClosedTooAndANoteSaysThatItsPlaceIsOpen() throws {
    let rule = try #require(
      try water(115).rules?.first { $0.stretches == ["Sohlgleite in Atter"] })

    #expect(rule.kind == .ban)
    #expect(rule.text.contains("Ufer"))
    let note = try #require(rule.note)
    for word in ["50 m", "nennt", "Schilder"] { #expect(note.contains(word)) }
  }

  @Test func atTheDuete115ASignClosesTheRightBankWhileThereIsHunting() throws {
    let rules = try #require(try water(115).rules).filter(\.isOnSite)

    #expect(rules.map(\.kind) == [.ban])
    #expect(rules.first?.banks == [.right])
    #expect(try report(on: 115, at: "2027-06-15T12:00:00+02:00").status == .limited)
  }

  /// The Permit and the page end 115 at the border of the state, and the two sketches
  /// at the bridge of the Birkenallee.
  @Test func theDuete115EndsWhere118BeginsAtTheBorderOfTheState() throws {
    let end = try #require(
      try water(115).stretches.first { $0.name == "Sohlgleite in Atter bis Landesgrenze" })
    let start = try #require(try water(118).stretches.first)

    #expect(end.ends?.to == start.ends?.from)
    #expect(end.hasApproximateEnd && start.hasApproximateEnd)
  }

  /// They hold all year, so that they change no Status.
  @Test(
    "the Rules on hooks, driving and parking are listed all year",
    arguments: [
      (115, RuleKind.rodsAndBait, "Nur Schonhaken"), (115, .access, "Im Stavern"),
      (118, .rodsAndBait, "Nur Schonhaken"), (118, .access, "Mühle Bohle"),
      (118, .access, "Alter Mühlenweg"),
      (171, .rodsAndBait, "Nur Schonhaken"), (171, .rodsAndBait, oneRodWithLures),
      (172, .rodsAndBait, "Nur Schonhaken"), (504, .access, "Betriebsweg"),
    ])
  func isListedAllYear(number: Int, kind: RuleKind, words: String) throws {
    let rules = try #require(try water(number).rules)
    let rule = try #require(rules.first { $0.kind == kind && $0.text.contains(words) })

    #expect(rule.periods.isEmpty && rule.weekdays.isEmpty && !rule.isAtNight)
    #expect(rule.stretches.isEmpty && rule.banks.isEmpty)
  }
}
