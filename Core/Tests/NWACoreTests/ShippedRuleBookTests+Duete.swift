import Foundation
import NWACore
import Testing

// The two Waters of the Düte in the Rule book that ships with the app: 115 in Lower
// Saxony and 118 in North Rhine-Westphalia. Their periods, which the Nette 172 has
// too, are tested with the Rules of several Waters.

extension ShippedRuleBookTests {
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

  /// The club closes one without saying which. The app has it where the river falls
  /// over one, says so where it describes the Stretch, and asks for the same distance
  /// at every other.
  @Test func atTheRampTheBankIsClosedTooAndItsStretchSaysThatTheClubDoesNotNameIt() throws {
    let rule = try #require(
      try water(115).rules?.first { $0.stretches == ["Sohlgleite in Atter"] })

    #expect(rule.kind == .ban)
    for words in ["Ufer", "jeder anderen Sohlgleite", "50 m", "Schilder"] {
      #expect(rule.text.contains(words), "\(words)")
    }
    let ramp = try #require(
      try water(115).stretches.first { $0.name == "Sohlgleite in Atter" })
    #expect(ramp.description.contains("nennt keinen Ort"))
  }

  @Test func atTheDuete115ASignClosesTheRightBankWhileThereIsHunting() throws {
    let rules = try #require(try water(115).rules).filter(\.isOnSite)

    #expect(rules.map(\.kind) == [.ban])
    #expect(rules.first?.banks == [.right])
    #expect(try report(on: 115, at: "2027-06-15T12:00:00+02:00").status == .limited)
  }

  /// The Permit and the page end 115 at the border of the state, and the two sketches
  /// 1.9 km farther up, at the bridge of the Birkenallee.
  @Test func theDuete115EndsAtTheBorderOfTheStateAndSaysThatTheSketchesDisagree() throws {
    let last = try #require(try water(115).stretches.last)
    let first = try #require(try water(118).stretches.first)
    let ends = try #require(last.ends)

    #expect(last.name == "Birkenallee bis Landesgrenze")
    #expect(ends.to == first.ends?.from)
    let bridge = [52.29192, 7.94607]
    #expect(FlatLine([[ends.from.latitude, ends.from.longitude], bridge]).length < 3)
    #expect((1_850...1_950).contains(try length(of: last, of: 115)))
    for stretch in [last, first] {
      for word in ["Skizzen", "Birkenallee", "Erlaubnisschein"] {
        #expect(stretch.description.contains(word), "\(stretch.name): \(word)")
      }
    }
  }
}
