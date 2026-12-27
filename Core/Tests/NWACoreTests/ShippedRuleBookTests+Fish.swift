import Foundation
import NWACore
import Testing

// The fish and the notice on lures of the Rule book that ships with the app. The
// values are those of the Permit's PDFs of December 2025.

extension ShippedRuleBookTests {
  // MARK: Closed seasons

  /// 730 lies in Lower Saxony and 780 in North Rhine-Westphalia.
  @Test(
    "the Zander's Closed season differs by state",
    arguments: [
      (730, "2027-03-14", nil), (730, "2027-03-15", "bis 15. Mai"),
      (730, "2027-05-15", "bis 15. Mai"), (730, "2027-05-16", nil),
      (780, "2027-03-31", nil), (780, "2027-04-01", "bis 31. Mai"),
      (780, "2027-05-31", "bis 31. Mai"), (780, "2027-06-01", nil),
    ])
  func theZander(number: Int, day: String, season: String?) throws {
    #expect(try closedSeason(of: "Zander", at: number, on: day) == season)
  }

  @Test(
    "the Quappe is protected all year in North Rhine-Westphalia alone",
    arguments: ["2027-01-01", "2027-06-15", "2027-12-31"])
  func theQuappe(day: String) throws {
    #expect(try closedSeason(of: "Quappe", at: 730, on: day) == nil)
    #expect(try value(of: "Quappe", in: "Mindestmaße", at: 730) == "40 cm")
    #expect(try value(of: "Quappe", in: "Höchstens pro Tag", at: 730) == "2")

    #expect(try closedSeason(of: "Quappe", at: 780, on: day) == "ganzjährig")
    #expect(try value(of: "Quappe", in: "Mindestmaße", at: 780) == nil)
    #expect(try value(of: "Quappe", in: "Höchstens pro Tag", at: 780) == nil)
  }

  @Test(
    "the Closed seasons that are the same in both states",
    arguments: [
      ("Hecht", "2027-01-31", nil), ("Hecht", "2027-02-01", "bis 15. Mai"),
      ("Hecht", "2027-05-15", "bis 15. Mai"), ("Hecht", "2027-05-16", nil),
      ("Forellen", "2027-10-14", nil), ("Forellen", "2027-10-15", "bis 15. März"),
      ("Forellen", "2027-03-15", "bis 15. März"), ("Forellen", "2027-03-16", nil),
      ("Äsche", "2027-02-28", nil), ("Äsche", "2027-03-01", "bis 15. Mai"),
      ("Äsche", "2027-05-15", "bis 15. Mai"), ("Äsche", "2027-05-16", nil),
      ("Maränen", "2027-11-30", nil), ("Maränen", "2027-12-01", "bis 31. Januar"),
      ("Maränen", "2027-01-31", "bis 31. Januar"), ("Maränen", "2027-02-01", nil),
      ("Edelkrebs", "2027-06-15", "ganzjährig"), ("Karausche", "2027-06-15", "ganzjährig"),
    ])
  func theSameInBothStates(species: String, day: String, season: String?) throws {
    for number in [730, 780] {
      #expect(try closedSeason(of: species, at: number, on: day) == season, "\(number)")
    }
  }

  // MARK: Sizes and daily limits

  @Test func theMinimumSizesInLowerSaxony() throws {
    let sizes = try table("Mindestmaße", at: 730)

    #expect(
      sizes.entries == [
        "Aal: 50 cm", "Aland: 25 cm", "Äsche: 30 cm", "Bachforelle: 28 cm", "Barbe: 40 cm",
        "Barsch: 20 cm", "Brassen: 30 cm", "Döbel: 40 cm", "Große Teichmaräne: 35 cm",
        "Güster: 20 cm", "Hecht: 50 cm", "Karpfen: 40 cm", "Plötze: 20 cm", "Quappe: 40 cm",
        "Rapfen: 40 cm", "Regenbogenforelle: 28 cm", "Rotfeder: 20 cm", "Schleie: 30 cm",
        "Wels: 50 cm", "Zander: 45 cm",
      ])
    #expect(
      sizes.hints == ["Kein Mindestmaß als Köderfisch: Barsch, Güster, Plötze und Rotfeder."])
  }

  @Test func theDailyLimitsInLowerSaxony() throws {
    #expect(
      try table("Höchstens pro Tag", at: 730).entries == [
        "Barsch: 10", "Hecht: 2", "Karpfen: 2", "Köderfische: 10", "Quappe: 2",
        "Salmoniden wie Forellen und Äschen: 2", "Schleie: 2",
        "Weißfische wie Brassen, Plötze, Güster und Rotfeder: 10", "Zander: 3",
      ])
  }

  /// The two crayfish are not in the Permit's list, but in the Board order of 26
  /// November 2025.
  @Test func theSpeciesToBeTakenOut() throws {
    #expect(
      try table("Immer entnehmen", at: 730).entries == [
        "Blaubandbärbling", "Forellenbarsch", "Kamberkrebs", "Schwarzmundgrundel", "Signalkrebs",
        "Sonnenbarsch", "Wolgazander",
      ])
  }

  // MARK: What a Water has of its own

  @Test(
    "the Alfsee has Closed seasons of its own",
    arguments: ["Hecht", "Zander"],
    [
      ("2027-01-01", "bis 30. April"), ("2027-04-30", "bis 30. April"), ("2027-05-01", nil),
      ("2027-12-31", nil),
    ])
  func theAlfseesClosedSeasons(species: String, at time: (day: String, season: String?)) throws {
    #expect(try closedSeason(of: species, at: 505, on: time.day) == time.season)
  }

  @Test(
    "the Alfsee has minimum sizes of its own",
    arguments: [
      ("Hecht", "60 cm"), ("Karpfen", "50 cm"), ("Zander", "50 cm"), ("Barsch", "20 cm"),
      ("Aal", "50 cm"),
    ])
  func theAlfseesSizes(species: String, size: String) throws {
    #expect(try value(of: species, in: "Mindestmaße", at: 505) == size)
  }

  /// The Niedringhaussee (755) lies in North Rhine-Westphalia, the others in Lower
  /// Saxony.
  @Test(
    "seven Waters have a Size window for Barsch, Hecht and Zander",
    arguments: [151, 152, 720, 721, 740, 748, 755])
  func aSizeWindow(number: Int) throws {
    let sizes = try table("Mindest- und Höchstmaße", at: number)

    #expect(
      sizes.entries.filter { $0.contains("bis") }
        == ["Barsch: 20 bis 40 cm", "Hecht: 50 bis 85 cm", "Zander: 45 bis 75 cm"])
    #expect(sizes.entries.contains("Aal: 50 cm"))
  }

  @Test func noOtherWaterHasASizeWindow() throws {
    let day = try noon(of: "2027-06-15")
    let ruleBook = try ruleBook()

    let numbers = ruleBook.waters.map(\.number).filter { number in
      let fish = ruleBook.water(number, at: day).flatMap { WaterSheet($0).fish }
      return fish?.tables.contains { $0.title == "Mindest- und Höchstmaße" } ?? false
    }

    #expect(numbers == [151, 152, 720, 721, 740, 748, 755])
  }

  /// The club's news of 14 December 2026 drops the daily limit of 10 fish.
  @Test(arguments: [151, 152])
  func theHunteHasANoteOnTheDailyLimitThatTheClubDropped(number: Int) throws {
    let fish = try #require(try sheet(of: number, on: "2027-03-20").fish)

    #expect(fish.note?.contains("Erlaubnisschein vom Dezember 2025") == true)
    #expect(fish.note?.contains("10 Fische") == true)
    #expect(
      try table("Höchstens pro Tag", at: number).entries
        == table("Höchstens pro Tag", at: 730).entries)
  }

  @Test func atTheLordseeCarpMayNotBeKeptAndWelsHaveToBeTakenOut() throws {
    #expect(try table("Nicht entnehmen", at: 540).entries == ["Karpfen"])
    #expect(try table("Immer entnehmen", at: 540).entries.contains("Wels"))
    for title in ["Mindestmaße", "Höchstens pro Tag"] {
      #expect(try value(of: "Karpfen", in: title, at: 540) == nil)
      #expect(try value(of: "Wels", in: title, at: 540) == nil)
    }
  }

  @Test(arguments: [("Karpfen", "1"), ("Schleie", "1"), ("Hecht", "2")])
  func theMehnerTeichHasDailyLimitsOfItsOwn(species: String, limit: String) throws {
    #expect(try value(of: species, in: "Höchstens pro Tag", at: 775) == limit)
  }

  // MARK: The notice on lures

  /// 730 has no Rules of its own.
  @Test(
    "from 1 February to 15 May neither lures nor dead bait",
    arguments: [
      (730, "2027-01-31", nil), (730, "2027-02-01", "15. Mai"), (730, "2027-05-15", "15. Mai"),
      (730, "2027-05-16", nil),
      (505, "2027-01-01", "30. April"), (505, "2027-04-30", "30. April"), (505, "2027-05-01", nil),
      (505, "2027-12-31", nil),
    ])
  func theNoticeOnLures(number: Int, day: String, lastDay: String?) throws {
    let notice = try sheet(of: number, on: day).lureNotice

    #expect(
      notice
        == lastDay.map {
          "Unabhängig davon gilt bis \($0): Kein Angeln auf Raubfische, keine Kunstköder (auch keine Fliegen) und keine toten Köderfische."
        })
  }

  /// They have Rules of their own on lures.
  @Test(
    "at the Düte and the Nette the notice is absent",
    arguments: [115, 118, 171, 172],
    ["2027-02-01", "2027-03-16", "2027-05-15"])
  func atTheDueteAndTheNetteTheNoticeIsAbsent(number: Int, day: String) throws {
    #expect(try sheet(of: number, on: day).lureNotice == nil)
  }

  private func closedSeason(
    of species: String, at number: Int, on day: String
  ) throws -> String? {
    try value(of: species, in: "In der Schonzeit", at: number, on: day)
  }

  private func value(
    of species: String, in title: String, at number: Int, on day: String = "2027-06-15"
  ) throws -> String? {
    try table(title, at: number, on: day).lines.first { $0.species == species }?.value
  }

  private func table(
    _ title: String, at number: Int, on day: String = "2027-06-15"
  ) throws -> WaterSheet.FishTable {
    let fish = try #require(try sheet(of: number, on: day).fish)
    return try #require(fish.tables.first { $0.title == title })
  }

  private func sheet(of number: Int, on day: String) throws -> WaterSheet {
    WaterSheet(try #require(try ruleBook().water(number, at: noon(of: day))))
  }

  /// Noon in Berlin or an hour later, on a day such as "2027-06-15".
  private func noon(of day: String) throws -> Date {
    try Date("\(day)T11:00:00Z", strategy: .iso8601)
  }
}
