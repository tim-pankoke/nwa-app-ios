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

  /// The Permit gives the two crayfish no minimum size, and the Board order of 26
  /// November 2025 says that they have to be taken out.
  @Test func theSpeciesToBeTakenOut() throws {
    #expect(
      try table("Immer entnehmen", at: 730).entries == [
        "Blaubandbärbling", "Forellenbarsch", "Kamberkrebs", "Schwarzmundgrundel", "Signalkrebs",
        "Sonnenbarsch", "Wolgazander",
      ])
  }

  /// Also where nobody may set out to catch them.
  @Test func atEachWaterTheTwoCrayfishHaveToBeTakenOut() throws {
    let numbers = try numbers { fish in
      let entries = fish.tables.first { $0.title == "Immer entnehmen" }?.entries ?? []
      return ["Kamberkrebs", "Signalkrebs"].allSatisfy(entries.contains)
    }

    #expect(try numbers == waters().filter { $0.kind != .canal }.map(\.number))
  }

  /// The same Board order forbids to set out to catch them there.
  @Test(arguments: [171, 734, 735, 736])
  func aNoteSaysThatCrayfishAreTakenOutAsBycatchAlone(number: Int) throws {
    #expect(try sheet(of: number, on: "2027-06-15").fish?.note == Self.noteOnCrayfish)
  }

  /// Its page and the Permit allow a crayfish net there.
  @Test func atTheNetteInOsnabrueckTheNoteNamesTheCrayfishNetToo() throws {
    #expect(
      try sheet(of: 172, on: "2027-06-15").fish?.note == Self.noteOnCrayfish
        + " Die Seite des Gewässers und der Erlaubnisschein vom Dezember 2025 erlauben dagegen vom 16. Mai bis 14. Oktober einen Krebsteller. Die App folgt der strengeren Weisung."
    )
  }

  @Test func noOtherWaterHasANoteOnCrayfish() throws {
    let numbers = try numbers { $0.note?.contains("krebs") ?? false }

    #expect(numbers == [171, 172, 734, 735, 736])
  }

  private static let noteOnCrayfish =
    "Signalkrebse, Kamberkrebse und andere nicht heimische Krebse dürfen hier nicht gezielt gefangen werden. Wer einen Signal- oder Kamberkrebs als Beifang hat, muss ihn trotzdem entnehmen. Quelle: Weisung der NWA vom 26. November 2025."

  // MARK: What a Water has of its own

  /// It begins in North Rhine-Westphalia, and its place lies in Lower Saxony.
  @Test func atTheHaseInTwoStatesANoteNamesTheSeasonsOfTheOther() throws {
    #expect(try closedSeason(of: "Zander", at: 144, on: "2027-05-15") == "bis 15. Mai")
    #expect(try closedSeason(of: "Zander", at: 144, on: "2027-05-20") == nil)
    #expect(try value(of: "Quappe", in: "Mindestmaße", at: 144) == "40 cm")

    let note = try #require(try sheet(of: 144, on: "2027-05-20").fish?.note)
    #expect(note.contains("Nordrhein-Westfalen"))
    #expect(note.contains("Zander vom 1. April bis 31. Mai"))
    #expect(note.contains("Quappe das ganze Jahr"))
  }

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

  /// The Permit's "Gewässerordnung" points to a special rule for the Alfsee at this
  /// number, which the app takes for a slip for 505.
  @Test(
    "the Alfsee's feeder has the general Closed seasons",
    arguments: [
      ("2027-01-31", nil, nil), ("2027-02-01", "bis 15. Mai", nil),
      ("2027-03-14", "bis 15. Mai", nil), ("2027-03-15", "bis 15. Mai", "bis 15. Mai"),
      ("2027-05-15", "bis 15. Mai", "bis 15. Mai"), ("2027-05-16", nil, nil),
    ])
  func theAlfseesFeedersClosedSeasons(day: String, hecht: String?, zander: String?) throws {
    #expect(try closedSeason(of: "Hecht", at: 504, on: day) == hecht)
    #expect(try closedSeason(of: "Zander", at: 504, on: day) == zander)
  }

  @Test func theAlfseesFeederHasNoNoteOnFishOrLures() throws {
    let sheet = try sheet(of: 504, on: "2027-04-10")

    #expect(try #require(sheet.fish).note == nil)
    #expect(try #require(sheet.lureNotice).note == nil)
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
  /// Saxony. The table of the Size window has no exception for the Barsch as bait,
  /// unlike that of the minimum sizes, so the stricter reading holds.
  @Test(
    "seven Waters have a Size window for Barsch, Hecht and Zander",
    arguments: [151, 152, 720, 721, 740, 748, 755])
  func aSizeWindow(number: Int) throws {
    let sizes = try table("Mindest- und Höchstmaße", at: number)
    let note = try sheet(of: number, on: "2027-06-15").fish?.note

    #expect(
      sizes.entries.filter { $0.contains("bis") }
        == ["Barsch: 20 bis 40 cm", "Hecht: 50 bis 85 cm", "Zander: 45 bis 75 cm"])
    #expect(sizes.entries.contains("Aal: 50 cm"))
    #expect(sizes.hints.contains("Kein Mindestmaß als Köderfisch: Güster, Plötze und Rotfeder."))
    #expect(note?.contains("Barsche als Köderfisch") == true)
  }

  @Test func noOtherWaterHasASizeWindow() throws {
    let numbers = try numbers { fish in
      fish.tables.contains { $0.title == "Mindest- und Höchstmaße" }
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

  /// 730 has no Rules of its own, and those of the Alfsee's feeder (504) leave the
  /// general dates as they are.
  @Test(
    "from 1 February to 15 May neither lures nor dead bait",
    arguments: [
      (730, "2027-01-31", nil), (730, "2027-02-01", "15. Mai"), (730, "2027-05-15", "15. Mai"),
      (730, "2027-05-16", nil),
      (504, "2027-01-31", nil), (504, "2027-02-01", "15. Mai"), (504, "2027-05-15", "15. Mai"),
      (504, "2027-05-16", nil),
      (505, "2027-01-01", "30. April"), (505, "2027-04-30", "30. April"), (505, "2027-05-01", nil),
      (505, "2027-12-31", nil),
    ])
  func theNoticeOnLures(number: Int, day: String, lastDay: String?) throws {
    let notice = try sheet(of: number, on: day).lureNotice?.text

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

  /// Its page and the Permit allow lures there, without a word on the General Rule.
  @Test(arguments: [
    ("2027-01-31", false), ("2027-02-01", true), ("2027-05-15", true), ("2027-05-16", false),
  ])
  func atTheReckerTeichANoteSaysThatTheSourcesAllowLures(day: String, isThere: Bool) throws {
    let notice = try sheet(of: 760, on: day).lureNotice

    #expect(try notice?.text == sheet(of: 730, on: day).lureNotice?.text)
    #expect(notice?.note?.contains("erlauben hier Kunstköder") == (isThere ? true : nil))
  }

  /// The numbers of the Waters whose fish meet the condition on a day in June.
  private func numbers(where condition: (WaterSheet.FishList) -> Bool) throws -> [Int] {
    let ruleBook = try ruleBook()
    let day = try noon(of: "2027-06-15")
    return ruleBook.waters.map(\.number).filter { number in
      ruleBook.water(number, at: day).flatMap { WaterSheet($0).fish }.map(condition) ?? false
    }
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
