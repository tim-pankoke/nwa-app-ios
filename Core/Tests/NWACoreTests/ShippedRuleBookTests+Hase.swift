import Foundation
import NWACore
import Testing

// The Waters of the Hase and the Alfsee's feeder in the Rule book that ships with the
// app. The times of 142, 143 and 145 are tested with the Rules of single Waters.

extension ShippedRuleBookTests {
  /// 26 October, 2 November and 28 December 2027 are Tuesdays, 3 November is a
  /// Wednesday.
  @Test(
    "the Hase 148 is closed on Tuesdays in November and December",
    arguments: [
      ("2027-01-05T12:00:00+01:00", Status.open), ("2027-10-26T12:00:00+02:00", .open),
      ("2027-11-01T23:59:59+01:00", .open), ("2027-11-02T00:00:00+01:00", .closed),
      ("2027-11-02T23:59:59+01:00", .closed), ("2027-11-03T00:00:00+01:00", .open),
      ("2027-12-28T12:00:00+01:00", .closed), ("2027-12-31T12:00:00+01:00", .open),
    ])
  func theHase148(moment: String, status: Status) throws {
    #expect(try report(on: 148, at: moment).status == status)
  }

  /// The club names one, on the west side of the river, without its place. Two are
  /// there.
  @Test func theSideArmsOfTheHase148AreClosedAllYear() throws {
    let arms = ["Oberer Seitenarm unterhalb der K 138", "Unterer Seitenarm unterhalb der K 138"]
    #expect(try closedParts(of: 148, at: "2027-06-15T12:00:00+02:00") == arms)

    let rule = try #require(try water(148).rules?.first { $0.stretches == Set(arms) })
    #expect(rule.text.contains("betreten"))
    #expect(rule.note?.contains("Zaun") ?? false)
    #expect(try water(148).stretches.filter(\.hasApproximateEnd).map(\.name) == arms)
  }

  @Test func theSideArmsLieWestOfTheHase148() throws {
    let lines = try lines(of: 148).map { FlatLine($0.points) }
    let river = try #require(lines.first)

    #expect(lines.count == 3)
    for arm in lines.dropFirst() {
      // The last point is the mouth.
      #expect(arm.samples.dropLast(5).allSatisfy { river.bank(at: $0) == .left })
      #expect(arm.distance(to: river) < 5)
    }
  }

  @Test(arguments: throughTheYear)
  func theHase144HasNoRulesOfItsOwnAndIsOpen(moment: String) throws {
    #expect(try water(144).rules?.isEmpty ?? false)
    #expect(try report(on: 144, at: moment).status == .open)
  }

  @Test(arguments: throughTheYear)
  func theAlfseesFeederIsOpenAllYear(moment: String) throws {
    #expect(try report(on: 504, at: moment).status == .open)
  }

  @Test func theAlfseesFeederSaysWhereTheAlfseeBegins() throws {
    let rules = try #require(try water(504).rules)

    #expect(rules.contains { $0.kind == .other && $0.text.contains("Dreihorstbrücke") })
  }

  /// The club's sheet allows it at three Waters alone.
  @Test func theSchwarzmundgrundelIsAllowedAsDeadBaitAtThreeWaters() throws {
    let allowed = try waters().filter { water in
      water.rules?.contains {
        $0.kind == .rodsAndBait && $0.text.contains("Schwarzmundgrundeln")
      } ?? false
    }

    #expect(allowed.map(\.number) == [145, 148, 504])
    for water in allowed {
      let rule = try #require(water.rules?.first { $0.text.contains("Schwarzmundgrundeln") })
      #expect(rule.text.contains("tote Köderfische"))
      #expect(rule.periods.isEmpty && rule.stretches.isEmpty)
    }
  }

  /// In the sketch the closure ends below the weir that the text names.
  @Test func theHase143SaysWhereTheTextAndTheSketchDisagreeOnTheWeir() throws {
    let rule = try #require(try water(143).rules?.first)

    #expect(rule.note?.contains("Skizze") ?? false)
    #expect(
      try water(143).stretches.map(\.hasApproximateEnd) == [false, true, true])
  }

  @Test func eachRiverHasItsRulesEntered() throws {
    let rivers = try waters().filter { $0.kind == .river }

    #expect(rivers.filter { $0.rules == nil }.map(\.number) == [])
    #expect(rivers.count == 23)
  }
}
