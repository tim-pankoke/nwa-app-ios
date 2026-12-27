import Foundation
import NWACore
import Testing

// The Lines of the rivers in the Rule book that ships with the app, and the
// Stretches on them.

extension ShippedRuleBookTests {
  /// A Water without Stretches has one too, and the map draws all of it.
  @Test(arguments: [115, 118, 142, 143, 144, 145, 148, 151, 152, 171, 172, 504])
  func aRiverHasItsLine(number: Int) throws {
    #expect(try !lines(of: number).isEmpty)
    #expect(try water(number).stretches.allSatisfy { $0.ends != nil })
  }

  @Test func theLinesAreOpenStreetMaps() throws {
    let document = try RuleBookDocument(data: RuleBookDocument.shippedData())

    #expect(document.creditOfLines == "© OpenStreetMap contributors")
  }

  /// Bridges over the Hunte, by OpenStreetMap: the streets Osnabrücker Straße, Am
  /// Schwaken Hofe, Bruchheide, Im Sundern and Hauptstraße, An der Lammert,
  /// Hülsingweg, the K 45 at the Schäferhof, and the path before the Dümmer.
  static let bridgesOfTheHunte = [
    (151, [52.35780, 8.30189]), (151, [52.36763, 8.30043]), (151, [52.38061, 8.29932]),
    (151, [52.41363, 8.29791]), (151, [52.43855, 8.28297]), (152, [52.44229, 8.28258]),
    (152, [52.44728, 8.28489]), (152, [52.47239, 8.30338]), (152, [52.49253, 8.30879]),
  ]

  /// Those over the Düte: Malberger Straße, Im Dütetal, Zum Dütekolk, Lengericher
  /// Landstraße, Hüninger Weg and Birkenallee, and in the other state Eversburger
  /// Straße, the wooden bridge of the Alter Mühlenweg, Zur Kupfermühle and
  /// Achmerstraße.
  static let bridgesOfTheDuete = [
    (115, [52.21169, 8.03906]), (115, [52.22938, 8.01759]), (115, [52.24501, 8.00676]),
    (115, [52.25267, 7.98685]), (115, [52.27905, 7.96060]), (115, [52.29192, 7.94607]),
    (118, [52.30447, 7.93325]), (118, [52.31015, 7.94151]), (118, [52.31922, 7.95208]),
    (118, [52.32388, 7.95259]),
  ]

  /// Those over the Nette: Unländer Damm, Haster Berg, Am Forellenteich and
  /// Östringer Weg, and in Osnabrück Haneschstraße, Vehrter Landstraße and the path
  /// at the convent.
  static let bridgesOfTheNette = [
    (171, [52.34396, 8.05829]), (171, [52.32541, 8.06578]), (171, [52.31592, 8.07981]),
    (171, [52.31176, 8.06807]), (172, [52.30684, 8.05253]), (172, [52.30055, 8.04411]),
    (172, [52.29676, 8.03753]),
  ]

  /// Those over the Hase: Lüstringer Straße, Sandforter Straße, Schellenbergstraße,
  /// Mühlenstraße and Bürgerbrücke in Osnabrück, Hollager Straße and Achmerstraße,
  /// Riester Straße and Sögelner Allee at Malgarten, Warnefelder Straße, the K 138,
  /// Dinklager Straße and Zum Ahrbruch, and those over the Alfsee's feeder: Riester
  /// Damm and Dreihorstbrücke.
  static let bridgesOfTheHase = [
    (142, [52.25883, 8.15105]), (142, [52.26128, 8.10962]), (143, [52.26877, 8.08429]),
    (143, [52.28052, 8.04556]), (143, [52.31508, 7.97486]), (144, [52.33782, 7.94773]),
    (144, [52.38718, 7.94981]), (145, [52.44092, 8.00580]), (145, [52.44533, 8.01538]),
    (148, [52.57269, 7.97522]), (148, [52.60598, 7.98911]), (148, [52.63814, 8.00370]),
    (148, [52.64953, 8.00222]), (504, [52.44236, 7.98418]), (504, [52.46322, 7.96820]),
  ]

  @Test(
    arguments: bridgesOfTheHunte + bridgesOfTheDuete + bridgesOfTheNette + bridgesOfTheHase)
  func theLineOfARiverPassesUnderItsBridges(number: Int, bridge: [Double]) throws {
    let line = try #require(try lines(of: number).first)

    #expect(FlatLine(line.points).distance(to: FlatLine.point(bridge)) < 3)
  }

  /// The others lie beside the river, on a Line of their own: the Hunteteich, and
  /// the arm of the Düte around the manor of Sutthausen.
  @Test(arguments: [
    (151, 0..<2, []), (152, 0..<6, [2]), (115, 0..<23, [7, 8]), (118, 0..<5, []),
    (172, 0..<3, []), (142, 0..<2, []), (143, 0..<3, []), (148, 0..<1, []),
  ])
  func theStretchesFollowOneAnotherFromEndToEndOfTheRiversLine(
    number: Int, stretches: Range<Int>, besideTheRiver: [Int]
  ) throws {
    let line = try #require(try lines(of: number).first).points
    let all = try water(number).stretches
    let ends = try stretches.filter { !besideTheRiver.contains($0) }
      .map { try #require(all[$0].ends) }

    #expect(ends.first?.from == line.first)
    #expect(ends.last?.to == line.last)
    #expect(zip(ends, ends.dropFirst()).allSatisfy { $0.to == $1.from })
  }

  /// Downstream is north there, to the Dümmer, the Hase and the North Sea.
  @Test(arguments: [151, 152, 115, 118, 142, 143, 144, 145, 148, 504])
  func aLineRunsDownstream(number: Int) throws {
    let points = try #require(try lines(of: number).first).points

    #expect(try #require(points.first).latitude < #require(points.last).latitude)
  }

  /// Places beside a river, by OpenStreetMap, whose Bank the club names: the inn at
  /// the old convent of Rulle, the ponds of the trout farm, and Gut Stockum.
  @Test(arguments: [
    (171, [52.33714, 8.05290], Bank.left), (171, [52.31640, 8.07640], .right),
    (142, [52.25730, 8.16420], .left),
  ])
  func aLineHasItsBanksWhereTheClubHasThem(
    number: Int, place: [Double], bank: Bank
  ) throws {
    let line = try #require(try lines(of: number).first)

    #expect(FlatLine(line.points).bank(at: FlatLine.point(place)) == bank)
  }

  /// At noon in June the map has one line per Part, in their order. The Banks of the
  /// Hunte are named by the compass, and it runs north. The Düte 115 is not among
  /// them: one of its Stretches ends in a bend so sharp that the nearest way of the
  /// river, by which the test tells the Banks, is one around the corner.
  @MainActor @Test(arguments: [142, 152, 171])
  func theLinesOfTheBanksStayApartAndBesideTheRiverAtEachZoom(number: Int) throws {
    let moment = try Date("2027-06-15T12:00:00+02:00", strategy: .iso8601)
    let map = MapModel(
      launch: .invented(with: try RuleBookDocument.shippedData(), now: { moment }))
    let river = FlatLine(try #require(try lines(of: number).first).points)
    let parts = try water(number, at: "2027-06-15T12:00:00+02:00").partReports
    let banks = parts.map(\.bank)
    let pairs = parts.indices.dropLast().filter { index in
      parts[index].stretch == parts[index + 1].stretch
    }

    var scales = 0
    for metresPerPoint in stride(from: -4.0, to: 8, by: 0.5).map(exp2) {
      map.zoom(toMetresPerPoint: metresPerPoint)
      let lines = map.lines.filter { $0.water == number }.map(FlatLine.init)
      if lines.isEmpty { continue }
      try #require(lines.count == banks.count)
      scales += 1
      for index in pairs {
        let one = (line: lines[index], bank: banks[index] == .left ? Bank.left : .right)
        let other = (line: lines[index + 1], bank: one.bank == .left ? Bank.right : .left)
        #expect(
          one.line.distance(to: other.line) / metresPerPoint > 6, "\(metresPerPoint) m a point")
        for (line, bank) in [one, other] {
          #expect(line.samples.allSatisfy { river.bank(at: $0) == bank }, "\(metresPerPoint)")
        }
      }
    }
    #expect(!pairs.isEmpty)
    #expect(scales > 15)
  }
}
