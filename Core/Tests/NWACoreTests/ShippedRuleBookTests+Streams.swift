import Foundation
import NWACore
import Testing

// The 11 streams in the Rule book that ships with the app: the small rivers, most
// of which have no Rules of their own, with their Lines.

extension ShippedRuleBookTests {
  // MARK: The Rules

  @Test(
    "a stream without Rules of its own is open all year",
    arguments: [101, 102, 103, 104, 110, 120, 131],
    throughTheYear)
  func aStreamWithoutRulesOfItsOwn(number: Int, moment: String) throws {
    let report = try water(number, at: moment).statusReport

    #expect(try water(number).rules == [])
    #expect(report?.status == .open)
    #expect(report?.nextChange == nil)
  }

  @Test(
    "the Flöte is closed all year above the boundary Vörden-Hörsten, and else open",
    arguments: throughTheYear)
  func theFloete(moment: String) throws {
    let floete = try water(125, at: moment)

    #expect(
      floete.partReports.map(\.stretch.name) == [
        "Kreisgrenze bis Grenze Vörden-Hörsten", "Grenze Vörden-Hörsten bis Mammutsee",
        "Mammutsee bis Vördener Aue",
      ])
    #expect(floete.partReports.map(\.report.status) == [.closed, .open, .open])
    #expect(floete.partReports.allSatisfy { $0.report.nextChange == nil })
    #expect(floete.statusReport?.status == .open)
  }

  /// The club's page and its sketch have it begin at the boundary of the districts.
  /// The Permit is newer and stricter.
  @Test func theFloeteSaysWhichOfItsSourcesItFollows() throws {
    let rules = try #require(try water(125).rules)

    #expect(rules.map(\.kind) == [.ban])
    #expect(rules.first?.source.absoluteString.hasSuffix("2512fliessgewaesser.pdf") == true)
    let note = try #require(rules.first?.note)
    for word in [
      "Erlaubnisschein vom Dezember 2025", "Gemeindegrenze Vörden-Hörsten", "5 km",
      "Seite der NWA", "Skizze", "strengere",
    ] {
      #expect(note.contains(word), "\(word)")
    }
  }

  @Test(
    "the signs at the end of the Großer Dieckfluss leave it open all year",
    arguments: throughTheYear)
  func theGrosserDieckfluss(moment: String) throws {
    let report = try water(130, at: moment).statusReport

    #expect(try water(130).rules?.map(\.kind) == [.other])
    #expect(report?.status == .open)
    #expect(report?.nextChange == nil)
  }

  @Test(
    "at the Nonnenbach fishing is allowed on the right Bank alone, all year",
    arguments: throughTheYear)
  func theNonnenbach(moment: String) throws {
    let nonnenbach = try water(180, at: moment)

    #expect(nonnenbach.partReports.map(\.bank) == [.left, .right])
    #expect(nonnenbach.partReports.map(\.report.status) == [.closed, .open])
    #expect(nonnenbach.partReports.allSatisfy { $0.report.nextChange == nil })
    #expect(nonnenbach.statusReport?.status == .open)
  }

  /// The club's page of the Nonnenbach does not mention the Banks, and its sketch
  /// shows a longer Stretch.
  @Test func theNonnenbachSaysWhichOfItsSourcesItFollows() throws {
    let rule = try #require(try water(180).rules?.first)

    #expect(rule.source.absoluteString.hasSuffix("2512fliessgewaesser.pdf"))
    let note = try #require(rule.note)
    for word in ["Erlaubnisschein vom Dezember 2025", "Seite der NWA", "Skizze", "650 m"] {
      #expect(note.contains(word), "\(word)")
    }
  }

  /// They stand at the border between Stemwede and Rahden, on both Banks.
  @Test func signsMarkTheEndOfTheGrosserDieckfluss() throws {
    let rules = try #require(try water(130).rules)

    #expect(rules.map(\.isOnSite) == [true])
    #expect(rules.first?.text.contains("Fischereigrenze Stemwede-Rahden") == true)
    let note = try #require(rules.first?.note)
    for word in ["430 m", "Text", "Skizze"] { #expect(note.contains(word), "\(word)") }
  }

  /// The club names the start of the Bühner Bach in no source but an old portrait,
  /// shows that of the Recker Aa in a sketch alone, has two for the Flöte, and gives
  /// the ends of the Großer Dieckfluss and the Nonnenbach as about so many metres
  /// from a street.
  @Test func theEndsOfTheStreamsThatTheSourcesLeaveOpenAreApproximate() throws {
    let approximate = try Self.streams.filter { number in
      try water(number).stretches.contains(where: \.hasApproximateEnd)
    }

    #expect(approximate == [110, 112, 125, 130, 180])
  }

  // MARK: The Lines

  /// By OpenStreetMap: the start of each stream, some streets that cross it, and
  /// its end.
  @Test(
    "the Line of a stream runs downstream from where to where the club says",
    arguments: [
      // The border between Andervenne and Fürstenau, the Settruper and the Schaler
      // Straße, and the Schapener Straße, where the Große Aa begins.
      (
        101,
        [[52.51299, 7.61262], [52.49876, 7.5897], [52.47409, 7.56203], [52.47206, 7.55807]]
      ),
      // The Geringhusener Damm, and the street Kuhlort.
      (102, [[52.47206, 7.55807], [52.46389, 7.55132], [52.46007, 7.54491]]),
      // The border between Hopsten and Freren, the Hanger Weg, and the Deeper Aa.
      (103, [[52.46436, 7.59159], [52.47192, 7.56674], [52.47258, 7.55927]]),
      // The border between Fürstenau and Freren, the Schaler Straße twice, and the
      // Deeper Aa.
      (
        104,
        [[52.47583, 7.61042], [52.47626, 7.58988], [52.47528, 7.57535], [52.47911, 7.56661]]
      ),
      // The border of Ueffeln, the Bramscher Straße in Vinte, the street Zu den
      // Südhöfen, the Storchenweg, and the Hase.
      (
        110,
        [
          [52.43526, 7.86596], [52.39715, 7.87237], [52.3962, 7.92832], [52.39799, 7.95752],
          [52.39491, 7.96043],
        ]
      ),
      // The border between Mettingen and Recke, the Kowallstraße, the Hauptstraße,
      // the Haarstraße, and the border between Recke and Hopsten.
      (
        112,
        [
          [52.35584, 7.76033], [52.35699, 7.7554], [52.364, 7.7193], [52.36786, 7.69369],
          [52.36221, 7.6518],
        ]
      ),
      // The Dammer Straße, the Hülsingweg, and the Hunte.
      (120, [[52.44036, 8.27175], [52.4557, 8.28299], [52.45584, 8.28838]]),
      // The border between the districts of Osnabrück and Vechta, the
      // Schützenstraße, the Osnabrücker Straße, the K 149, and the Vördener Aue.
      (
        125,
        [
          [52.44555, 8.10218], [52.4678, 8.07774], [52.47125, 8.07696], [52.4901, 8.06315],
          [52.49943, 8.05646],
        ]
      ),
      // The border between Preußisch Oldendorf and Stemwede, the Schröttinghauser
      // Straße, the Alter Postweg, the Niedermehner and the Twiehauser Straße, and
      // the point 430 m above the Varler Straße.
      (
        130,
        [
          [52.35341, 8.49904], [52.36993, 8.44231], [52.38929, 8.43107], [52.41292, 8.44952],
          [52.43019, 8.50768], [52.43511, 8.52107],
        ]
      ),
      // The corner of the Lübbecker and the Gestringer Straße, the street An der
      // Rethlage, the Alter Postweg, the L 557, and the Großer Dieckfluss.
      (
        131,
        [
          [52.35754, 8.52234], [52.37342, 8.51785], [52.39077, 8.52797], [52.41745, 8.52518],
          [52.43111, 8.51023],
        ]
      ),
      // 10 m below the bridge of the Wittenfelder Allee, and 650 m farther down.
      (180, [[52.4447, 8.03325], [52.45033, 8.03584]]),
    ] as [(Int, [[Double]])])
  func theLineOfAStream(number: Int, landmarks: [[Double]]) throws {
    let lines = try lines(of: number)
    try #require(lines.count == 1)
    let line = FlatLine(lines[0].points)
    let places = landmarks.map(FlatLine.point)

    #expect(places.allSatisfy { line.distance(to: $0) < 3 })
    let positions = places.map(line.position)
    #expect(positions == positions.sorted())
    #expect(try #require(positions.first) < 3)
    #expect(try #require(positions.last) > line.length - 3)
  }

  @Test(arguments: [(103, 101), (104, 101), (120, 152), (131, 130)])
  func aStreamThatFlowsIntoAnotherWaterEndsAtItsLine(number: Int, other: Int) throws {
    let mouth = try #require(try lines(of: number).first?.points.last)
    let line = FlatLine(try #require(try lines(of: other).first).points)

    #expect(line.distance(to: FlatLine.point(mouth)) < 3)
  }

  @Test func theLineOfTheNonnenbachIs650MetresLong() throws {
    let line = try #require(try lines(of: 180).first)

    #expect(abs(FlatLine(line.points).length - 650) < 5)
  }

  /// By the state's cadastre and OpenStreetMap, the boundary at which the Permit has
  /// the Flöte begin crosses it at this one point. It is approximate, since the club's
  /// portrait puts the same boundary farther up.
  @Test func theFloeteIsClosedDownToTheBoundaryBetweenVoerdenAndHoersten() throws {
    let stretches = try water(125).stretches
    let ends = try stretches.map { try #require($0.ends) }
    try #require(ends.count == 3)
    let line = FlatLine(try #require(try lines(of: 125).first).points)

    #expect(ends[0].to == ends[1].from)
    let boundary = line.position(of: FlatLine.point(ends[0].to))
    #expect(abs(boundary - line.position(of: FlatLine.point([52.48068, 8.07124]))) < 3)
    #expect(abs(boundary - 5_000) < 100)
    #expect(abs(line.position(of: FlatLine.point(ends[1].to)) - boundary - 750) < 25)
    #expect(stretches.map(\.hasApproximateEnd) == [true, true, false])
  }

  /// The Mammutsee, through which the Flöte runs, is a Water of its own, and the
  /// club's sketch leaves it out. By OpenStreetMap the Flöte enters it at the one
  /// point and leaves it at the other.
  @Test func theStretchesOfTheFloeteLeaveOutTheMammutsee() throws {
    let ends = try water(125).stretches.map { try #require($0.ends) }
    try #require(ends.count == 3)

    let gap = FlatLine([ends[1].to, ends[2].from])
    let lake = FlatLine([[52.48617, 8.06607], [52.48729, 8.0656]])
    #expect(abs(gap.length - lake.length) < 3)
    #expect(gap.distance(to: lake) < 3)
  }

  @Test(arguments: [110, 112, 125, 130, 180])
  func theStretchesOfAStreamBeginAndEndWhereItsLineDoes(number: Int) throws {
    let line = try #require(try lines(of: number).first).points
    let stretches = try water(number).stretches

    #expect(stretches.first?.ends?.from == line.first)
    #expect(stretches.last?.ends?.to == line.last)
  }

  private static let streams = [101, 102, 103, 104, 110, 112, 120, 125, 130, 131, 180]
}
