import Foundation
import NWACore
import Testing

/// The lines of the rivers on the map. Every river in here is invented. A degree
/// of latitude is 111,195 m, and one of longitude 67,846 m at the latitude 52.4.
@MainActor @Suite("The lines on the map")
struct MapLinesTests {
  // MARK: The zoom

  /// The first river is 1601 m long and the second one 1590 m, which is 200 and
  /// 199 points at 8 m a point.
  @Test(arguments: [(0.0144, 8.0, true), (0.0144, 8.01, false), (0.0143, 8.0, false)])
  func aRiverHasALineOnceItFillsAGoodPartOfTheScreen(
    length: Double, metresPerPoint: Double, hasLine: Bool
  ) throws {
    let map = try map(ofRiverThrough: [[52.4, 8.0], [52.4 + length, 8.0]])
    #expect(map.lines.isEmpty)

    map.zoom(toMetresPerPoint: metresPerPoint)

    #expect(map.lines.map(\.water) == (hasLine ? [142] : []))
    #expect(map.pins.map(\.number) == [142])
  }

  @Test func aRiverThatRunsEastFillsTheScreenByItsWidth() throws {
    let map = try map(ofRiverThrough: [[52.4, 8.0], [52.4, 8.0237]])

    map.zoom(toMetresPerPoint: 8)

    #expect(map.lines.count == 1)
  }

  @Test func zoomedOutAgainTheMapHasThePinsAlone() throws {
    let map = try map(ofRiverThrough: [[52.4, 8.0], [52.42, 8.0]])
    map.zoom(toMetresPerPoint: 4)
    #expect(map.lines.count == 1)

    map.zoom(toMetresPerPoint: 100)

    #expect(map.lines.isEmpty)
  }

  @Test func theMapNamesWhoseTheLinesAreWhileItShowsThem() throws {
    let map = try map(ofRiverThrough: [[52.4, 8.0], [52.42, 8.0]])
    #expect(map.creditOfLines == nil)

    map.zoom(toMetresPerPoint: 4)

    #expect(map.creditOfLines == "© Musterkarte")
  }

  // MARK: Stretches and Banks

  @Test func aRiverWithoutStretchesHasOneLineAlongItsCourse() throws {
    let course = [[52.40, 8.0], [52.41, 8.01], [52.42, 8.0]]
    let map = try map(ofRiverThrough: course)

    map.zoom(toMetresPerPoint: 4)

    let line = try #require(map.lines.first)
    #expect(map.lines.count == 1)
    #expect(line.points.map { [$0.latitude, $0.longitude].map(rounded) } == course)
  }

  @Test func aPointThatALineHasTwiceCountsOnce() throws {
    let map = try map(ofRiverThrough: [
      [52.40, 8.0], [52.41, 8.01], [52.41, 8.01], [52.42, 8.0],
    ])
    map.zoom(toMetresPerPoint: 4)

    let line = try #require(map.lines.first)
    #expect(line.points.map { rounded($0.latitude) } == [52.40, 52.41, 52.42])
    map.tap(at: try #require(Place(latitude: 52.415, longitude: 8.005)))
    #expect(map.openSheet?.number == 142)
  }

  /// The ends lie between the points of the Line, and a little beside it.
  @Test func eachStretchHasALineFromItsUpperEndToItsLowerOne() throws {
    let map = try map(
      ofRiverThrough: [[52.40, 8.0], [52.41, 8.0], [52.42, 8.0]],
      stretches: [
        InventedRuleBook.stretch("Oben", from: [52.40, 8.0], to: [52.405, 8.0001]),
        InventedRuleBook.stretch("Unten", from: [52.405, 8.0001], to: [52.42, 8.0]),
      ])

    map.zoom(toMetresPerPoint: 1)

    #expect(
      map.lines.map { $0.points.map { rounded($0.latitude) } } == [
        [52.40, 52.405], [52.405, 52.42],
      ]
    )
    #expect(map.lines.allSatisfy { $0.points.allSatisfy { rounded($0.longitude) == 8.0 } })
  }

  @Test func aStretchOnASideArmHasItsLineThere() throws {
    let map = try map(
      of: [
        river(stretches: [
          InventedRuleBook.stretch("Fluss", from: [52.40, 8.0], to: [52.42, 8.0]),
          InventedRuleBook.stretch("Altarm", from: [52.41, 8.01], to: [52.41, 8.0]),
        ])
      ],
      lines: [[[52.40, 8.0], [52.42, 8.0]], [[52.41, 8.01], [52.41, 8.0]]])

    map.zoom(toMetresPerPoint: 4)

    #expect(map.lines.map { $0.points.first.map { rounded($0.longitude) } } == [8.0, 8.01])
  }

  /// The ends are 1 mm apart, which is no way to lie beside.
  @Test func aStretchTooShortToDrawHasNoLine() throws {
    let map = try map(
      ofRiverThrough: [[52.40, 8.0], [52.42, 8.0]],
      stretches: [
        InventedRuleBook.stretch(
          "Wehr", banks: ["left", "right"], from: [52.41, 8.0], to: [52.41000001, 8.0]),
        InventedRuleBook.stretch("Unten", from: [52.41000001, 8.0], to: [52.42, 8.0]),
      ])

    map.zoom(toMetresPerPoint: 1)

    #expect(map.lines.count == 1)
  }

  /// The river runs north, south, east and west from its upper end.
  @Test(
    "left and right are those of the way downstream, and a Bank of the compass lies in its direction",
    arguments: [
      ([52.42, 8.0], "west", "east"), ([52.38, 8.0], "east", "west"),
      ([52.4, 8.03], "north", "south"), ([52.4, 7.97], "south", "north"),
    ])
  func theLineOfABankLiesWhereTheBankIs(end: [Double], left: String, right: String) throws {
    for banks in [["left", "right"], [left, right]] {
      let map = try map(
        ofRiverThrough: [[52.4, 8.0], end],
        stretches: [InventedRuleBook.stretch(banks: banks, from: [52.4, 8.0], to: end)],
        // Its Status tells the first Bank from the other one.
        rules: [InventedRuleBook.rule(banks: [banks[0]])])
      map.zoom(toMetresPerPoint: 4)

      let closed = try #require(map.lines.first { $0.look == .status(.closed) })
      let open = try #require(map.lines.first { $0.look == .status(.open) })
      #expect(map.lines.count == 2)
      for (line, bank) in [(closed, left), (open, right)] {
        #expect(line.points.allSatisfy { lies($0, bank) }, "\(banks), \(bank)")
      }
    }
  }

  @Test func aStretchWithASingleBankHasItsLineThere() throws {
    let map = try map(
      ofRiverThrough: [[52.40, 8.0], [52.42, 8.0]],
      stretches: [
        InventedRuleBook.stretch(banks: ["right"], from: [52.40, 8.0], to: [52.42, 8.0])
      ])
    map.zoom(toMetresPerPoint: 4)

    let line = try #require(map.lines.first)
    #expect(map.lines.count == 1)
    #expect(line.points.allSatisfy { lies($0, "east") })
  }

  /// The river runs north, turns east in a bend of 200 m, and back to the north
  /// with a hairpin on the way. The scales go from the closest the map can be to
  /// the farthest at which the river has lines.
  @Test func atEachZoomTheBanksOfABendingRiverStayApartAndOnTheirSides() throws {
    let course = InventedRiver.bending
    let map = try map(
      ofRiverThrough: course,
      stretches: [
        InventedRuleBook.stretch(banks: ["left", "right"], from: course[0], to: course.last!)
      ],
      rules: [InventedRuleBook.rule(banks: ["left"])])
    let river = FlatLine(course)

    var scales = 0
    for metresPerPoint in stride(from: -4.0, to: 6, by: 0.25).map(exp2) {
      map.zoom(toMetresPerPoint: metresPerPoint)
      if map.lines.isEmpty { continue }
      try #require(map.lines.count == 2)
      scales += 1
      let (left, right) = (FlatLine(map.lines[0]), FlatLine(map.lines[1]))
      #expect(map.lines.map(\.look) == [.status(.closed), .status(.open)])
      #expect(left.distance(to: right) / metresPerPoint > 6, "\(metresPerPoint) m a point")
      #expect(left.samples.allSatisfy { river.bank(at: $0) == .left }, "\(metresPerPoint)")
      #expect(right.samples.allSatisfy { river.bank(at: $0) == .right }, "\(metresPerPoint)")
    }
    #expect(scales > 20)
  }

  /// The river runs 1 km north, turns right by so many degrees, and runs 1.2 km on.
  /// A Bank is 16 m from it at 4 m a point. Inside the sharpest corner, the line
  /// turns where the river is 32 m apart, 366 m before the corner.
  @Test(arguments: [80.0, 100, 150, 175])
  func aroundASharpCornerTheLinesStayBesideTheRiver(turn: Double) throws {
    let angle = turn * .pi / 180
    let corner = SIMD2(0.0, 1000)
    let course = [SIMD2(0, 0), corner, corner + 1200 * SIMD2(sin(angle), cos(angle))]
      .map(FlatLine.degrees)
    let map = try map(
      ofRiverThrough: course,
      stretches: [
        InventedRuleBook.stretch(banks: ["left", "right"], from: course[0], to: course[2])
      ])
    map.zoom(toMetresPerPoint: 4)

    try #require(map.lines.count == 2)
    for (line, bank) in zip(map.lines.map(FlatLine.init), [Bank.left, .right]) {
      let distances = line.samples.map(FlatLine(course).distance)
      #expect(distances.allSatisfy { (10...24).contains($0) }, "\(bank)")
      #expect(line.length > 1460, "\(bank)")
    }
  }

  /// Close to it, the river is as wide as its Banks are apart.
  @Test func zoomedInFullyTheLinesLieWhereTheBanksAre() throws {
    let map = try map(
      ofRiverThrough: [[52.40, 8.0], [52.42, 8.0]],
      stretches: [
        InventedRuleBook.stretch(banks: ["left", "right"], from: [52.40, 8.0], to: [52.42, 8.0])
      ])

    for metresPerPoint in [0.1, 1] {
      map.zoom(toMetresPerPoint: metresPerPoint)
      try #require(map.lines.count == 2)
      let distance = FlatLine(map.lines[0]).distance(to: FlatLine(map.lines[1]))
      #expect(abs(distance - 10) < 0.1)
    }
  }

  // MARK: The Status

  @Test func eachLineHasTheLookOfItsPartAndAClosedOneIsDashed() throws {
    let names = ["Am Wehr", "Oben", "Mitte", "Unten"]
    let stretches = names.enumerated().map { index, name in
      InventedRuleBook.stretch(
        name, from: [52.40 + 0.005 * Double(index), 8.0],
        to: [52.405 + 0.005 * Double(index), 8.0])
    }
    let june = [("06-01", "06-30")]
    let map = try map(
      ofRiverThrough: [[52.40, 8.0], [52.42, 8.0]], stretches: stretches,
      rules: [
        InventedRuleBook.rule(stretches: ["Am Wehr"]),
        InventedRuleBook.rule(periods: june, stretches: ["Oben"]),
        InventedRuleBook.rule("rods-and-bait", periods: june, stretches: ["Mitte"]),
      ])
    map.zoom(toMetresPerPoint: 4)

    #expect(
      map.lines.map(\.look) == [
        .status(.closed), .status(.closed), .status(.limited), .status(.open),
      ])
    #expect(map.lines.map(\.isDashed) == [true, true, false, false])
  }

  @Test func theLinesChangeWithTheTimeAsThePinsDo() throws {
    let clock = Clock(try Date("2027-06-30T23:59:59+02:00", strategy: .iso8601))
    let rules = [InventedRuleBook.rule(periods: [("06-01", "06-30")])]
    let document = try InventedRuleBook.document(
      seasons: [2027: [river(rules: rules)]],
      lines: [InventedRuleBook.line(of: 142, [[52.40, 8.0], [52.42, 8.0]])])
    let map = MapModel(launch: .invented(with: document, now: { clock.now }))
    map.zoom(toMetresPerPoint: 4)
    #expect(map.lines.map(\.look) == [.status(.closed)])

    clock.now = try Date("2027-07-01T00:00:00+02:00", strategy: .iso8601)
    map.update()

    #expect(map.lines.map(\.look) == [.status(.open)])
  }

  /// The left Bank is closed in June, and the right one in July.
  @Test func theLinesFollowThePickedDayAndReturnToToday() throws {
    let map = try map(
      ofRiverThrough: [[52.40, 8.0], [52.42, 8.0]],
      stretches: [
        InventedRuleBook.stretch(banks: ["left", "right"], from: [52.40, 8.0], to: [52.42, 8.0])
      ],
      rules: [
        InventedRuleBook.rule(periods: [("06-01", "06-30")], banks: ["left"]),
        InventedRuleBook.rule(periods: [("07-01", "07-31")], banks: ["right"]),
      ])
    map.zoom(toMetresPerPoint: 4)
    let today = map.lines
    #expect(today.map(\.look) == [.status(.closed), .status(.open)])

    map.pick(try Date("2027-07-03T09:30:00+02:00", strategy: .iso8601))
    #expect(map.lines.map(\.look) == [.status(.open), .status(.closed)])

    // Another zoom works the lines out anew, for the same day.
    map.zoom(toMetresPerPoint: 1)
    #expect(map.lines.map(\.look) == [.status(.open), .status(.closed)])

    map.zoom(toMetresPerPoint: 4)
    map.returnToToday()
    #expect(map.lines == today)
  }

  /// At the end of 2026 the only Rule book is that of 2027, whose Rules tell the Banks
  /// apart.
  @Test func beforeTheFirstSeasonTheLinesAreSplitByBankOnAPickedDayOnly() throws {
    let stretch = InventedRuleBook.stretch(
      banks: ["left", "right"], from: [52.40, 8.0], to: [52.42, 8.0])
    let map = try map(
      of: [river(stretches: [stretch], rules: [InventedRuleBook.rule(banks: ["left"])])],
      lines: [[[52.40, 8.0], [52.42, 8.0]]], at: "2026-12-27T12:00:00+01:00")
    map.zoom(toMetresPerPoint: 4)
    #expect(map.lines.map(\.look) == [.status(.unknown)])

    map.pick(try Date("2027-01-01T09:30:00+01:00", strategy: .iso8601))

    #expect(map.lines.map(\.look) == [.status(.closed), .status(.open)])
  }

  /// Without Rules nothing tells the Banks apart.
  @Test func whereTheAppHasNoRulesTheLinesAreGreyAndNotSplitByBank() throws {
    let stretch = InventedRuleBook.stretch(
      banks: ["left", "right"], from: [52.40, 8.0], to: [52.42, 8.0])
    let map = try map(
      ofRiverThrough: [[52.40, 8.0], [52.42, 8.0]], stretches: [stretch], rules: nil)

    map.zoom(toMetresPerPoint: 4)

    #expect(map.lines.map(\.look) == [.status(.unknown)])
    #expect(map.lines.map(\.isDashed) == [false])
  }

  // MARK: A tap

  /// At 4 m a point, a finger reaches 64 m far to a line. The second river runs
  /// 200 m east of the first one, and the places of both are 1.1 km away.
  @Test(arguments: [
    (7.99905, nil), (7.99906, 142), (8.0009, 142), (8.0010, nil), (8.0021, 143), (8.0040, nil),
  ])
  func aTapOnALineOpensItsWaterAndOneBesideThemClosesTheOpenOne(
    longitude: Double, number: Int?
  ) throws {
    let map = try mapOfTwoRivers()
    map.zoom(toMetresPerPoint: 4)
    map.open(505)

    map.tap(at: try #require(Place(latitude: 52.41, longitude: longitude)))

    #expect(map.openSheet?.number == number)
  }

  /// A finger reaches 88 m far to a pin, also where the map shows no lines.
  @Test(arguments: [
    (52.45, 8.10129, 505), (52.45, 8.1013, nil), (52.45078, 8.1, 505), (52.4508, 8.1, nil),
  ])
  func aTapOnAPinOpensItsWater(latitude: Double, longitude: Double, number: Int?) throws {
    let map = try mapOfTwoRivers()
    map.zoom(toMetresPerPoint: 4)

    map.tap(at: try #require(Place(latitude: latitude, longitude: longitude)))

    #expect(map.openSheet?.number == number)
  }

  /// Zoomed out, a finger reaches both places, which are 200 m apart.
  @Test(arguments: [(8.0014, 142), (8.0016, 143)])
  func aTapBetweenTwoPinsOpensTheCloserOne(longitude: Double, number: Int) throws {
    let map = try mapOfTwoRivers()
    map.zoom(toMetresPerPoint: 100)
    #expect(map.lines.isEmpty)

    map.tap(at: try #require(Place(latitude: 52.4, longitude: longitude)))

    #expect(map.openSheet?.number == number)
  }

  /// The pin lies 34 m beside the line of the river, and the tap between both.
  @Test func aPinComesBeforeALineUnderIt() throws {
    let map = try map(
      of: [
        river(), InventedRuleBook.water(505, latitude: 52.41, longitude: 8.0005, rules: []),
      ], lines: [[[52.40, 8.0], [52.42, 8.0]]])
    map.zoom(toMetresPerPoint: 4)

    map.tap(at: try #require(Place(latitude: 52.41, longitude: 8.0001)))

    #expect(map.openSheet?.number == 505)
  }

  @Test func aTapOnALineOpensItsWaterOnThePickedDay() throws {
    let map = try map(
      ofRiverThrough: [[52.40, 8.0], [52.42, 8.0]],
      rules: [InventedRuleBook.rule(periods: [("07-01", "07-31")])])
    map.zoom(toMetresPerPoint: 4)
    map.pick(try Date("2027-07-03T09:30:00+02:00", strategy: .iso8601))

    map.tap(at: try #require(Place(latitude: 52.41, longitude: 8.0)))

    #expect(map.openSheet?.pickedDay == "Samstag, 3. Juli 2027")
    #expect(map.openSheet?.look == .status(.closed))
  }

  /// Two rivers that run north beside one another, and a lake at 52.45, 8.1.
  private func mapOfTwoRivers() throws -> MapModel {
    try map(
      of: [
        river(), InventedRuleBook.water(143, kind: "river", longitude: 8.00295, rules: []),
        InventedRuleBook.water(505, latitude: 52.45, longitude: 8.1, rules: []),
      ],
      lines: [[[52.40, 8.0], [52.42, 8.0]], [[52.40, 8.00295], [52.42, 8.00295]]],
      ofWaters: [142, 143])
  }

  // MARK: The way from the search

  /// The part of the map it goes to is as wide as the screen, which is 375 points on
  /// the narrowest iPhone. The rivers run north and east, for 111 m and for 11 km.
  @Test(arguments: [
    [[52.4, 8.0], [52.401, 8.0]], [[52.4, 8.0], [52.5, 8.0]], [[52.4, 8.0], [52.4, 8.00164]],
    [[52.4, 8.0], [52.4, 8.164]], InventedRiver.bending,
  ])
  func theMapGoesToARiverSoThatItsLinesShow(course: [[Double]]) throws {
    let map = try map(ofRiverThrough: course)

    let region = try #require(map.goTo(142))
    map.zoom(toMetresPerPoint: metres(across: region) / 375)

    #expect(map.lines.map(\.water) == [142])
  }

  /// Its pin is at the river's upper end.
  @Test func theMapGoesToTheMiddleOfARiverAndNotToItsPlace() throws {
    let map = try map(ofRiverThrough: [[52.4, 8.0], [52.41, 8.01], [52.42, 8.0]])

    let region = try #require(map.goTo(142))

    // The river reaches 2224 m north, and the region is a quarter wider.
    #expect(abs(metres(across: region) - 2780) < 1)
    #expect(rounded((region.longitudes.lowerBound + region.longitudes.upperBound) / 2) == 8.005)
    #expect(rounded((region.latitudes.lowerBound + region.latitudes.upperBound) / 2) == 52.41)
  }

  /// The points of its Line are one, so that it has no length.
  @Test func theMapGoesToARiverWithoutALengthAsToALake() throws {
    let map = try map(ofRiverThrough: [[52.4, 8.0], [52.4, 8.0]])

    let region = try #require(map.goTo(142))

    #expect(abs(metres(across: region) - 2000) < 1)
  }

  /// How wide the region is at the latitude 52.4.
  private func metres(across region: MapRegion) -> Double {
    let edges = [region.longitudes.lowerBound, region.longitudes.upperBound]
      .map { FlatLine.point([52.4, $0]).x }
    return edges[1] - edges[0]
  }

  // MARK: The rivers

  private func river(
    stretches: [[String: Any]]? = nil, rules: [[String: Any]]? = []
  ) -> [String: Any] {
    InventedRuleBook.water(
      142, name: "Musterbach", kind: "river", latitude: 52.4, longitude: 8.0,
      stretches: stretches, rules: rules)
  }

  private func map(
    ofRiverThrough course: [[Double]], stretches: [[String: Any]]? = nil,
    rules: [[String: Any]]? = []
  ) throws -> MapModel {
    try map(of: [river(stretches: stretches, rules: rules)], lines: [course])
  }

  /// The map in June unless told else, with these Lines, all of the first Water unless
  /// told else.
  private func map(
    of waters: [[String: Any]], lines: [[[Double]]], ofWaters numbers: [Int]? = nil,
    at now: String = "2027-06-15T12:00:00+02:00"
  ) throws -> MapModel {
    let numbers = numbers ?? lines.map { _ in 142 }
    let document = try InventedRuleBook.document(
      seasons: [2027: waters],
      lines: zip(numbers, lines).map { InventedRuleBook.line(of: $0, $1) })
    let moment = try Date(now, strategy: .iso8601)
    return MapModel(launch: .invented(with: document, now: { moment }))
  }

  /// Whether a point lies in that direction from the river's upper end.
  private func lies(_ place: Place, _ bank: String) -> Bool {
    switch bank {
    case "north": place.latitude > 52.4
    case "south": place.latitude < 52.4
    case "east": place.longitude > 8.0
    default: place.longitude < 8.0
    }
  }

  /// To about a metre.
  private func rounded(_ degrees: Double) -> Double { (degrees * 100_000).rounded() / 100_000 }
}
