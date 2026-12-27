import Foundation
import NWACore
import Testing

@MainActor @Suite("The map")
struct MapModelTests {
  @Test func itHasAPinForEachWaterAtItsPlace() throws {
    let map = try map(of: [
      InventedRuleBook.water(505, latitude: 52.4, longitude: 8.0),
      InventedRuleBook.water(506, latitude: 52.5, longitude: 7.9),
    ])

    #expect(map.pins.map(\.number) == [505, 506])
    #expect(map.pins.map(\.place.latitude) == [52.4, 52.5])
    #expect(map.pins.map(\.place.longitude) == [8.0, 7.9])
  }

  @Test(
    "VoiceOver names a pin with number, name and kind",
    arguments: [
      ("still", "505 Mustersee, Stillgewässer"),
      ("river", "505 Mustersee, Fließgewässer"),
      ("canal", "505 Mustersee, Kanalstrecke"),
    ])
  func voiceOverNamesAPin(kind: String, name: String) throws {
    let map = try map(of: [InventedRuleBook.water(505, kind: kind)])

    #expect(map.pins.map(\.accessibilityLabel) == [name])
  }

  @Test func aPinMakesNoClaimAboutRulesAndACanalWaterHasALookOfItsOwn() throws {
    let map = try map(of: [
      InventedRuleBook.water(1, kind: "still"),
      InventedRuleBook.water(2, kind: "river"),
      InventedRuleBook.water(3, kind: "canal"),
    ])

    #expect(map.pins.map(\.look) == [.unknown, .unknown, .canal])
  }

  @Test func itOpensOnAllWatersWithRoomAroundThem() throws {
    let map = try map(of: [
      InventedRuleBook.water(1, latitude: 52.1, longitude: 7.5),
      InventedRuleBook.water(2, latitude: 52.6, longitude: 8.5),
      InventedRuleBook.water(3, latitude: 52.3, longitude: 8.0),
    ])

    // A fifth of the way between the outermost places, on each side: room for
    // the pin and its name.
    #expect(abs(map.start.latitudes.lowerBound - 52.0) < 0.001)
    #expect(abs(map.start.latitudes.upperBound - 52.7) < 0.001)
    #expect(abs(map.start.longitudes.lowerBound - 7.3) < 0.001)
    #expect(abs(map.start.longitudes.upperBound - 8.7) < 0.001)
  }

  @Test func aSingleWaterStillHasRoomAroundIt() throws {
    let map = try map(of: [InventedRuleBook.water(1, latitude: 52.4, longitude: 8.0)])

    #expect(map.start.latitudes.lowerBound < 52.4 && map.start.latitudes.upperBound > 52.4)
    #expect(map.start.longitudes.lowerBound < 8.0 && map.start.longitudes.upperBound > 8.0)
  }

  @Test func aRuleBookWithoutWatersShowsTheClubsRegion() throws {
    let map = try map(of: [])

    #expect(map.pins.isEmpty)
    #expect(map.start == .club)
    #expect(map.message == nil)
  }

  /// The year ends at midnight in Berlin, whatever the phone's time zone is.
  @Test(arguments: [
    ("2027-12-31T22:59:59Z", 1), ("2027-12-31T23:00:00Z", 2),
    // Where the year has no Rule book, the Waters of the newest one show.
    ("2026-12-27T12:00:00Z", 2), ("2029-01-01T12:00:00Z", 2),
  ])
  func itShowsTheWatersOfTheDaysSeason(moment: String, number: Int) throws {
    let now = try Date(moment, strategy: .iso8601)
    let document = try InventedRuleBook.document(seasons: [
      2027: [InventedRuleBook.water(1)], 2028: [InventedRuleBook.water(2)],
    ])

    #expect(MapModel(launch: launch(with: document, at: now)).pins.map(\.number) == [number])
  }

  @Test(arguments: ["", #"{"format": 2}"#])
  func aRuleBookItCannotReadGivesAMessageAndNoPins(document: String) {
    let map = MapModel(launch: launch(with: Data(document.utf8)))

    #expect(map.pins.isEmpty)
    #expect(map.message == "Das Regelwerk der App lässt sich nicht lesen.")
  }

  @Test func aTapOnAPinOpensItsWaterUntilAnotherOneOrTheEnd() throws {
    let map = try map(of: [InventedRuleBook.water(505), InventedRuleBook.water(506)])
    #expect(map.openWater == nil)

    map.open(506)
    #expect(map.openWater?.number == 506)

    map.open(505)
    #expect(map.openWater?.number == 505)

    map.close()
    #expect(map.openWater == nil)
  }

  @Test func aNumberThatIsNotOnTheMapOpensNothing() throws {
    let map = try map(of: [InventedRuleBook.water(505)])

    map.open(999)

    #expect(map.openWater == nil)
  }

  private func map(of waters: [[String: Any]]) throws -> MapModel {
    MapModel(launch: launch(with: try InventedRuleBook.document(seasons: [2027: waters])))
  }

  private func launch(with document: Data, at now: Date = .now) -> Launch {
    Launch(
      seams: Seams(now: { now }, network: NoNetwork(), storage: .temporaryDirectory),
      documentData: document)
  }
}
