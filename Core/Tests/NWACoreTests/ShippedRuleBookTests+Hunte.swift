import Foundation
import NWACore
import Testing

// The two Waters of the Hunte in the Rule book that ships with the app, with their
// Lines. The Rules of 152 are those of the club's new order for 2027.

extension ShippedRuleBookTests {
  // MARK: The Rules

  @Test(
    "the Hunte 151 is closed all year above the weir An der Oelmühle, and else open",
    arguments: [
      "2027-01-01T00:00:00+01:00", "2027-06-15T12:00:00+02:00", "2027-12-31T23:59:59+01:00",
    ])
  func theHunte151(moment: String) throws {
    let hunte = try water(151, at: moment)

    #expect(
      hunte.partReports.map(\.stretch.name) == ["Bohmte bis Hunteburg", "Wehr An der Oelmühle"])
    #expect(hunte.partReports.map(\.report.status) == [.open, .closed])
    #expect(hunte.statusReport?.status == .open)
  }

  @Test func theHunte151SaysWhereTheTextAndTheSketchDisagreeOnTheWeir() throws {
    let atTheWeir = try #require(
      try water(151).rules?.first { $0.stretches == ["Wehr An der Oelmühle"] })

    let note = try #require(atTheWeir.note)
    #expect(note.contains("Text"))
    #expect(note.contains("Skizze"))
    #expect(note.contains("150 m"))
  }

  /// The sun rises there at 5:21 on 16 May and sets at 21:14 on 15 May. In May and
  /// June the west Bank below the Hunteteich is closed at night, so that it is
  /// closed from the first moment of 1 May until sunrise too.
  @Test(
    "at the Hunte 152 each Stretch and Bank has the times of the new order",
    arguments: [
      ("2027-01-01T00:00:00+01:00", untilApril), ("2027-04-30T12:00:00+02:00", untilApril),
      ("2027-04-30T23:59:59+02:00", untilApril), ("2027-05-01T00:00:00+02:00", untilApril),
      ("2027-05-01T12:00:00+02:00", inMayAndJune), ("2027-05-15T12:00:00+02:00", inMayAndJune),
      ("2027-05-15T23:30:00+02:00", untilApril), ("2027-05-16T03:00:00+02:00", untilApril),
      ("2027-06-30T12:00:00+02:00", inMayAndJune), ("2027-06-30T23:59:59+02:00", untilApril),
      ("2027-07-01T00:00:00+02:00", fromJulyToOctober),
      ("2027-07-15T23:30:00+02:00", fromJulyToOctober),
      ("2027-10-31T23:59:59+01:00", fromJulyToOctober),
      ("2027-11-01T00:00:00+01:00", inNovemberAndDecember),
      ("2027-12-31T23:59:59+01:00", inNovemberAndDecember),
    ])
  func theHunte152(moment: String, statuses: [Status]) throws {
    let hunte = try water(152, at: moment)

    #expect(
      hunte.partReports.map { "\($0.stretch.name), \($0.bank.map { "\($0)" } ?? "")" } == [
        "Wehr An der Oelmühle, ", "Hunteburg bis Hunteteich, ", "Hunteteich, ",
        "Hunteteich bis Gänsemarsch, east", "Hunteteich bis Gänsemarsch, west",
        "Gänsemarsch bis vor den Randkanal, ",
        "Randkanal bis Dümmer, east", "Randkanal bis Dümmer, west",
      ])
    #expect(hunte.partReports.map(\.report.status) == statuses)
    #expect(hunte.statusReport?.status == (statuses == Self.fromJulyToOctober ? .open : .limited))
  }

  /// The weir, the river down to the Hunteteich, the Hunteteich, and then the east
  /// and the west Bank, which have the same times in the middle.
  private static let untilApril: [Status] = [
    .closed, .open, .closed, .closed, .closed, .closed, .closed, .closed,
  ]
  private static let inMayAndJune: [Status] = [
    .closed, .open, .closed, .closed, .open, .closed, .closed, .closed,
  ]
  private static let fromJulyToOctober: [Status] = [
    .closed, .open, .closed, .open, .open, .open, .open, .open,
  ]
  private static let inNovemberAndDecember: [Status] = [
    .closed, .open, .closed, .closed, .open, .closed, .closed, .open,
  ]

  /// That is each Stretch but the weir and the Hunteteich, where the Permit says
  /// the same.
  @Test func theHunte152SaysWhereThePermitStillHasTheOldOrder() throws {
    let rules = try #require(try water(152).rules)
    let noted = rules.filter { $0.note?.contains("Erlaubnisschein vom Dezember 2025") ?? false }
      .filter { $0.note?.contains("alte Ordnung") ?? false }

    #expect(
      noted.reduce(into: Set<String>()) { $0.formUnion($1.stretches) } == [
        "Hunteburg bis Hunteteich", "Hunteteich bis Gänsemarsch",
        "Gänsemarsch bis vor den Randkanal", "Randkanal bis Dümmer",
      ])
  }

  /// The club gives their ends as about so many metres from a street or a canal.
  @Test func theEndsAtTheHunte152ThatTheClubGivesRoughlyAreApproximate() throws {
    #expect(
      try water(152).stretches.filter(\.hasApproximateEnd).map(\.name) == [
        "Hunteteich bis Gänsemarsch", "Gänsemarsch bis vor den Randkanal", "Randkanal bis Dümmer",
      ])
  }

  // MARK: The Lines

  @Test func theLinesAreOpenStreetMaps() throws {
    let document = try RuleBookDocument(data: RuleBookDocument.shippedData())

    #expect(document.creditOfLines == "© OpenStreetMap contributors")
  }

  /// Bridges over the Hunte, by OpenStreetMap: the streets Osnabrücker Straße, Am
  /// Schwaken Hofe, Bruchheide, Im Sundern and Hauptstraße, An der Lammert,
  /// Hülsingweg, the K 45 at the Schäferhof, and the path before the Dümmer.
  @Test(arguments: [
    (151, [52.35780, 8.30189]), (151, [52.36763, 8.30043]), (151, [52.38061, 8.29932]),
    (151, [52.41363, 8.29791]), (151, [52.43855, 8.28297]), (152, [52.44229, 8.28258]),
    (152, [52.44728, 8.28489]), (152, [52.47239, 8.30338]), (152, [52.49253, 8.30879]),
  ])
  func theLineOfTheHuntePassesUnderItsBridges(number: Int, bridge: [Double]) throws {
    let line = try #require(try lines(of: number).first)

    #expect(FlatLine(line.points).distance(to: FlatLine.point(bridge)) < 3)
  }

  /// The Hunteteich lies beside the river, on a Line of its own.
  @Test(arguments: [(151, [0, 1]), (152, [0, 1, 3, 4, 5])])
  func theStretchesOfTheHunteFollowOneAnotherFromEndToEndOfItsLine(
    number: Int, onTheRiver: [Int]
  ) throws {
    let line = try #require(try lines(of: number).first).points
    let stretches = try water(number).stretches
    let ends = try onTheRiver.map { try #require(stretches[$0].ends) }

    #expect(ends.first?.from == line.first)
    #expect(ends.last?.to == line.last)
    #expect(zip(ends, ends.dropFirst()).allSatisfy { $0.to == $1.from })
    // It runs north, to the Dümmer.
    #expect(ends.allSatisfy { $0.from.latitude < $0.to.latitude })
  }

  /// At noon in June the map has one line per Part, in their order.
  @MainActor @Test func theLinesOfTheHuntesBanksStayApartAndBesideTheRiverAtEachZoom() throws {
    let moment = try Date("2027-06-15T12:00:00+02:00", strategy: .iso8601)
    let map = MapModel(
      launch: .invented(with: try RuleBookDocument.shippedData(), now: { moment }))
    let river = FlatLine(try #require(try lines(of: 152).first).points)

    var scales = 0
    for metresPerPoint in stride(from: -4.0, to: 8, by: 0.25).map(exp2) {
      map.zoom(toMetresPerPoint: metresPerPoint)
      let lines = map.lines.filter { $0.water == 152 }.map(FlatLine.init)
      if lines.isEmpty { continue }
      try #require(lines.count == 8)
      scales += 1
      for (east, west) in [(lines[3], lines[4]), (lines[6], lines[7])] {
        #expect(east.distance(to: west) / metresPerPoint > 6, "\(metresPerPoint) m a point")
        #expect(east.samples.allSatisfy { river.bank(at: $0) == .right }, "\(metresPerPoint)")
        #expect(west.samples.allSatisfy { river.bank(at: $0) == .left }, "\(metresPerPoint)")
      }
    }
    #expect(scales > 30)
  }

  private func lines(of number: Int) throws -> [Line] {
    try RuleBookDocument(data: RuleBookDocument.shippedData()).lines
      .filter { $0.water == number }
  }
}
