import Foundation
import NWACore
import Testing

// The Rules of the two Waters of the Hunte in the Rule book that ships with the app.
// Those of 152 are of the club's new order for 2027, which begins at the Hunteteich,
// and above it of the Permit of December 2025.

extension ShippedRuleBookTests {
  @Test(
    "the Hunte 151 is closed all year above the weir An der Oelmühle, and else open",
    arguments: throughTheYear)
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
    "at the Hunte 152 each Stretch and Bank has its own times",
    arguments: [
      ("2027-01-01T00:00:00+01:00", allClosed, .closed),
      ("2027-04-30T12:00:00+02:00", allClosed, .closed),
      ("2027-04-30T23:59:59+02:00", allClosed, .closed),
      ("2027-05-01T00:00:00+02:00", allClosed, .closed),
      ("2027-05-01T12:00:00+02:00", untilMidMay, .limited),
      ("2027-05-15T12:00:00+02:00", untilMidMay, .limited),
      ("2027-05-15T23:59:59+02:00", allClosed, .closed),
      ("2027-05-16T00:00:00+02:00", untilJuneAtNight, .limited),
      ("2027-05-16T03:00:00+02:00", untilJuneAtNight, .limited),
      ("2027-05-16T12:00:00+02:00", untilJune, .limited),
      ("2027-06-30T12:00:00+02:00", untilJune, .limited),
      ("2027-06-30T23:59:59+02:00", untilJuneAtNight, .limited),
      ("2027-07-01T00:00:00+02:00", fromJulyToOctober, .open),
      ("2027-07-15T23:30:00+02:00", fromJulyToOctober, .open),
      ("2027-10-31T23:59:59+01:00", fromJulyToOctober, .open),
      ("2027-11-01T00:00:00+01:00", inNovemberAndDecember, .limited),
      ("2027-12-31T23:59:59+01:00", inNovemberAndDecember, .limited),
    ] as [(String, [Status], Status)])
  func theHunte152(moment: String, ofParts: [Status], ofTheWater: Status) throws {
    let hunte = try water(152, at: moment)

    #expect(
      hunte.partReports.map { "\($0.stretch.name), \($0.bank.map { "\($0)" } ?? "")" } == [
        "Wehr An der Oelmühle, ", "Hunteburg bis Hunteteich, ", "Hunteteich, ",
        "Hunteteich bis Gänsemarsch, east", "Hunteteich bis Gänsemarsch, west",
        "Gänsemarsch bis vor den Randkanal, ",
        "Randkanal bis Dümmer, east", "Randkanal bis Dümmer, west",
      ])
    #expect(hunte.partReports.map(\.report.status) == ofParts)
    #expect(hunte.statusReport?.status == ofTheWater)
  }

  /// The weir, the river down to the Hunteteich, the Hunteteich, and then the east
  /// and the west Bank, which have the same times in the middle.
  private static let allClosed = [Status](repeating: .closed, count: 8)
  private static let untilMidMay: [Status] = [
    .closed, .closed, .closed, .closed, .open, .closed, .closed, .closed,
  ]
  private static let untilJune: [Status] = [
    .closed, .open, .closed, .closed, .open, .closed, .closed, .closed,
  ]
  private static let untilJuneAtNight: [Status] = [
    .closed, .open, .closed, .closed, .closed, .closed, .closed, .closed,
  ]
  private static let fromJulyToOctober: [Status] = [
    .closed, .open, .closed, .open, .open, .open, .open, .open,
  ]
  private static let inNovemberAndDecember: [Status] = [
    .closed, .open, .closed, .closed, .open, .closed, .closed, .open,
  ]

  /// Those are the Stretches that the club has reordered for 2027.
  @Test func theHunte152SaysWhereThePermitStillHasTheOldOrder() throws {
    let rules = try #require(try water(152).rules)
    let noted = rules.filter { $0.note?.contains("Erlaubnisschein vom Dezember 2025") ?? false }
      .filter { $0.note?.contains("alte Ordnung") ?? false }

    #expect(
      noted.reduce(into: Set<String>()) { $0.formUnion($1.stretches) } == [
        "Hunteteich bis Gänsemarsch", "Gänsemarsch bis vor den Randkanal", "Randkanal bis Dümmer",
      ])
  }

  /// Above the Hunteteich the Permit's closure may still hold, the Board order bans
  /// more than the newer page in the meadows, and the news drops the Permit's ban on
  /// multiple hooks at the whole Water.
  @Test(
    arguments: [
      (
        "Angeln verboten.", ["Hunteburg bis Hunteteich"],
        ["Erlaubnisschein vom Dezember 2025", "14. Dezember 2026", "strengere"]
      ),
      (
        "Die Zuwegungen in den Boringhauser Wiesen weder betreten noch befahren.",
        ["Gänsemarsch bis vor den Randkanal"],
        ["Weisung", "13. Mai 2023", "C1 und C2", "strengere", "Angelverbot"]
      ),
      (
        "Für Zwillings-, Drillings- und andere Mehrfachhaken gelten nur die allgemeinen Regeln.",
        [],
        ["Erlaubnisschein vom Dezember 2025", "1. Januar bis 30. Juni", "14. Dezember 2026"]
      ),
    ] as [(String, Set<String>, [String])])
  func theHunte152SaysWhichOfItsSourcesItFollows(
    text: String, stretches: Set<String>, words: [String]
  ) throws {
    let rules = try #require(try water(152).rules)
    let rule = try #require(rules.first { $0.text == text && $0.stretches == stretches })

    let note = try #require(rule.note)
    for word in words { #expect(note.contains(word)) }
  }

  /// The club gives them as about so many metres from a street or a canal, or as
  /// the Hunteteich alone, where the signs count too.
  @Test func theEndsAtTheHunte152ThatTheClubGivesRoughlyAreApproximate() throws {
    #expect(
      try water(152).stretches.filter(\.hasApproximateEnd).map(\.name) == [
        "Hunteburg bis Hunteteich", "Hunteteich bis Gänsemarsch",
        "Gänsemarsch bis vor den Randkanal", "Randkanal bis Dümmer",
      ])
  }
}
