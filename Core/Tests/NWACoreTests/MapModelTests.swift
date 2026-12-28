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

  @Test func eachPinHasTheLookOfItsWatersStatusAndACanalWaterOneOfItsOwn() throws {
    let map = try map(of: [
      InventedRuleBook.water(1, rules: [InventedRuleBook.rule("ban")]),
      InventedRuleBook.water(
        2, rules: [InventedRuleBook.rule("rods-and-bait", periods: [("06-01", "06-30")])]),
      InventedRuleBook.water(3, rules: []),
      InventedRuleBook.water(4),
      InventedRuleBook.water(5, kind: "canal"),
    ])

    #expect(
      map.pins.map(\.look) == [
        .status(.closed), .status(.limited), .status(.open), .status(.unknown), .canal,
      ])
  }

  @Test func eachLookHasASymbolOfItsOwn() {
    let looks: [WaterPin.Look] = [
      .status(.closed), .status(.limited), .status(.open), .status(.unknown), .canal,
    ]

    #expect(Set(looks.map(\.symbol)).count == looks.count)
  }

  @Test func aPinCarriesASignWhereItsWaterHasAnOnSiteRule() throws {
    let map = try map(of: [
      InventedRuleBook.water(
        1, rules: [InventedRuleBook.rule("boats"), InventedRuleBook.rule("ban", onSite: true)]),
      InventedRuleBook.water(2, rules: [InventedRuleBook.rule("boats")]),
      InventedRuleBook.water(3, rules: []),
      InventedRuleBook.water(4),
    ])

    #expect(map.pins.map(\.hasOnSiteRule) == [true, false, false, false])
  }

  @Test(
    "VoiceOver names a pin with number, name, kind and Status",
    arguments: [
      ("still", [], "505 Mustersee, Stillgewässer, Frei"),
      ("river", ["ban"], "505 Mustersee, Fließgewässer, Gesperrt"),
      ("river", ["rods-and-bait"], "505 Mustersee, Fließgewässer, Eingeschränkt"),
      ("still", nil, "505 Mustersee, Stillgewässer, Status unbekannt"),
      ("canal", nil, "505 Mustersee, Kanalstrecke"),
    ] as [(String, [String]?, String)])
  func voiceOverNamesAPin(kind: String, rules: [String]?, name: String) throws {
    let rules = rules?.map { InventedRuleBook.rule($0, periods: [("06-01", "06-30")]) }
    let map = try map(of: [InventedRuleBook.water(505, kind: kind, rules: rules)])

    #expect(map.pins.map(\.accessibilityLabel) == [name])
  }

  @Test func voiceOverNamesTheSignOnAPin() throws {
    let rules = [InventedRuleBook.rule("ban", onSite: true)]
    let map = try map(of: [InventedRuleBook.water(505, rules: rules)])

    #expect(
      map.pins.map(\.accessibilityLabel)
        == ["505 Mustersee, Stillgewässer, Frei, Schilder beachten"])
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
  @Test(arguments: [("2027-12-31T22:59:59Z", 1), ("2027-12-31T23:00:00Z", 2)])
  func itShowsTheWatersOfTheDaysSeason(moment: String, number: Int) throws {
    let map = MapModel(launch: launch(with: try twoSeasons(), at: try date(moment)))

    #expect(map.pins.map(\.number) == [number])
    #expect(map.pins.map(\.look) == [.status(.closed)])
    #expect(map.notice == nil)
  }

  /// The Waters of the newest Rule book show there, without its Rules.
  @Test(arguments: [
    ("2026-12-27T12:00:00Z", 2026), ("2026-12-31T22:59:59Z", 2026), ("2028-12-31T23:00:00Z", 2029),
  ])
  func inAYearWithoutARuleBookThePinsAreGreyAndAMessageSaysSo(moment: String, year: Int) throws {
    let map = MapModel(launch: launch(with: try twoSeasons(), at: try date(moment)))

    #expect(map.pins.map(\.number) == [2])
    #expect(map.pins.map(\.look) == [.status(.unknown)])
    #expect(map.pins.map(\.hasOnSiteRule) == [false])
    #expect(
      map.notice?.text == "Die App hat für \(year) keine Regeln, es gilt der Erlaubnisschein.")
    #expect(map.notice?.link?.title == "Website der NWA")
    #expect(map.notice?.link?.address.absoluteString == "https://www.nwaev.de/")
  }

  @Test(arguments: ["", #"{"format": 2}"#])
  func aRuleBookItCannotReadGivesAMessageAndNoPins(document: String) {
    let map = MapModel(launch: launch(with: Data(document.utf8)))

    #expect(map.pins.isEmpty)
    #expect(map.message == "Das Regelwerk der App lässt sich nicht lesen.")
    #expect(map.notice == nil)
  }

  @Test func aTapOnAPinOpensItsWaterUntilAnotherOneOrTheEnd() throws {
    let map = try map(of: [InventedRuleBook.water(505), InventedRuleBook.water(506)])
    #expect(map.openSheet == nil)

    map.open(506)
    #expect(map.openSheet?.number == 506)

    map.open(505)
    #expect(map.openSheet?.number == 505)

    map.close()
    #expect(map.openSheet == nil)
  }

  @Test func aNumberThatIsNotOnTheMapOpensNothing() throws {
    let map = try map(of: [InventedRuleBook.water(505)])

    map.open(999)

    #expect(map.openSheet == nil)
  }

  // MARK: Above the sheet

  /// The map would move from under the finger.
  @Test func aTapOnAPinLeavesTheMapWhereItIs() throws {
    let map = try mapOfTwoWaters()

    map.open(505)
    #expect(!map.staysAboveTheSheet)

    map.open(506)
    #expect(!map.staysAboveTheSheet)
  }

  @Test func whatTheSearchFindsStaysAboveItsSheetUntilThatCloses() throws {
    let map = try mapOfTwoWaters()
    #expect(!map.staysAboveTheSheet)

    _ = map.goTo(505)
    #expect(map.staysAboveTheSheet)

    // A tap on another pin leaves the map where it is now.
    map.open(506)
    #expect(map.staysAboveTheSheet)

    map.close()
    #expect(!map.staysAboveTheSheet)

    map.open(505)
    #expect(!map.staysAboveTheSheet)
  }

  @Test func theUsersLocationStaysAboveAnOpenSheet() throws {
    let map = try mapOfTwoWaters()
    map.open(505)

    map.goToTheUsersLocation()

    #expect(map.staysAboveTheSheet)
  }

  /// Without a sheet there is nothing to stay above, also once a tap opens one.
  @Test func theUsersLocationWithoutASheetLeavesTheNextTapAsItIs() throws {
    let map = try mapOfTwoWaters()

    map.goToTheUsersLocation()
    #expect(!map.staysAboveTheSheet)

    map.open(505)
    #expect(!map.staysAboveTheSheet)
  }

  @Test func aWaterThatIsNotThereLeavesTheMapWhereItIs() throws {
    let map = try mapOfTwoWaters()
    map.open(505)

    #expect(map.goTo(999) == nil)

    #expect(!map.staysAboveTheSheet)
  }

  // MARK: The compass

  /// It is in degrees from north, clockwise, and shows the compass from one on.
  @Test(arguments: [
    (0, false), (0.99, false), (1, true), (180, true), (359, true), (359.01, false),
  ])
  func itIsTurnedWhereNorthIsNotAtTheTop(heading: Double, isTurned: Bool) throws {
    let map = try map(of: [])
    #expect(!map.isTurned)

    map.turn(to: heading)
    #expect(map.isTurned == isTurned)

    map.turn(to: 0)
    #expect(!map.isTurned)
  }

  // MARK: The time

  @Test func anOpenWaterFollowsTheTimeToo() throws {
    let clock = Clock(try date("2027-06-30T23:59:59+02:00"))
    let map = try mapWithAWaterClosedInJune(now: { clock.now })
    map.open(505)
    #expect(map.pins.map(\.look) == [.status(.closed)])
    #expect(map.openSheet?.look == .status(.closed))

    clock.now = try date("2027-07-01T00:00:00+02:00")
    map.update()

    #expect(map.pins.map(\.look) == [.status(.open)])
    #expect(map.openSheet?.number == 505)
    #expect(map.openSheet?.look == .status(.open))
  }

  /// At the turn of the year the Season ends, and an open Water stays open.
  @Test func atTheEndOfTheLastSeasonThePinsTurnGrey() throws {
    let clock = Clock(try date("2028-12-31T23:59:59+01:00"))
    let map = MapModel(launch: .invented(with: try twoSeasons(), now: { clock.now }))
    map.open(2)
    #expect(map.notice == nil)

    clock.now = try date("2029-01-01T00:00:00+01:00")
    map.update()

    #expect(map.pins.map(\.look) == [.status(.unknown)])
    #expect(map.openSheet?.look == .status(.unknown))
    #expect(map.notice != nil)
  }

  @Test func anUpdateOpensNoWater() throws {
    let map = try map(of: [InventedRuleBook.water(505)])

    map.update()

    #expect(map.openSheet == nil)
  }

  /// The next midnight is half a day away when the app comes to the front.
  @Test(.timeLimit(.minutes(1)))
  func whenTheAppComesToTheFrontThePinsAreWorkedOutAtOnce() async throws {
    let clock = Clock(try date("2027-06-30T12:00:00+02:00"))
    let map = try mapWithAWaterClosedInJune(now: { clock.now })
    clock.now = try date("2027-07-01T12:00:00+02:00")

    try await stayCurrentUntilItIsOpen(map)
  }

  /// The clock stands a tenth of a second before midnight, and runs once the app is open.
  @Test(.timeLimit(.minutes(1)))
  func whileTheAppIsOpenThePinsTurnAtTheNextChange() async throws {
    let clock = Clock(try date("2027-07-01T00:00:00+02:00") - 0.1)
    let map = try mapWithAWaterClosedInJune(now: { clock.now })
    #expect(map.pins.map(\.look) == [.status(.closed)])

    clock.run()
    try await stayCurrentUntilItIsOpen(map)
  }

  /// Each look at the clock is a second later than the last, so that midnight
  /// comes while the map is worked out.
  @Test(.timeLimit(.minutes(1)))
  func aMidnightDuringTheWorkIsNotMissed() async throws {
    let clock = Clock(try date("2027-06-30T12:00:00+02:00"), step: 1)
    let map = try mapWithAWaterClosedInJune(now: { clock.now })
    clock.now = try date("2027-06-30T23:59:59+02:00")

    try await stayCurrentUntilItIsOpen(map)
  }

  /// The clock stands a tenth of a second before the sunrise or the sunset of the
  /// second Water, and runs once the app is open. At the first one, further west, both
  /// come later. The third one is closed by day too, and the last one never.
  @Test(
    .timeLimit(.minutes(1)),
    arguments: [
      ("2027-06-15T03:05:00Z", Status.closed, Status.open),
      ("2027-06-15T19:52:00Z", .open, .closed),
    ])
  func whileTheAppIsOpenAPinTurnsAtSunriseAndSunset(
    turn: String, before: Status, after: Status
  ) async throws {
    let atNight = InventedRuleBook.rule("ban", atNight: true)
    let document = try InventedRuleBook.document(seasons: [
      2027: [
        InventedRuleBook.water(1, longitude: 7.4, rules: [atNight]),
        InventedRuleBook.water(2, longitude: 8.0, rules: [atNight]),
        InventedRuleBook.water(3, rules: [atNight, InventedRuleBook.rule("ban")]),
        InventedRuleBook.water(4, rules: []),
      ]
    ])
    let clock = Clock(try date(turn) - 0.1)
    let map = MapModel(launch: .invented(with: document, now: { clock.now }))
    #expect(
      map.pins.map(\.look) == [
        .status(before), .status(before), .status(.closed), .status(.open),
      ])

    clock.run()
    try await stayCurrent(
      map, until: [.status(before), .status(after), .status(.closed), .status(.open)])
  }

  private func stayCurrentUntilItIsOpen(_ map: MapModel) async throws {
    try await stayCurrent(map, until: [.status(.open)])
  }

  /// Runs what keeps the map right until its pins have these looks, and then ends
  /// it, as when the app leaves the front.
  private func stayCurrent(_ map: MapModel, until looks: [WaterPin.Look]) async throws {
    let inFront = Task { await map.stayCurrent() }
    while map.pins.map(\.look) != looks {
      try await Task.sleep(for: .milliseconds(10))
    }
    inFront.cancel()
    await inFront.value
  }

  private func mapWithAWaterClosedInJune(
    now: @escaping @Sendable () -> Date
  ) throws -> MapModel {
    let ban = InventedRuleBook.rule("ban", periods: [("06-01", "06-30")])
    let document = try InventedRuleBook.document(
      seasons: [2027: [InventedRuleBook.water(505, rules: [ban])]])
    return MapModel(launch: .invented(with: document, now: now))
  }

  /// Two Rule books, of 2027 and 2028, with one closed Water each.
  private func twoSeasons() throws -> Data {
    let rules = [InventedRuleBook.rule("ban"), InventedRuleBook.rule("ban", onSite: true)]
    return try InventedRuleBook.document(seasons: [
      2027: [InventedRuleBook.water(1, rules: rules)],
      2028: [InventedRuleBook.water(2, rules: rules)],
    ])
  }

  private func mapOfTwoWaters() throws -> MapModel {
    try map(of: [InventedRuleBook.water(505), InventedRuleBook.water(506)])
  }

  private func map(of waters: [[String: Any]]) throws -> MapModel {
    MapModel(
      launch: launch(
        with: try InventedRuleBook.document(seasons: [2027: waters]),
        at: try date("2027-06-15T12:00:00+02:00")))
  }

  private func launch(with document: Data, at moment: Date = .now) -> Launch {
    .invented(with: document, now: { moment })
  }

  private func date(_ text: String) throws -> Date {
    try Date(text, strategy: .iso8601)
  }
}
