import Foundation
import NWACore
import Testing

/// The search among invented Waters, of which some have names in the pattern of the
/// club's.
@MainActor @Suite("The search")
struct WaterSearchTests {
  // MARK: What it finds

  @Test(arguments: [
    ("505", [505]), ("50", [504, 505]), ("5", [504, 505]), ("05", []), ("5055", []),
  ])
  func itFindsAWaterByItsNumberFromTheFirstDigitOn(text: String, numbers: [Int]) throws {
    let map = try map(of: [142: "Musterbach", 504: "Zuleiter", 505: "Mustersee"])

    #expect(map.search(for: text).waters.map(\.number) == numbers)
  }

  @Test(arguments: ["Musterbach", "muster", "MUSTERB", "bach am", "am see", "h", " see  "])
  func itFindsAWaterByAnyPartOfItsNameWhateverTheCase(text: String) throws {
    let map = try map(of: [142: "Musterbach am See", 505: "Teil 4"])

    #expect(map.search(for: text).waters.map(\.number) == [142])
  }

  /// "u\u{308}" is the "ü" of a text that was copied from elsewhere.
  @Test(arguments: ["düte", "DÜTE", "dute", "duete", "DUETE", "du\u{308}te", "üte", "ute", "uet"])
  func itFindsAnUmlautWrittenEitherWay(text: String) throws {
    let map = try map(of: [115: "Düte (NDS)", 172: "Nette"])

    #expect(map.search(for: text).waters.map(\.number) == [115])
  }

  @Test(arguments: [
    ("grosse ahe", 104), ("große ähe", 104), ("GROSSE AEHE", 104), ("moor", 110), ("moeor", 110),
    ("möor", 110), ("muehlen", 120), ("mühlen", 120),
  ])
  func itFindsEachLetterThatIsWrittenInTwoWays(text: String, number: Int) throws {
    let map = try map(of: [104: "Große Ähe", 110: "Möorbach", 120: "Muehlenteich"])

    #expect(map.search(for: text).waters.map(\.number) == [number])
  }

  @Test(arguments: ["ü", "due", "dutte", "sse"])
  func itFindsNothingThatIsWrittenInAnotherWay(text: String) throws {
    let map = try map(of: [505: "Dummersee am Zufluss"])

    #expect(map.search(for: text).waters.isEmpty)
  }

  @Test(arguments: ["505 Mustersee", "505 mu", "505 "])
  func itFindsAWaterByItsNumberAndNameTogether(text: String) throws {
    let map = try map(of: [505: "Mustersee", 506: "Mustersee"])

    #expect(map.search(for: text).waters.map(\.number) == [505])
  }

  // MARK: What it lists

  /// The others stay in the order of the club's list.
  @Test(arguments: [("50", [50, 12, 501]), ("5", [12, 50, 501]), ("teich", [12, 50, 501])])
  func aNumberThatMatchesExactlyComesFirst(text: String, numbers: [Int]) throws {
    let map = try map(of: [12: "Teich 50", 50: "Kleiner Teich", 501: "Großer Teich"])

    #expect(map.search(for: text).waters.map(\.number) == numbers)
  }

  @Test(arguments: ["", "  "])
  func withoutATextItListsAllWaters(text: String) throws {
    let map = try map(of: [142: "Musterbach", 505: "Mustersee"])

    #expect(map.search(for: text).waters.map(\.number) == [142, 505])
    #expect(map.search(for: text).hint == nil)
  }

  @Test func whereNoWaterMatchesItSaysSo() throws {
    let map = try map(of: [505: "Mustersee"])

    #expect(map.search(for: "see").hint == nil)
    #expect(map.search(for: "Weiher").waters.isEmpty)
    #expect(map.search(for: "Weiher").hint == "Kein Gewässer gefunden")
  }

  @Test func whereThereAreNoWatersItSaysSo() throws {
    let map = try map(of: [[String: Any]]())

    #expect(map.search(for: "").hint == "Kein Gewässer gefunden")
  }

  /// A Canal Water has no Status.
  @Test func aResultHasTheNumberTheNameAndTheStatus() throws {
    let map = try map(of: [
      InventedRuleBook.water(1, name: "Oberer See", rules: [InventedRuleBook.rule("ban")]),
      InventedRuleBook.water(2, name: "Unterer See", rules: []),
      InventedRuleBook.water(3, name: "Neuer See"),
      InventedRuleBook.water(4, name: "Seekanal", kind: "canal"),
    ])

    let results = map.search(for: "see").waters

    #expect(results.map(\.title) == ["1 Oberer See", "2 Unterer See", "3 Neuer See", "4 Seekanal"])
    #expect(results.map(\.status) == ["Gesperrt", "Frei", "Status unbekannt", nil])
    #expect(
      results.map(\.look) == [.status(.closed), .status(.open), .status(.unknown), .canal])
  }

  @Test func onAPickedDayAResultHasTheStatusOfThatDay() throws {
    let ban = InventedRuleBook.rule("ban", periods: [("07-01", "07-31")])
    let map = try map(of: [InventedRuleBook.water(505, rules: [ban])])
    #expect(map.search(for: "505").waters.map(\.status) == ["Frei"])

    map.pick(try Date("2027-07-03T12:00:00+02:00", strategy: .iso8601))

    #expect(map.search(for: "505").waters.map(\.status) == ["Gesperrt"])
  }

  // MARK: Where a result leads

  @Test func aResultOpensItsWater() throws {
    let map = try map(of: [505: "Mustersee", 506: "Unterer See"])

    let region = map.goTo(506)

    #expect(region != nil)
    #expect(map.openSheet?.number == 506)
  }

  /// As where new Rules have come in between.
  @Test func aWaterThatIsNoLongerThereLeadsNowhere() throws {
    let map = try map(of: [505: "Mustersee"])
    map.open(505)

    #expect(map.goTo(506) == nil)
    #expect(map.openSheet?.number == 505)
  }

  @Test func theMapGoesToTheWatersPlace() throws {
    let map = try map(of: [InventedRuleBook.water(505, latitude: 52.4, longitude: 8.0)])

    let region = try #require(map.goTo(505))

    // It is 2 km wide and 1 km high, with the Water in the middle.
    #expect(abs(region.longitudes.lowerBound - 7.98526) < 0.00001)
    #expect(abs(region.longitudes.upperBound - 8.01474) < 0.00001)
    #expect(abs(region.latitudes.lowerBound - 52.3955) < 0.00001)
    #expect(abs(region.latitudes.upperBound - 52.4045) < 0.00001)
  }
}

extension WaterSearchTests {
  /// The map with a Water for each number and name.
  private func map(of names: [Int: String]) throws -> MapModel {
    try map(of: names.sorted { $0.key < $1.key }.map { InventedRuleBook.water($0, name: $1) })
  }

  private func map(of waters: [[String: Any]]) throws -> MapModel {
    let moment = try Date("2027-06-15T12:00:00+02:00", strategy: .iso8601)
    return MapModel(
      launch: .invented(
        with: try InventedRuleBook.document(seasons: [2027: waters]), now: { moment }))
  }
}
