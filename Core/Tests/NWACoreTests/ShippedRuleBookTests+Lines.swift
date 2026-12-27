import Foundation
import NWACore
import Testing

// The Lines of the larger rivers and the Alfsee's feeder in the Rule book that ships
// with the app, and the Stretches on them. Those of the 11 streams are tested with
// their Rules, in ShippedRuleBookTests+Streams.swift.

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

  /// The named ones lie beside the river, on a Line of their own: the Hunteteich, the
  /// arm of the Düte around the manor of Sutthausen, and the two of the Hase 148.
  @Test(
    arguments: [
      (151, []), (152, ["Hunteteich"]),
      (115, ["Umflut am Gut Sutthausen", "Umflut unterhalb der Von-Korff-Allee"]), (118, []),
      (172, []), (142, []), (143, []),
      (148, ["Oberer Seitenarm unterhalb der K 138", "Unterer Seitenarm unterhalb der K 138"]),
    ] as [(Int, [String])])
  func theStretchesFollowOneAnotherFromEndToEndOfTheRiversLine(
    number: Int, besideTheRiver: [String]
  ) throws {
    let line = try #require(try lines(of: number).first).points
    let stretches = try water(number).stretches
    let ends = try stretches.filter { !besideTheRiver.contains($0.name) }
      .map { try #require($0.ends) }

    #expect(ends.count == stretches.count - besideTheRiver.count)
    #expect(ends.first?.from == line.first)
    #expect(ends.last?.to == line.last)
    #expect(zip(ends, ends.dropFirst()).allSatisfy { $0.to == $1.from })
  }

  /// Both ends of the named ones are in the club's text. Of the others, one is only in
  /// its sketch, or as about so many metres in the text.
  @Test(
    arguments: [
      (115, []), (118, []), (142, ["Natberger Brücke bis Eisenbahnbrücke Fledder"]),
      (143, ["Eisenbahnbrücke Fledder bis Schellenbergbrücke"]),
      (148, ["Meschers Brücke bis Nabers Brücke"]),
      (171, ["Niederrielager Bach bis Knollmeyers Mühle"]), (172, []),
    ] as [(Int, [String])])
  func anEndIsApproximateUnlessTheTextNamesIt(number: Int, exact: [String]) throws {
    let stretches = try water(number).stretches

    #expect(stretches.filter { !$0.hasApproximateEnd }.map(\.name) == exact)
  }

  /// A length alone, such as "about 120 m below the ponds", reads as a distance and
  /// names no end. At a lake, a Stretch is a part of its shore, which the description
  /// names.
  @Test func aDescriptionSaysWhereItsStretchBeginsAndEnds() throws {
    let words = [" bis ", "Die letzten", "enden", "anfangen", "zwischen", "Zwischen", "Der ganze"]

    for water in try waters() where water.kind == .river {
      for stretch in water.stretches {
        #expect(
          words.contains { stretch.description.contains($0) },
          "\(water.number), \(stretch.name): \(stretch.description)")
      }
    }
  }

  /// Where the description gives an end by its distance from a bridge or a weir, whose
  /// place is OpenStreetMap's: how many metres below it the Stretch begins and ends,
  /// and above it where negative. In their order the Von-Galen-Straße, the Tecklenburger
  /// Fußweg, the weir at the Ringlokschuppen, the Klosterstraße, the Haster Berg, Am
  /// Forellenteich and the two bridges of the Östringer Weg.
  @Test(
    arguments: [
      (115, "Am Reiterhof in Holzhausen", [52.22065, 8.02549], [260, 620]),
      (115, "Reiterhof in Holzhausen bis Im Dütetal", [52.22065, 8.02549], [620, nil]),
      (115, "Vor dem Tecklenburger Fußweg", [52.25872, 7.97607], [-200, nil]),
      (143, "Schellenbergbrücke bis Wehr am Ringlokschuppen", [52.27186, 8.06282], [nil, 100]),
      (143, "Wehr am Ringlokschuppen bis Brücke Halen/Hollage", [52.27186, 8.06282], [100, nil]),
      (171, "Hinter dem Gasthaus Zum alten Kloster", [52.33990, 8.05254], [350, nil]),
      (171, "Erlengrund bis Am Haupthügel", [52.32541, 8.06578], [nil, -270]),
      (171, "Am Haupthügel", [52.32541, 8.06578], [nil, -240]),
      (171, "Am Haupthügel bis Niederrielager Bach", [52.32541, 8.06578], [-240, nil]),
      (171, "Knollmeyers Mühle bis Stadtgrenze Osnabrück", [52.31592, 8.07981], [nil, -570]),
      (171, "Stadtgrenze Osnabrück bis Forellenteiche", [52.31592, 8.07981], [nil, 230]),
      (171, "Östringer Esch, oberer Teil", [52.31176, 8.06807], [-650, -520]),
      (171, "Östringer Esch, mittlerer Teil", [52.31176, 8.06807], [-520, -450]),
      (171, "Östringer Esch, unterer Teil", [52.31176, 8.06807], [-450, -250]),
      (171, "Unterhalb des Klosters Nette", [52.31174, 8.06613], [60, 200]),
    ] as [(Int, String, [Double], [Int?])])
  func theDistancesInADescriptionAreThoseOnTheLine(
    number: Int, name: String, landmark: [Double], metres: [Int?]
  ) throws {
    let stretch = try #require(try water(number).stretches.first { $0.name == name })
    let ends = try #require(stretch.ends)
    let river = FlatLine(try #require(try lines(of: number).first).points)
    let there = river.position(of: FlatLine.point(landmark))

    for (end, metres) in zip([ends.from, ends.to], metres) {
      guard let metres else { continue }
      let measured = river.position(of: FlatLine.point(end)) - there
      #expect(abs(measured - Double(metres)) < 15, "\(measured) m")
      #expect(stretch.description.contains("\(abs(metres)) m"), "\(stretch.description)")
    }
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
