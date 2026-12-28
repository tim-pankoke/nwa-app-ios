import Foundation
import NWACore
import Testing

/// The Rule book that ships with the app: its document is valid, and holds the
/// club's Waters where they are, with their Rules.
@Suite("The Rule book that ships with the app")
struct ShippedRuleBookTests {
  /// Records one issue per fault, which names the Water, so that `make check`
  /// says what to repair.
  @Test func itsDocumentIsValid() throws {
    for fault in try RuleBookValidation.faults(in: RuleBookDocument.shippedData()) {
      Issue.record("\(RuleBookDocument.fileName): \(fault)")
    }
  }

  @Test func theNameOfItsFileCarriesTheFormat() {
    #expect(RuleBookDocument.fileName == "rule-book.v1.json")
  }

  @Test func itHoldsTheSeason2027With60Waters() throws {
    let waters = try waters()

    #expect(waters.count == 60)
    #expect(try stillWaters().count == 30)
    #expect(waters.count { $0.kind == .river } == 23)
    #expect(
      waters.filter { $0.kind == .canal }.map(\.number) == [300, 301, 302, 303, 304, 400, 401])
  }

  @Test func theAlfseesFeederIsARiver() throws {
    #expect(try water(504).kind == .river)
    #expect(try water(504).name == "Alfsee-Zuleiter")
    #expect(try water(505).kind == .still)
    #expect(try water(505).name == "Alfsee")
  }

  @Test func aWaterHasTheStateItLiesIn() throws {
    #expect(try water(115).state == .lowerSaxony)
    #expect(try water(118).state == .northRhineWestphalia)
    #expect(try waters().count { $0.state == .northRhineWestphalia } == 12)
  }

  /// The edges of some Waters in OpenStreetMap: the largest lakes, and the ones
  /// whose point in the old app lay beside them.
  @Test(arguments: [
    (149, 52.60787...52.60867, 7.99154...7.99511),  // The larger of the two ponds.
    (180, 52.44472...52.45034, 8.03326...8.03585),  // 650 m from below the bridge.
    (303, 52.3916...52.3921, 8.1866...8.1872),
    (304, 52.3240...52.3247, 8.3744...8.3752),
    (505, 52.46964...52.49810, 7.96745...7.98705),
    (740, 52.36768...52.37404, 8.23022...8.24417),
  ])
  func aPlaceLiesAtItsWater(
    number: Int, latitudes: ClosedRange<Double>, longitudes: ClosedRange<Double>
  ) throws {
    let place = try water(number).place

    #expect(latitudes.contains(place.latitude))
    #expect(longitudes.contains(place.longitude))
  }

  /// Directions lead to the Place. These are the Waters with a Line that have a
  /// Stretch closed all year; in July, no other closure holds at them by day. At the
  /// Düte 115 it lies where the left Bank alone is closed.
  @Test(arguments: [115, 118, 125, 143, 148, 151, 152, 171, 172])
  func aPlaceDoesNotLieAtAStretchClosedAllYear(number: Int) throws {
    let river = FlatLine(try #require(try lines(of: number).first).points)
    let place = river.position(of: FlatLine.point(try water(number).place))

    let there = try water(number, at: "2027-07-15T12:00:00+02:00").partReports.filter { part in
      let ends = try #require(part.stretch.ends)
      let (from, to) = (FlatLine.point(ends.from), FlatLine.point(ends.to))
      return river.position(of: from) <= place && place <= river.position(of: to)
    }

    #expect(!there.isEmpty)
    for stretch in Dictionary(grouping: there, by: \.stretch.name) {
      #expect(stretch.value.contains { $0.report.status != .closed }, "\(stretch.key)")
    }
  }

  /// The names are those in the club's pages of the Depth maps. The other six lakes
  /// have none there.
  @Test func the24LakesWithADepthMapHaveTheOneOnTheClubsWebsite() throws {
    let names = [
      (149, "haseteich1"), (520, "holsten"), (530, "kiese"), (540, "lordsee"), (550, "mammut"),
      (560, "rubben"), (710, "busch_mi"), (711, "busch_oi"), (720, "heidesee"),
      (721, "heideseengr"), (725, "hengemuehlen"), (727, "horstmersch"), (728, "knippen"),
      (730, "kelling"), (731, "holle"), (740, "kronen"), (745, "larberg"), (748, "linner"),
      (755, "niedring"), (760, "recker"), (765, "schlep"), (770, "stockum"), (775, "mehner"),
      (780, "nieder"),
    ]

    let depthMaps = try waters().compactMap { water in
      water.depthMap.map { (water.number, $0.absoluteString) }
    }

    #expect(names.count == 24)
    #expect(depthMaps.map(\.0) == names.map(\.0))
    #expect(
      depthMaps.map(\.1)
        == names.map { "https://www.nwaev.de/00/script_bild.php?schub=42&bild=\($0.1).jpg" })
  }

  /// The three ponds at Dalum are the closest to one another. A map zoomed in as
  /// far as it goes shows their pins well apart.
  @Test func noTwoWatersHaveTheirPlacesWithin50Metres() throws {
    let waters = try waters()

    for (index, one) in waters.enumerated() {
      for other in waters[(index + 1)...] {
        let north = (one.place.latitude - other.place.latitude) * 111_000
        let east = (one.place.longitude - other.place.longitude) * 67_800
        #expect((north * north + east * east).squareRoot() > 50, "\(one.name), \(other.name)")
      }
    }
  }

  // MARK: The Rules of single Waters

  @Test(
    "the Recker Aa is closed from 15 February to 15 March",
    arguments: [
      ("2027-01-01T00:00:00+01:00", Status.open),
      ("2027-02-14T23:59:59+01:00", .open), ("2027-02-15T00:00:00+01:00", .closed),
      ("2027-03-15T23:59:59+01:00", .closed), ("2027-03-16T00:00:00+01:00", .open),
      ("2027-12-31T23:59:59+01:00", .open),
    ])
  func theReckerAa(moment: String, status: Status) throws {
    #expect(try report(on: 112, at: moment).status == status)
  }

  /// Signs mark its closed parts. The place where one Bank alone is allowed is in the
  /// club's sketch.
  @Test func theReckerAaHasAnOnSiteRule() throws {
    let onSite = try #require(try water(112).rules).filter(\.isOnSite)

    #expect(onSite.map(\.kind) == [.ban])
    for word in ["gesperrt", "unterhalb der Hammermühle", "nur am Nordufer"] {
      #expect(onSite.first?.text.contains(word) == true, "\(word)")
    }
  }

  @Test(arguments: throughTheYear)
  func theSmallDalumerTeichIsClosedAllYear(moment: String) throws {
    let report = try report(on: 736, at: moment)

    #expect(report.status == .closed)
    #expect(report.nextChange == nil)
  }

  /// As is the biotope beside the ponds, by a ban of its own.
  @Test func eachRuleOfTheSmallDalumerTeichIsABan() throws {
    #expect(try water(736).rules?.map(\.kind) == [.ban, .ban])
  }

  /// By the US Naval Observatory the sun rises there from 5:05 to 5:06 and sets
  /// from 21:55 to 21:56 on 21 June, and on 21 December from 8:36 to 8:38 and
  /// from 16:16 to 16:17. The Lordsee lies between the others. The moments are two
  /// minutes off.
  @Test(
    "at the Riesenfoot, the Lordsee and the ponds at Schlichthorst and Dalum the night is closed all year",
    arguments: [506, 540, 732, 734, 735],
    [
      ("2027-01-01T00:00:00+01:00", Status.closed),
      ("2027-06-21T05:03:00+02:00", .closed), ("2027-06-21T05:08:00+02:00", .open),
      ("2027-06-21T21:53:00+02:00", .open), ("2027-06-21T21:58:00+02:00", .closed),
      ("2027-12-21T08:34:00+01:00", .closed), ("2027-12-21T08:40:00+01:00", .open),
      ("2027-12-21T16:14:00+01:00", .open), ("2027-12-21T16:19:00+01:00", .closed),
      ("2027-12-31T23:59:59+01:00", .closed),
    ])
  func theNightIsClosedAllYear(number: Int, at time: (moment: String, status: Status)) throws {
    #expect(try report(on: number, at: time.moment).status == time.status)
  }

  /// Those on rods and bait change no Status, since they hold all year.
  @Test(
    "the other Rules of these four Waters hold all year",
    arguments: [
      (
        506,
        [
          (.rodsAndBait, "Höchstens 2 Ruten."), (.rodsAndBait, "Keine Boilies"),
          (.other, "Keine Angelzelte."),
          (.access, "Auf dem Betriebsweg des NLWKN am Zuleiter nur im Schritttempo fahren."),
          (
            .access,
            "Direkt am Teich, also innerhalb der Tore links und rechts davon, nicht fahren."
          ),
        ]
      ),
      (
        732,
        [
          (.rodsAndBait, "Höchstens 1 Rute."), (.rodsAndBait, "Keine Boilies"),
          (.other, "Keine Angelzelte."),
        ]
      ),
      (734, atTheOpenPondsAtDalum), (735, atTheOpenPondsAtDalum),
    ] as [(Int, [(RuleKind, String)])])
  func theOtherRulesHoldAllYear(number: Int, others: [(kind: RuleKind, start: String)]) throws {
    let rules = try #require(try water(number).rules).filter { !$0.isAtNight }

    expect(rules, toHoldAllYearAs: others)
  }

  /// What is forbidden beside them has the kind `other`, since a `ban` would close
  /// these two as well.
  private static let atTheOpenPondsAtDalum: [(RuleKind, String)] = [
    (.rodsAndBait, "Höchstens 2 Ruten."),
    (.rodsAndBait, "Nicht im großen und im mittleren Teich zugleich angeln."),
    (.other, "Keine Angelzelte."),
    (.other, "Am kleinen Teich (Nr. 736) und am Biotop neben den Teichen ist das Angeln verboten."),
    (.access, "Für den Zugang wird ein Schlüssel gebraucht."),
  ]

  // MARK: The Rules of several Waters

  /// A note is there only where the sources disagree, or where one leaves open what it
  /// means. What else is worth knowing belongs into the text, or into the description of
  /// a Stretch.
  @Test func eachNoteOnARuleSaysWhichSourceOrReadingTheAppFollows() throws {
    for water in try waters() {
      for rule in (water.rules ?? []) + (water.predatorRules ?? []) {
        guard let note = rule.note else { continue }
        #expect(
          note.contains("App folgt") || note.contains("folgt die App"),
          "\(water.number) \(water.name): \(rule.text)")
      }
    }
  }

  /// They are limited too while two rods are allowed, since that Rule holds for a part
  /// of the year.
  @Test(
    "the Düte and the Nette 172 have three periods: closed, one rod with lures, two rods",
    arguments: [(115, twoRods), (118, twoRods), (172, twoRodsWithoutCrayfishNet)],
    [
      ("2027-01-01T00:00:00+01:00", .closed, 0), ("2027-03-15T23:59:59+01:00", .closed, 0),
      ("2027-03-16T00:00:00+01:00", .limited, 1), ("2027-05-15T23:59:59+02:00", .limited, 1),
      ("2027-05-16T00:00:00+02:00", .limited, 2), ("2027-10-14T23:59:59+02:00", .limited, 2),
      ("2027-10-15T00:00:00+02:00", .closed, 0), ("2027-12-31T23:59:59+01:00", .closed, 0),
    ] as [(String, Status, Int)])
  func theThreePeriods(
    of water: (number: Int, twoRods: String), at time: (moment: String, status: Status, rods: Int)
  ) throws {
    let limits = [[], [Self.oneRodWithLures], [water.twoRods]]

    #expect(try report(on: water.number, at: time.moment).status == time.status)
    #expect(
      try limitsOfAPeriod(at: water.number, holdingAt: time.moment) == limits[time.rods])
  }

  static let oneRodWithLures =
    "Höchstens 1 Rute, nur zum Spinnfischen oder Fliegenfischen und nur mit Kunstködern. "
    + "Nachbildungen von Maden oder Würmern sind nicht erlaubt."
  static let twoRods =
    "Höchstens 2 Ruten mit beliebigem Köder, "
    + "oder stattdessen 1 Spinnrute, 1 Senke oder 1 Krebsteller."
  static let twoRodsWithoutCrayfishNet =
    "Höchstens 2 Ruten mit beliebigem Köder, oder stattdessen 1 Spinnrute oder 1 Senke."

  /// The page alone names the lures, and the Permit alone the two ways to fish.
  @Test(arguments: [115, 118, 171, 172])
  func theRuleOnOneRodHoldsWhatThePageAndThePermitSay(number: Int) throws {
    let rule = try #require(try water(number).rules?.first { $0.text == Self.oneRodWithLures })

    let note = try #require(rule.note)
    for word in ["Seite der NWA", "Kunstköder", "Erlaubnisschein vom Dezember 2025", "Fliegen"] {
      #expect(note.contains(word), "\(word)")
    }
  }

  /// They hold all year, so that they change no Status.
  @Test(
    "the Rules on hooks, driving and parking are listed all year",
    arguments: [
      (115, RuleKind.rodsAndBait, "Nur Schonhaken"), (115, .access, "Im Stavern"),
      (118, .rodsAndBait, "Nur Schonhaken"), (118, .access, "Mühle Bohle"),
      (118, .access, "Alter Mühlenweg"),
      (171, .rodsAndBait, "Nur Schonhaken"), (171, .rodsAndBait, oneRodWithLures),
      (172, .rodsAndBait, "Nur Schonhaken"), (504, .access, "Betriebsweg"),
    ])
  func isListedAllYear(number: Int, kind: RuleKind, words: String) throws {
    let rules = try #require(try water(number).rules)
    let rule = try #require(rules.first { $0.kind == kind && $0.text.contains(words) })

    #expect(rule.periods.isEmpty && rule.weekdays.isEmpty && !rule.isAtNight)
    #expect(rule.stretches.isEmpty && rule.banks.isEmpty)
  }

  @Test func eachRiverHasItsRulesEntered() throws {
    let rivers = try waters().filter { $0.kind == .river }

    #expect(rivers.filter { $0.rules == nil }.map(\.number) == [])
    #expect(rivers.count == 23)
  }

  /// The first and the last moment of the Season, and one in its middle, for what
  /// holds all year.
  static let throughTheYear = [
    "2027-01-01T00:00:00+01:00", "2027-06-15T12:00:00+02:00", "2027-12-31T23:59:59+01:00",
  ]

  /// Compares Rules that hold all year, by day and by night, with their kinds and the
  /// starts of their texts, in the order of the document, in which the sheet lists
  /// them. `signs` has the starts of the On-site Rules among them.
  func expect(
    _ rules: [Rule], toHoldAllYearAs expected: [(kind: RuleKind, start: String)],
    signs: Set<String> = [], sourceLocation: SourceLocation = #_sourceLocation
  ) {
    #expect(rules.map(\.kind) == expected.map(\.kind), sourceLocation: sourceLocation)
    for (rule, other) in zip(rules, expected) {
      #expect(rule.text.hasPrefix(other.start), sourceLocation: sourceLocation)
      #expect(
        rule.periods.isEmpty && rule.weekdays.isEmpty && !rule.isAtNight, "\(other.start)",
        sourceLocation: sourceLocation)
      #expect(
        rule.isOnSite == signs.contains(other.start), "\(other.start)",
        sourceLocation: sourceLocation)
    }
  }

  /// Read once, since the tests ask for it hundreds of times.
  private static let document = Result {
    try RuleBookDocument(data: RuleBookDocument.shippedData())
  }

  func ruleBook() throws -> RuleBook {
    try #require(try Self.document.get().ruleBooks.first { $0.season == 2027 })
  }

  func waters() throws -> [Water] { try ruleBook().waters }

  func stillWaters() throws -> [Water] { try waters().filter { $0.kind == .still } }

  func report(on number: Int, at moment: String) throws -> StatusReport {
    try #require(try water(number, at: moment).statusReport)
  }

  func water(_ number: Int, at moment: String) throws -> WaterAtMoment {
    try #require(try ruleBook().water(number, at: Date(moment, strategy: .iso8601)))
  }

  func water(_ number: Int) throws -> Water {
    try #require(waters().first { $0.number == number })
  }

  /// The names of the Parts that are closed at the moment, each with its Bank where
  /// it is one.
  func closedParts(of number: Int, at moment: String) throws -> [String] {
    try water(number, at: moment).partReports.filter { $0.report.status == .closed }
      .map { part in part.stretch.name + (part.bank.map { ", \($0)" } ?? "") }
  }

  /// The Rules of a Water on rods and bait that hold for a part of the year, and at
  /// the moment, as its sheet says.
  func limitsOfAPeriod(at number: Int, holdingAt moment: String) throws -> [String] {
    let ofAPeriod = try #require(try water(number).rules)
      .filter { $0.kind == .rodsAndBait && !$0.periods.isEmpty }.map(\.text)
    let rules = try #require(WaterSheet(try water(number, at: moment)).rules?.rules)
    return rules.filter { $0.holding != nil && ofAPeriod.contains($0.text) }.map(\.text)
  }

  /// Those of a Water, in the order of the document.
  func lines(of number: Int) throws -> [Line] {
    try Self.document.get().lines.filter { $0.water == number }
  }

  /// How long a Stretch is along its Line, in metres.
  func length(of stretch: Stretch, of number: Int) throws -> Double {
    let ends = try #require(stretch.ends)
    let line = try #require(
      try lines(of: number).first { $0.points.contains(ends.from) && $0.points.contains(ends.to) })
    let from = try #require(line.points.firstIndex(of: ends.from))
    let to = try #require(line.points.lastIndex(of: ends.to))
    return FlatLine(Array(line.points[from...to])).length
  }
}
