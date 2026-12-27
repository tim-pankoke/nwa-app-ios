import Foundation
import NWACore
import Testing

// The two Waters of the Nette in the Rule book that ships with the app: 171, the
// Ruller Flut, of which the Permit covers some parts on one Bank alone, and 172 in
// Osnabrück, with the periods of the Düte.

extension ShippedRuleBookTests {
  // MARK: The Nette 171

  @Test(
    "the Nette 171 is closed from 15 October to 15 March, and one Bank of a Stretch until 1 June",
    arguments: [
      ("2027-01-01T00:00:00+01:00", Status.closed), ("2027-03-15T23:59:59+01:00", .closed),
      ("2027-03-16T00:00:00+01:00", .limited), ("2027-06-01T23:59:59+02:00", .limited),
      ("2027-06-02T00:00:00+02:00", .open), ("2027-10-14T23:59:59+02:00", .open),
      ("2027-10-15T00:00:00+02:00", .closed), ("2027-12-31T23:59:59+01:00", .closed),
    ])
  func theNette171(moment: String, status: Status) throws {
    #expect(try report(on: 171, at: moment).status == status)
  }

  @Test(
    "between the Niederrielager Bach and Knollmeyers Mühle the left Bank opens on 2 June",
    arguments: [
      ("2027-03-15T23:59:59+01:00", [.closed, .closed]),
      ("2027-03-16T00:00:00+01:00", [.closed, .open]),
      ("2027-05-15T12:00:00+02:00", [.closed, .open]),
      ("2027-06-01T23:59:59+02:00", [.closed, .open]),
      ("2027-06-02T00:00:00+02:00", [.open, .open]),
      ("2027-10-14T23:59:59+02:00", [.open, .open]),
      ("2027-10-15T00:00:00+02:00", [.closed, .closed]),
    ] as [(String, [Status])])
  func theTwoBanksAboveKnollmeyersMuehle(moment: String, statuses: [Status]) throws {
    let parts = try water(171, at: moment).partReports
      .filter { $0.stretch.name == "Niederrielager Bach bis Knollmeyers Mühle" }

    #expect(parts.map(\.bank) == [.left, .right])
    #expect(parts.map(\.report.status) == statuses)
  }

  /// In May the other Stretches are open, but for the bypass, which is closed all
  /// year.
  @Test func inMayTheRestOfTheNette171IsOpen() throws {
    #expect(
      try closedParts(of: 171, at: "2027-05-15T12:00:00+02:00") == [
        "Niederrielager Bach bis Knollmeyers Mühle, left",
        "Umgehungsgerinne an der Nackten Mühle",
      ])
  }

  /// What the Permit doesn't cover is no part of a Stretch.
  @Test func atTheNette171SomeStretchesAreOneBankAlone() throws {
    let stretches = try water(171).stretches

    #expect(
      stretches.filter { $0.banks == [.right] }.map(\.name) == [
        "Hinter dem Gasthaus Zum alten Kloster", "Sandbreite bis Erlengrund", "Am Haupthügel",
        "Stadtgrenze Osnabrück bis Forellenteiche", "Östringer Esch, unterer Teil",
        "Am Kloster Nette", "Unterhalb des Klosters Nette",
      ])
    #expect(
      stretches.filter { $0.banks == [.left] }.map(\.name) == [
        "Lechtinger Bach", "Östringer Esch, oberer Teil", "Vor dem Kloster Nette",
      ])
  }

  /// The club gives the first two as about 44 and 25 m.
  @Test(arguments: [
    ("Hinter dem Gasthaus Zum alten Kloster", 42.0...46), ("Am Haupthügel", 23...27),
  ])
  func aPartWithoutItsLeftBankIsAsLongAsTheClubSays(
    name: String, metres: ClosedRange<Double>
  ) throws {
    let stretch = try #require(try water(171).stretches.first { $0.name == name })

    #expect(stretch.hasApproximateEnd)
    #expect(metres.contains(try length(of: stretch, of: 171)))
  }

  /// The Permit leaves out 50 m on either side of the mill, whose weir is at 52.32409,
  /// 8.08204.
  @Test func noStretchOfTheNette171IsAtKnollmeyersMuehle() throws {
    let stretches = try water(171).stretches
    let above = try #require(
      stretches.first { $0.name == "Niederrielager Bach bis Knollmeyers Mühle" }?.ends
    ).to
    let below = try #require(
      stretches.first { $0.name == "Knollmeyers Mühle bis Stadtgrenze Osnabrück" }?.ends
    ).from

    for end in [above, below] {
      let distance = FlatLine([[end.latitude, end.longitude], [52.32409, 8.08204]]).length
      #expect((45...55).contains(distance), "\(distance)")
    }
  }

  @Test func theNette171SaysThatItsPermitCoversTheDrawnBanksAlone() throws {
    let rules = try #require(try water(171).rules).filter { $0.kind == .other }

    #expect(rules.contains { $0.text.contains("eingezeichneten Ufern") })
    #expect(rules.contains { $0.text.contains("Knollmeyers Mühle") })
  }

  /// The club closes every bypass, and names none of them.
  @Test func atTheBypassANoteSaysThatTheOthersAreClosedToo() throws {
    let rule = try #require(
      try water(171).rules?.first { $0.stretches == ["Umgehungsgerinne an der Nackten Mühle"] })

    #expect(rule.kind == .ban)
    #expect(rule.note?.contains("alle Umgehungsgerinne") ?? false)
  }

  // MARK: The Nette 172

  @Test(
    "the Nette 172 has the periods of the Düte",
    arguments: [
      ("2027-01-01T00:00:00+01:00", .closed, nil), ("2027-03-15T23:59:59+01:00", .closed, nil),
      ("2027-03-16T00:00:00+01:00", .limited, oneRodWithLures),
      ("2027-05-15T23:59:59+02:00", .limited, oneRodWithLures),
      ("2027-05-16T00:00:00+02:00", .limited, twoRodsWithoutCrayfishNet),
      ("2027-10-14T23:59:59+02:00", .limited, twoRodsWithoutCrayfishNet),
      ("2027-10-15T00:00:00+02:00", .closed, nil), ("2027-12-31T23:59:59+01:00", .closed, nil),
    ] as [(String, Status, String?)])
  func theNette172(moment: String, status: Status, limit: String?) throws {
    #expect(try report(on: 172, at: moment).status == status)
    #expect(try limitsOfAPeriod(at: 172, holdingAt: moment) == [limit].compactMap(\.self))
  }

  private static let twoRodsWithoutCrayfishNet =
    "Höchstens 2 Ruten mit beliebigem Köder, oder stattdessen 1 Spinnrute oder 1 Senke."

  /// The page and the Permit allow one, and a Board order forbids to catch crayfish.
  @Test func theNette172SaysWhyItNamesNoCrayfishNet() throws {
    let rule = try #require(
      try water(172).rules?.first { $0.text == Self.twoRodsWithoutCrayfishNet })

    let note = try #require(rule.note)
    for word in ["Krebsteller", "Weisung", "26. November 2025", "strenge"] {
      #expect(note.contains(word))
    }
  }

  @Test func theNette172IsClosedAllYearWithinTheGroundsOfTheConvent() throws {
    #expect(try closedParts(of: 172, at: "2027-06-15T12:00:00+02:00") == ["Kloster St. Angela"])
    #expect(try water(172).stretches.allSatisfy(\.hasApproximateEnd))
  }
}
