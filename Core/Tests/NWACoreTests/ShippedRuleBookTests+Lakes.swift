import Foundation
import NWACore
import Testing

// The eight lakes with parts of their own, with seasons for boats or with hunting
// days, in the Rule book that ships with the app.

extension ShippedRuleBookTests {
  // MARK: The Alfsee

  /// The numbers are those of the club. By the US Naval Observatory the sun rises at
  /// the Riesenfoot, 5 km south, from 5:05 to 5:06 and sets from 21:55 to 21:56 on 21
  /// June, and on 21 December from 8:36 to 8:38 and from 16:16 to 16:17. The moments
  /// are two minutes off.
  @Test(
    "the Alfsee's Stretches 1 and 5 are closed in winter and at night, the other four on winter nights alone",
    arguments: [
      ("2027-01-01T00:00:00+01:00", .closed, .closed, .closed),
      ("2027-03-31T12:00:00+02:00", .closed, .open, .limited),
      ("2027-03-31T23:59:59+02:00", .closed, .closed, .closed),
      ("2027-04-01T00:00:00+02:00", .closed, .open, .limited),
      ("2027-04-01T12:00:00+02:00", .open, .open, .open),
      ("2027-06-21T05:03:00+02:00", .closed, .open, .limited),
      ("2027-06-21T05:08:00+02:00", .open, .open, .open),
      ("2027-06-21T21:53:00+02:00", .open, .open, .open),
      ("2027-06-21T21:58:00+02:00", .closed, .open, .limited),
      ("2027-09-30T12:00:00+02:00", .open, .open, .open),
      ("2027-09-30T23:59:59+02:00", .closed, .open, .limited),
      ("2027-10-01T00:00:00+02:00", .closed, .closed, .closed),
      ("2027-10-01T12:00:00+02:00", .closed, .open, .limited),
      ("2027-12-21T08:34:00+01:00", .closed, .closed, .closed),
      ("2027-12-21T08:40:00+01:00", .closed, .open, .limited),
      ("2027-12-21T16:14:00+01:00", .closed, .open, .limited),
      ("2027-12-21T16:19:00+01:00", .closed, .closed, .closed),
      ("2027-12-31T23:59:59+01:00", .closed, .closed, .closed),
    ] as [(String, Status, Status, Status)])
  func theAlfsee(moment: String, oneAndFive: Status, others: Status, lake: Status) throws {
    let alfsee = try water(505, at: moment)

    #expect(
      alfsee.partReports.map(\.stretch.name) == [
        "Abschnitt 1", "Abschnitt 2", "Abschnitt 3", "Abschnitt 4", "Abschnitt 5", "Abschnitt 6",
        "Übriges Ufer",
      ])
    #expect(
      alfsee.partReports.map(\.report.status) == [
        oneAndFive, others, others, others, oneAndFive, others, .closed,
      ])
    #expect(alfsee.statusReport?.status == lake)
  }

  @Test(arguments: throughTheYear)
  func theRestOfTheAlfseesShoreIsClosedAllYear(moment: String) throws {
    let rest = try #require(try water(505, at: moment).partReports.last)

    #expect(rest.stretch.name == "Übriges Ufer")
    #expect(rest.report.status == .closed)
    #expect(rest.report.nextChange == nil)
  }

  /// It is no part of the lake, so the Rule has the kind `other`: a `ban` would close
  /// the Alfsee.
  @Test func atTheBasinBesideTheAlfseeFishingIsForbidden() throws {
    let rules = try #require(try water(505).rules).filter { $0.text.contains("Reservebecken") }

    #expect(rules.map(\.kind) == [.other])
    #expect(rules.first?.text.contains("ist das Angeln verboten") == true)
    #expect(rules.first?.stretches == [])
  }

  // MARK: The Kronensee

  /// Fishing is allowed at the campsite's shore too, unless a folding sign says
  /// otherwise.
  @Test(
    "at the Kronensee the bathing bay is closed from 15 May to 15 September",
    arguments: [
      ("2027-01-01T00:00:00+01:00", .open, .open), ("2027-05-14T23:59:59+02:00", .open, .open),
      ("2027-05-15T00:00:00+02:00", .closed, .limited),
      ("2027-09-15T23:59:59+02:00", .closed, .limited),
      ("2027-09-16T00:00:00+02:00", .open, .open), ("2027-12-31T23:59:59+01:00", .open, .open),
    ] as [(String, Status, Status)])
  func theKronensee(moment: String, bay: Status, lake: Status) throws {
    let kronensee = try water(740, at: moment)

    #expect(
      kronensee.partReports.map(\.stretch.name) == [
        "Badebucht", "Campingplatz und Gaststätte", "Übriges Ufer",
      ])
    #expect(kronensee.partReports.map(\.report.status) == [bay, .open, .open])
    #expect(kronensee.statusReport?.status == lake)
  }

  @Test func theFoldingSignsAtTheKronenseeAreAnOnSiteRuleOfTheCampsitesShore() throws {
    let onSite = try #require(try water(740).rules).filter(\.isOnSite)

    #expect(onSite.map(\.kind) == [.ban])
    #expect(onSite.first?.stretches == ["Campingplatz und Gaststätte"])
    #expect(onSite.first?.text.contains("aufgeklappt") == true)
  }

  // MARK: Lakes with a shore that is closed all year

  @Test(
    "a part of the lake is closed all year, and the rest is open",
    arguments: [
      (720, ["Markierte Angelstrecken", "Übriges Ufer"], [.open, .closed]),
      (721, ["Markierte Angelstrecken", "Übriges Ufer"], [.open, .closed]),
      (748, ["Flachwasserzone", "Übriger See"], [.closed, .open]),
      (770, ["Markierter Teil am Ost- und Südufer", "Übriges Ufer"], [.open, .closed]),
    ] as [(Int, [String], [Status])],
    throughTheYear)
  func aLakeWithAClosedShore(
    lake: (number: Int, stretches: [String], statuses: [Status]), moment: String
  ) throws {
    let there = try water(lake.number, at: moment)

    #expect(there.partReports.map(\.stretch.name) == lake.stretches)
    #expect(there.partReports.map(\.report.status) == lake.statuses)
    #expect(there.partReports.allSatisfy { $0.report.nextChange == nil })
    #expect(there.statusReport?.status == .open)
  }

  /// Only the signs there tell the days.
  @Test func onHuntingDaysASignClosesAllOfTheStockumerSee() throws {
    let bans = try #require(try water(770).rules).filter { $0.kind == .ban && $0.isOnSite }

    #expect(bans.count == 1)
    #expect(bans.first?.text.hasPrefix("Kein Angeln an Jagdtagen") == true)
    #expect(bans.first?.text.contains("Schilder") == true)
    #expect(bans.first?.periods == [])
    #expect(bans.first?.weekdays == [])
    #expect(bans.first?.stretches == [])
  }

  /// No source says exactly where the marked parts of these two begin and end, unlike
  /// the sketch of the large Heidesee and the one of the Linner See.
  @Test func theMarkedPartsThatNoSketchShowsAreApproximate() throws {
    let approximate = try [505, 720, 721, 740, 748, 770].filter { number in
      try water(number).stretches.contains(where: \.hasApproximateEnd)
    }

    #expect(approximate == [720, 770])
  }

  @Test func theSmallHeideseeSaysThatNoSketchShowsItsMarkedParts() throws {
    let marked = try #require(try water(720).stretches.first)

    #expect(marked.description.contains("Keine Skizze der NWA"))
  }

  // MARK: Boats

  /// Each is there with its dates also on the days on which it does not hold.
  @Test(
    "the seasons for boats are listed with their dates",
    arguments: [
      (740, "Boote und Belly-Boote sind nur", "16. Mai bis 31. Januar", untilJanuaryFromMay),
      (748, "Boote und Belly-Boote sind nur", "16. Mai bis 31. Januar", untilJanuaryFromMay),
      (755, "Boote und Belly-Boote sind nur", "16. Mai bis 31. Januar", untilJanuaryFromMay),
      (
        765, "Belly-Boote sind nur", "16. Juni bis 31. Januar",
        ["2027-01-31": true, "2027-02-01": false, "2027-06-15": false, "2027-06-16": true]
      ),
      (
        740, "Nur östlich der Bojenkette", "15. Mai bis 15. September",
        ["2027-05-14": false, "2027-05-15": true, "2027-09-15": true, "2027-09-16": false]
      ),
      (
        748, "Boote und Belly-Boote dürfen noch nicht in den rechten Teil",
        "16. Mai bis 30. Juni",
        ["2027-05-15": false, "2027-05-16": true, "2027-06-30": true, "2027-07-01": false]
      ),
    ] as [(Int, String, String, [String: Bool])])
  func aSeasonForBoats(
    number: Int, start: String, times: String, holdsOn: [String: Bool]
  ) throws {
    let rule = try #require(try water(number).rules?.first { $0.text.hasPrefix(start) })
    #expect(rule.kind == .boats)

    for (day, holds) in holdsOn {
      let sheet = WaterSheet(try water(number, at: "\(day)T11:00:00Z"))
      let listed = try #require(sheet.rules?.rules.first { $0.text == rule.text })
      #expect(listed.times == times)
      #expect(listed.holding == (holds ? "Gilt heute" : nil), "\(day)")
    }
  }

  private static let untilJanuaryFromMay = [
    "2027-01-31": true, "2027-02-01": false, "2027-05-15": false, "2027-05-16": true,
  ]

  /// From the first moment of the Season on, no Status follows but the open one. At the
  /// Kronensee, the bathing bay has dates of its own.
  @Test(
    "a season for boats changes no Status",
    arguments: [(740, "Übriges Ufer"), (748, "Übriger See"), (755, nil), (765, nil)])
  func aSeasonForBoatsChangesNoStatus(number: Int, stretch: String?) throws {
    let lake = try water(number, at: "2027-01-01T00:00:00+01:00")
    let part = lake.partReports.first { $0.stretch.name == stretch }?.report
    let report = try #require(stretch == nil ? lake.statusReport : part)

    #expect(report.status == .open)
    #expect(report.nextChange == nil)
  }

  @Test(
    "bait boats are allowed at six of the lakes",
    arguments: [
      (505, "Keine Köder- und Futterboote."), (720, "Keine Köder- und Futterboote."),
      (721, "Köder- und Futterboote sind erlaubt."), (740, "Köder- und Futterboote sind erlaubt."),
      (748, "Köder- und Futterboote sind erlaubt."), (755, "Köder- und Futterboote sind erlaubt."),
      (765, "Köder- und Futterboote sind erlaubt."), (770, "Köder- und Futterboote sind erlaubt."),
    ])
  func baitBoats(number: Int, text: String) throws {
    let rules = try #require(try water(number).rules).filter { $0.text.contains(text) }

    #expect(rules.map(\.kind) == [.boats])
    #expect(rules.first?.periods == [])
  }

  // MARK: What else the sources say

  @Test(
    "the other Rules of the lakes hold all year",
    arguments: [
      (
        505,
        [
          (.other, "Am Reservebecken neben dem Alfsee ist das Angeln verboten"),
          (.other, "Schilder zeigen, wo die Abschnitte"), (.rodsAndBait, "Nicht vorfüttern"),
          (.boats, "Nur vom Ufer aus angeln."), (.access, "Den See nicht betreten"),
          (.access, "Überlaufschwelle und Ausgleichsbauwerk"),
          (.access, "Unbefestigte Flächen außerhalb der Abschnitte"),
          (.access, "Für die Zufahrt gelten eigene Schilder."),
          (.access, "Auf den Dämmen und Weiden"), (.other, "Den Bewuchs am Ufer schonen"),
          (.other, "Keine Pflanzen und keine gebietsfremden Fische"),
        ]
      ),
      (
        720,
        [
          (.access, "Dieses Ufer nicht betreten."),
          (.other, "Schilder zeigen, wo die erlaubten Strecken"),
          (.rodsAndBait, "Nur mit Maden und Würmern angeln und anfüttern."),
          (.boats, "Keine Köder- und Futterboote."),
        ] + theWayToBothHeideseen + atBothHeideseen
      ),
      (
        721,
        [
          (.access, "Dieses Ufer nicht betreten."),
          (.other, "Schilder zeigen, wo die erlaubten Strecken"),
          (.boats, "Köder- und Futterboote sind erlaubt."),
        ] + theWayToBothHeideseen + [
          (.access, "Für einige Parkplätze wird ein Schlüssel gebraucht."),
          (.access, "Der Stellplatz am Südufer"),
        ] + atBothHeideseen
      ),
      (
        740,
        [
          (.boats, "Köder- und Futterboote sind erlaubt."), (.boats, "Auf einem Boot"),
          (.access, "Zufahrt nur über die Langelager Straße."), needsAKey,
        ]
      ),
      (
        748,
        [
          (.access, "Die Flachwasserzone nicht betreten"),
          (.boats, "Boote und Belly-Boote dürfen nicht in die Flachwasserzone."),
          (.boats, "Köder- und Futterboote sind erlaubt."), (.boats, "Auf einem Boot"),
          (.other, "Der kleine Teich im Nordosten"), needsAKey,
        ]
      ),
      (
        755,
        [
          (.boats, "Köder- und Futterboote sind erlaubt."), (.boats, "Auf einem Boot"),
          (.access, "Den Weg nur bis zum Sperrschild befahren."), needsAKey,
        ]
      ),
      (
        765,
        [
          (.boats, "Außer Belly-Booten sind keine Boote"),
          (.boats, "Köder- und Futterboote sind erlaubt."),
        ]
      ),
      (
        770,
        [
          (.other, "Schilder der NWA zeigen"), (.boats, "Köder- und Futterboote sind erlaubt."),
          (.access, "Der See ist nur durch das Osttor"), needsAKey,
        ]
      ),
    ] as [(Int, [(RuleKind, String)])])
  func theOtherRulesOfTheLakes(number: Int, others: [(kind: RuleKind, start: String)]) throws {
    let rules = try #require(try water(number).rules).filter {
      $0.kind != .ban && $0.periods.isEmpty
    }

    expect(rules, toHoldAllYearAs: others, signs: Self.signsAtTheLakes)
  }

  private static let signsAtTheLakes: Set = [
    "Schilder zeigen, wo die Abschnitte", "Schilder zeigen, wo die erlaubten Strecken",
    "Schilder der NWA zeigen", "Für die Zufahrt gelten eigene Schilder.",
    "Auf den Dämmen und Weiden",
  ]
  private static let theWayToBothHeideseen: [(RuleKind, String)] = [
    (.access, "Zufahrt nur über den Schierloher Weg"),
    (.access, "Für die Zufahrt gelten eigene Schilder."),
    (.access, "Nur auf den ausgeschilderten Parkplätzen parken"),
  ]
  private static let atBothHeideseen: [(RuleKind, String)] = [
    (.access, "Das Betriebsgelände der Firma Niehaus nicht betreten."),
    (.other, "Kein offenes Feuer und kein Grillen."), (.other, "Vorsicht, Lebensgefahr"),
  ]
  private static let needsAKey: (RuleKind, String) = (
    .access, "Für den Zugang wird ein Schlüssel gebraucht."
  )

  /// The barrier in front of it is locked, and the way ends there.
  @Test func theCarParkOnTheSouthShoreOfTheLargeHeideseeNeedsAKey() throws {
    let rule = try #require(
      try water(721).rules?.first { $0.text.hasPrefix("Der Stellplatz am Südufer") })

    for word in [
      "Wiemannsweg", "verschlossenen Schranke", "Schlüssel", "Bestellung", "Pfand",
      "Geschäftsstelle", "Nicht über den Stellplatz hinaus",
    ] {
      #expect(rule.text.contains(word), "\(word)")
    }
  }

  /// The members and their families may not camp there either.
  @Test func atTheKronenseeTheCampsiteIsForAnglersAlone() throws {
    let rule = try #require(try water(740).rules?.first { $0.kind == .access })

    #expect(rule.text.contains("nur zum Angeln"))
    #expect(rule.stretches == ["Campingplatz und Gaststätte"])
    #expect(rule.periods.map { "\($0.from) \($0.to)" } == ["05-01 09-30"])
  }

  // MARK: Where the sources disagree

  @Test(
    "a Rule on which the sources disagree says which one it follows",
    arguments: [
      (720, "Keine Köder- und Futterboote.", ["Erlaubnisschein vom Dezember 2025", "strengeren"]),
      (720, "Zufahrt nur", ["Skizze", "Eckholtweg", "strengeren"]),
      (721, "Zufahrt nur", ["Skizze", "Eckholtweg", "strengeren", "2. Dezember 2026"]),
      (
        721, "Der Stellplatz am Südufer",
        ["Skizze", "keinen Schlüssel", "neueren", "2. Dezember 2026"]
      ),
      (
        740, "Wenn Schilder",
        ["Mai bis September", "15. Mai bis 15. September", "strengeren", "25. Mai 2025"]
      ),
      (
        740, "Zufahrt nur",
        ["Felsener Straße", "Zum Kronensee", "Erlaubnisschein vom Dezember 2025", "strengeren"]
      ),
      (740, "Boote und Belly-Boote sind nur", olderLeaflet),
      (748, "Boote und Belly-Boote sind nur", olderLeaflet),
      (755, "Boote und Belly-Boote sind nur", olderLeaflet),
      (748, "Angeln verboten.", ["Weisung", "30. April 2018", "strengeren"]),
      (
        765, "Belly-Boote sind nur", ["Erlaubnisschein vom Dezember 2025", "16. Mai", "strengeren"]
      ),
    ])
  func aLakeSaysWhichOfItsSourcesItFollows(
    number: Int, start: String, words: [String]
  ) throws {
    let note = try #require(try water(number).rules?.first { $0.text.hasPrefix(start) }?.note)

    for word in words { #expect(note.contains(word), "\(word)") }
  }

  private static let olderLeaflet = [
    "2012", "1. September bis 31. Dezember", "Erlaubnisschein vom Dezember 2025",
  ]

  // MARK: On the map

  @MainActor @Test func thePinsOfTheLakesWhereSignsDecideTooCarryASign() throws {
    let noon = try Date("2027-06-15T12:00:00+02:00", strategy: .iso8601)
    let map = MapModel(launch: .invented(with: try RuleBookDocument.shippedData(), now: { noon }))
    let pins = map.pins.filter { Self.lakes.contains($0.number) }

    #expect(pins.count == Self.lakes.count)
    #expect(pins.filter(\.hasOnSiteRule).map(\.number) == [505, 720, 721, 740, 770])
    #expect(
      pins.first { $0.number == 770 }?.accessibilityLabel
        == "770 Stockumer See, Stillgewässer, Frei, Schilder beachten")
  }

  private static let lakes = [505, 720, 721, 740, 748, 755, 765, 770]

  /// Directions lead to the Place. The shores are points of OpenStreetMap's outlines:
  /// one where fishing is allowed, and the closest one where it is closed all year.
  @Test(
    "the Place of a lake lies closer to a shore where fishing is allowed",
    arguments: [
      // Abschnitt 4, and the western shore.
      (
        505, [[52.4899, 7.98536], [52.48878, 7.98417], [52.48687, 7.9831]],
        [[52.49198, 7.96745], [52.48629, 7.9676], [52.47969, 7.96784]]
      ),
      // The shore along the Schierloher Weg, and the spawning ground opposite it.
      (
        721, [[52.09495, 8.03614], [52.09595, 8.03642], [52.09685, 8.03649]],
        [[52.09712, 8.03964], [52.0959, 8.03997], [52.09523, 8.03949]]
      ),
      // The eastern shore, and the northern one.
      (
        770, [[52.26031, 8.16168], [52.25935, 8.16203], [52.25913, 8.16191]],
        [[52.26082, 8.15988], [52.26079, 8.16082], [52.26078, 8.16125]]
      ),
    ])
  func thePlaceOfALakeLiesAtAnOpenShore(
    number: Int, open: [[Double]], closed: [[Double]]
  ) throws {
    let place = FlatLine.point(try water(number).place)

    #expect(FlatLine(open).distance(to: place) < 100)
    #expect(FlatLine(open).distance(to: place) < FlatLine(closed).distance(to: place))
  }
}
