import Foundation
import NWACore
import Testing

/// The Rule book that ships with the app: its document is valid, and holds the
/// club's Waters where they are, with the Rules entered so far.
@Suite("The Rule book that ships with the app")
struct ShippedRuleBookTests {
  /// Records one issue per fault, which names the Water, so that `make check`
  /// says what to repair.
  @Test func itsDocumentIsValid() throws {
    for fault in try RuleBookValidation.faults(in: RuleBookDocument.shippedData()) {
      Issue.record("\(RuleBookDocument.fileName): \(fault)")
    }
  }

  @Test func theNameOfItsFileCarriesTheFormat() {
    #expect(RuleBookDocument.fileName == "rule-book.v1.json")
  }

  @Test func itHoldsTheSeason2027With60Waters() throws {
    let waters = try waters()

    #expect(waters.count == 60)
    #expect(waters.count { $0.kind == .still } == 30)
    #expect(waters.count { $0.kind == .river } == 23)
    #expect(
      waters.filter { $0.kind == .canal }.map(\.number) == [300, 301, 302, 303, 304, 400, 401])
  }

  @Test func theAlfseesFeederIsARiver() throws {
    #expect(try water(504).kind == .river)
    #expect(try water(504).name == "Alfsee-Zuleiter")
    #expect(try water(505).kind == .still)
    #expect(try water(505).name == "Alfsee")
  }

  @Test func aWaterHasTheStateItLiesIn() throws {
    #expect(try water(115).state == .lowerSaxony)
    #expect(try water(118).state == .northRhineWestphalia)
    #expect(try waters().count { $0.state == .northRhineWestphalia } == 12)
  }

  /// The edges of some Waters in OpenStreetMap: the largest lakes, and the ones
  /// whose point in the old app lay beside them.
  @Test(arguments: [
    (149, 52.60787...52.60867, 7.99154...7.99511),  // The larger of the two ponds.
    (180, 52.44472...52.45034, 8.03326...8.03585),  // 650 m from below the bridge.
    (303, 52.3916...52.3921, 8.1866...8.1872),
    (304, 52.3240...52.3247, 8.3744...8.3752),
    (505, 52.46964...52.49810, 7.96745...7.98705),
    (740, 52.36768...52.37404, 8.23022...8.24417),
  ])
  func aPlaceLiesAtItsWater(
    number: Int, latitudes: ClosedRange<Double>, longitudes: ClosedRange<Double>
  ) throws {
    let place = try water(number).place

    #expect(latitudes.contains(place.latitude))
    #expect(longitudes.contains(place.longitude))
  }

  // MARK: The Rules of single Waters

  @Test(
    "the Recker Aa is closed from 15 February to 15 March",
    arguments: [
      ("2027-01-01T00:00:00+01:00", Status.open),
      ("2027-02-14T23:59:59+01:00", .open), ("2027-02-15T00:00:00+01:00", .closed),
      ("2027-03-15T23:59:59+01:00", .closed), ("2027-03-16T00:00:00+01:00", .open),
      ("2027-12-31T23:59:59+01:00", .open),
    ])
  func theReckerAa(moment: String, status: Status) throws {
    #expect(try report(on: 112, at: moment).status == status)
  }

  /// Its closed parts are marked by signs.
  @Test func theReckerAaHasAnOnSiteRule() throws {
    #expect(try #require(try water(112).rules).contains { $0.isOnSite && $0.kind == .ban })
  }

  /// 26 October, 2 November and 28 December 2027 are Tuesdays, as is 5 January.
  @Test(
    "the Tiefe Hase is closed on Tuesdays in November and December",
    arguments: [
      ("2027-01-05T12:00:00+01:00", Status.open), ("2027-10-26T12:00:00+02:00", .open),
      ("2027-11-01T23:59:59+01:00", .open), ("2027-11-02T00:00:00+01:00", .closed),
      ("2027-11-02T23:59:59+01:00", .closed), ("2027-11-03T00:00:00+01:00", .open),
      ("2027-12-28T12:00:00+01:00", .closed), ("2027-12-31T12:00:00+01:00", .open),
    ])
  func theTiefeHase(moment: String, status: Status) throws {
    #expect(try report(on: 145, at: moment).status == status)
  }

  @Test(arguments: [
    "2027-01-01T00:00:00+01:00", "2027-06-15T12:00:00+02:00", "2027-12-31T23:59:59+01:00",
  ])
  func theSmallDalumerTeichIsClosedAllYear(moment: String) throws {
    let report = try report(on: 736, at: moment)

    #expect(report.status == .closed)
    #expect(report.nextChange == nil)
  }

  /// As is the biotope beside the ponds, by a ban of its own.
  @Test func eachRuleOfTheSmallDalumerTeichIsABan() throws {
    #expect(try water(736).rules?.map(\.kind) == [.ban, .ban])
  }

  /// The three ponds at Dalum are the closest to one another. A map zoomed in as
  /// far as it goes shows their pins well apart.
  @Test func noTwoWatersHaveTheirPlacesWithin50Metres() throws {
    let waters = try waters()

    for (index, one) in waters.enumerated() {
      for other in waters[(index + 1)...] {
        let north = (one.place.latitude - other.place.latitude) * 111_000
        let east = (one.place.longitude - other.place.longitude) * 67_800
        #expect((north * north + east * east).squareRoot() > 50, "\(one.name), \(other.name)")
      }
    }
  }

  private func ruleBook() throws -> RuleBook {
    let document = try RuleBookDocument(data: RuleBookDocument.shippedData())
    return try #require(document.ruleBooks.first { $0.season == 2027 })
  }

  private func waters() throws -> [Water] { try ruleBook().waters }

  private func report(on number: Int, at moment: String) throws -> StatusReport {
    try #require(
      try ruleBook().statusReport(of: water(number), at: Date(moment, strategy: .iso8601)))
  }

  private func water(_ number: Int) throws -> Water {
    try #require(waters().first { $0.number == number })
  }
}
