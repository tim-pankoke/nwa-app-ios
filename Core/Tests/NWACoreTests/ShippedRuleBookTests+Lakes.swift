import Foundation
import NWACore
import Testing

// The lakes and ponds in the Rule book that ships with the app.

extension ShippedRuleBookTests {
  @Test func theRulesOfEveryStillWaterAreEntered() throws {
    #expect(try stillWaters().filter { $0.rules == nil }.map(\.number) == [])
  }

  /// Neither the page of these nor the Permit names a Rule.
  @Test func fourStillWatersHaveNoRulesOfTheirOwn() throws {
    let withoutRules = try stillWaters().filter { $0.rules == [] }

    #expect(withoutRules.map(\.number) == [520, 730, 745, 780])
    for water in withoutRules { try expectOpenAllYear(water.number) }
  }

  /// Its page names no Rule, and the Permit has the symbol of a key beside its name.
  @Test func theHaseteichNeedsAKeyAndHasNoOtherRule() throws {
    expect(try #require(try water(149).rules), toHoldAllYearAs: [Self.needsAKey])
    try expectOpenAllYear(149)
  }

  /// It is not settled whether there still is one, so no Stretch is closed.
  @Test(
    "a lake where only an older portrait names a spawning ground has an On-site Rule on it and is open all year",
    arguments: [530, 727, 731])
  func aSpawningGroundThatOnlyAnOlderPortraitNames(number: Int) throws {
    let lake = try water(number)
    let rules = try #require(lake.rules).filter { $0.text.contains("Laichschongebiet") }

    expect(
      rules, toHoldAllYearAs: [(.ban, "An Laichschongebieten ist das Angeln verboten.")],
      signs: ["An Laichschongebieten ist das Angeln verboten."])
    #expect(rules.first?.text.contains("Schilder am See") == true)
    #expect(lake.stretches == [])
    try expectOpenAllYear(number)
  }

  @Test(arguments: [530, 731])
  func theRuleOnSpawningGroundsIsTheOnlyOneOfTheseLakes(number: Int) throws {
    #expect(try water(number).rules?.count == 1)
  }

  private func expectOpenAllYear(
    _ number: Int, sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let report = try #require(
      try water(number, at: "2027-01-01T00:00:00+01:00").statusReport,
      sourceLocation: sourceLocation)
    #expect(report.status == .open, "\(number)", sourceLocation: sourceLocation)
    #expect(report.nextChange == nil, "\(number)", sourceLocation: sourceLocation)
  }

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
      (560, ["Angelstrecke am Westufer", "Übriges Ufer"], [.open, .closed]),
      (720, ["Markierte Angelstrecken", "Übriges Ufer"], [.open, .closed]),
      (721, ["Markierte Angelstrecken", "Übriges Ufer"], [.open, .closed]),
      (748, ["Flachwasserzone", "Übriger See"], [.closed, .open]),
      (770, ["Markierter Teil am Ost- und Südufer", "Übriges Ufer"], [.open, .closed]),
      (775, ["Laichschongebiet", "Übriger Teich"], [.closed, .open]),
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

  /// No source says exactly where the parts of these three begin and end, unlike the
  /// sketches of the Rubbenbruchsee, the large Heidesee and the Linner See.
  @Test func thePartsThatNoSketchShowsAreApproximate() throws {
    let approximate = try [505, 560, 720, 721, 740, 748, 770, 775].filter { number in
      try water(number).stretches.contains(where: \.hasApproximateEnd)
    }

    #expect(approximate == [720, 770, 775])
  }

  @Test func theSmallHeideseeSaysThatNoSketchShowsItsMarkedParts() throws {
    let marked = try #require(try water(720).stretches.first)

    #expect(marked.description.contains("Keine Skizze der NWA"))
  }

  /// No source says where the closed parts of 727 and 760 are, or which days are hunting
  /// days at 770, so the Rule is for the whole Water and leaves its Status open.
  @Test(
    "what only signs show as closed is an On-site Rule",
    arguments: [
      (727, "Einzelne Strecken sind gesperrt", ["abbrechen", "Schilder"]),
      (760, "Der Teil, der der Gemeinde Recke gehört, ist gesperrt.", ["Schilder der NWA"]),
      (770, "Kein Angeln an Jagdtagen", ["Schilder"]),
    ])
  func whatOnlySignsShowAsClosed(number: Int, start: String, words: [String]) throws {
    let bans = try #require(try water(number).rules).filter {
      $0.kind == .ban && $0.text.hasPrefix(start)
    }

    expect(bans, toHoldAllYearAs: [(.ban, start)], signs: [start])
    #expect(bans.first?.stretches == [])
    for word in words { #expect(bans.first?.text.contains(word) == true, "\(word)") }
    try expectOpenAllYear(number)
  }

  @Test func atTheRubbenbruchseeSignsShowTheReleasedPlaces() throws {
    let onSite = try #require(try water(560).rules).filter(\.isOnSite)

    #expect(onSite.map(\.kind) == [.other])
    #expect(onSite.first?.stretches == ["Angelstrecke am Westufer"])
    #expect(onSite.first?.text.contains("Vereinszeitschrift „NWA-Nachrichten“") == true)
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
    "the Rules on boats change no Status",
    arguments: [(740, "Übriges Ufer"), (748, "Übriger See"), (755, nil), (765, nil)])
  func theRulesOnBoatsChangeNoStatus(number: Int, stretch: String?) throws {
    let lake = try water(number, at: "2027-01-01T00:00:00+01:00")
    let part = lake.partReports.first { $0.stretch.name == stretch }?.report
    let report = try #require(stretch == nil ? lake.statusReport : part)

    #expect(report.status == .open)
    #expect(report.nextChange == nil)
  }

  /// At 765 belly boats are the only ones allowed. The Permit names them where it forbids
  /// to lay something out, but not where it says where a boat may not go, so the Rule has
  /// a note. `theOtherRulesOfTheLakes` shows that it holds all year.
  @Test(
    "a Rule on boats says what may not be laid out from one, and where it may not go",
    arguments: [
      (740, "Vom Boot oder Belly-Boot aus", "Boote und Belly-Boote dürfen nicht"),
      (748, "Vom Boot oder Belly-Boot aus", "Boote und Belly-Boote dürfen nicht"),
      (755, "Vom Boot oder Belly-Boot aus", "Boote und Belly-Boote dürfen nicht"),
      (765, "Vom Belly-Boot aus", "Belly-Boote dürfen nicht"),
    ])
  func whatABoatMayNotDo(number: Int, start: String, boats: String) throws {
    let rules = try #require(try water(number).rules).filter { $0.text.contains("auslegen") }
    let rule = try #require(rules.first)

    #expect(rules.count == 1)
    #expect(rule.kind == .boats)
    #expect(rule.text.hasPrefix(start))
    #expect(rule.text.contains(". \(boats)"))
    for word in ["Montagen", "Köder", "Futter", "Schilf", "gesperrte", "Laichschongebiete"] {
      #expect(rule.text.contains(word), "\(word)")
    }
    #expect(rule.stretches == [])
    let note = try #require(rule.note)
    for word in [
      "Erlaubnisschein vom Dezember 2025", "nur Boote", "Belly-Boote", "lässt er offen",
      "Die App folgt der strengeren Lesart.",
    ] {
      #expect(note.contains(word), "\(word)")
    }
    #expect(
      rule.source.absoluteString
        == "https://www.nwaev.de/00/script_datei.php?verz=norm&datei=nwa/2512gewaesserordnung.pdf")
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
          (.boats, "Nur vom Ufer aus angeln. Keine Köder- und Futterboote."),
          (.access, "Den See nicht betreten"),
          (.access, "Überlaufschwelle und Ausgleichsbauwerk"),
          (.access, "Unbefestigte Flächen außerhalb der Abschnitte"),
          (.access, "Für die Zufahrt gelten eigene Schilder."),
          (.access, "Auf den Dämmen und Weiden"), (.other, "Den Bewuchs am Ufer schonen"),
          (.other, "Keine Pflanzen und keine gebietsfremden Fische"),
        ]
      ),
      (
        540,
        [
          (.rodsAndBait, "Höchstens 2 Ruten mit beliebigem zulässigem Köder, oder nur 1 Spinnrute"),
          (.rodsAndBait, "Keine Boilies, weder als Köder noch zum Anfüttern."),
        ]
      ),
      (550, [baitBoatsAreAllowed]),
      (
        560,
        [
          (.other, "Schilder der NWA zeigen die freigegebenen Stellen."),
          (.other, "Höchstens 20 Personen dürfen hier zugleich angeln."), baitBoatsAreAllowed,
          (.access, "Nicht mit dem Auto bis an den See fahren."),
        ]
      ),
      (710, [baitBoatsAreAllowed]),
      (711, [baitBoatsAreAllowed]),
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
          baitBoatsAreAllowed,
        ] + theWayToBothHeideseen + [
          (.access, "Für einige Parkplätze wird ein Schlüssel gebraucht."),
          (.access, "Der Stellplatz am Südufer"),
        ] + atBothHeideseen
      ),
      (
        725,
        [(.boats, "Keine Köder- und Futterboote, auch keine anderen Modellboote."), needsAKey]
      ),
      (727, [baitBoatsAreAllowed, parkOnTheLakesGrounds, needsAKey]),
      (728, [parkOnTheLakesGrounds, needsAKey]),
      (
        740,
        [
          baitBoatsAreAllowed, (.boats, "Auf einem Boot"), nothingIsLaidOutFromABoat,
          (.access, "Zufahrt nur über die Langelager Straße."), needsAKey,
        ]
      ),
      (
        748,
        [
          (.access, "Die Flachwasserzone nicht betreten"),
          (.boats, "Boote und Belly-Boote dürfen nicht in die Flachwasserzone."),
          baitBoatsAreAllowed, (.boats, "Auf einem Boot"), nothingIsLaidOutFromABoat,
          (.other, "Der kleine Teich im Nordosten"), needsAKey,
        ]
      ),
      (
        755,
        [
          baitBoatsAreAllowed, (.boats, "Auf einem Boot"), nothingIsLaidOutFromABoat,
          (.access, "Den Weg nur bis zum Sperrschild befahren."), needsAKey,
        ]
      ),
      (
        760,
        [
          (.rodsAndBait, "Nur mit Maden und Würmern anfüttern."),
          (.rodsAndBait, "Beim Köder am Haken macht dieses Gewässer keine Einschränkung"),
        ]
      ),
      (
        765,
        [
          (.boats, "Außer Belly-Booten sind keine Boote"), baitBoatsAreAllowed,
          (.boats, "Vom Belly-Boot aus"),
        ]
      ),
      (
        770,
        [
          (.other, "Schilder der NWA zeigen"), baitBoatsAreAllowed,
          (.access, "Der See ist nur durch das Osttor"), needsAKey,
        ]
      ),
      (
        775,
        [
          (.other, "Keine Angelzelte."), (.other, "Vorsicht, Lebensgefahr"),
          (.access, "Auf dem Teichgelände nicht mit Kraftfahrzeugen fahren."),
          (.access, "Beim Parken Platz"), needsAKey,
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
    "Schilder der NWA zeigen", "Schilder der NWA zeigen die freigegebenen Stellen.",
    "Für die Zufahrt gelten eigene Schilder.",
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
  private static let baitBoatsAreAllowed: (RuleKind, String) = (
    .boats, "Köder- und Futterboote sind erlaubt."
  )
  private static let nothingIsLaidOutFromABoat: (RuleKind, String) = (
    .boats, "Vom Boot oder Belly-Boot aus"
  )
  private static let parkOnTheLakesGrounds: (RuleKind, String) = (
    .access, "Nur auf dem eingezäunten Seegelände parken."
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
      (
        530, "An Laichschongebieten",
        ["ganze Nordufer", "keinen Teil des Sees als gesperrt"] + spawningGroundOfAPortrait
      ),
      (
        540, "Angeln verboten.",
        ["Sonnenuntergang als Anfang und als Ende", "Erlaubnisschein vom Dezember 2025"]
      ),
      (560, "Angeln verboten.", ["2008", "100 m", "Landspitze", "neueren Skizze", "strengeren"]),
      (720, "Keine Köder- und Futterboote.", ["Erlaubnisschein vom Dezember 2025", "strengeren"]),
      (720, "Zufahrt nur", ["Skizze", "Eckholtweg", "strengeren"]),
      (721, "Zufahrt nur", ["Skizze", "Eckholtweg", "strengeren", "2. Dezember 2026"]),
      (
        721, "Der Stellplatz am Südufer",
        ["Skizze", "keinen Schlüssel", "neueren", "2. Dezember 2026"]
      ),
      (
        727, "An Laichschongebieten",
        ["schmale Ende", "diesen Teil des Sees nicht als gesperrt"] + spawningGroundOfAPortrait
      ),
      (
        731, "An Laichschongebieten",
        ["ersten Parkplatz", "keinen Teil des Sees als gesperrt"] + spawningGroundOfAPortrait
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
        760, "Nur mit Maden und Würmern anfüttern.",
        ["Lebendköder", "Erlaubnisschein vom Dezember 2025", "strengeren"]
      ),
      (
        775, "Angeln verboten.",
        ["8. August 2025", "Laichschongebiet", "Erlaubnisschein vom Dezember 2025", "strengeren"]
      ),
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

  /// The sources disagree on lures only while the Predator Rule holds, which has the note.
  @Test func atTheReckerTeichTheRuleOnLuresLeavesTheirDatesToThePredatorRule() throws {
    let rules = try #require(try water(760).rules).filter { $0.text.contains("Kunstköder") }

    #expect(rules.count == 1)
    #expect(rules.first?.text.contains("schonzeit") == false)
    #expect(rules.first?.note == nil)
  }

  private static let spawningGroundOfAPortrait = [
    "älteres Gewässerporträt", "Erlaubnisschein vom Dezember 2025", "nennen keines",
    "nicht geklärt",
  ]
  private static let olderLeaflet = [
    "2012", "1. September bis 31. Dezember", "Erlaubnisschein vom Dezember 2025",
  ]

  // MARK: On the map

  @MainActor @Test func thePinsOfTheLakesWhereSignsDecideTooCarryASign() throws {
    let noon = try Date("2027-06-15T12:00:00+02:00", strategy: .iso8601)
    let map = MapModel(launch: .invented(with: try RuleBookDocument.shippedData(), now: { noon }))
    let numbers = try stillWaters().map(\.number)
    let pins = map.pins.filter { numbers.contains($0.number) }

    #expect(pins.count == numbers.count)
    #expect(
      pins.filter(\.hasOnSiteRule).map(\.number) == [
        505, 530, 560, 720, 721, 727, 731, 740, 760, 770,
      ])
    #expect(
      pins.first { $0.number == 770 }?.accessibilityLabel
        == "770 Stockumer See, Stillgewässer, Frei, Schilder beachten")
  }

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
      // The released stretch, and the shore beyond its northern end.
      (
        560, [[52.2859, 7.98849], [52.28443, 7.98929], [52.28269, 7.99034]],
        [[52.286, 7.98841], [52.286, 7.98825], [52.28577, 7.98769]]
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
      // The eastern shore, and the south-western corner with the spawning ground.
      (
        775, [[52.40739, 8.47718], [52.40729, 8.47706], [52.40669, 8.47711]],
        [[52.40604, 8.47609], [52.406, 8.4756]]
      ),
    ] as [(Int, [[Double]], [[Double]])])
  func thePlaceOfALakeLiesAtAnOpenShore(
    number: Int, open: [[Double]], closed: [[Double]]
  ) throws {
    let place = FlatLine.point(try water(number).place)

    #expect(FlatLine(open).distance(to: place) < 100)
    #expect(FlatLine(open).distance(to: place) < FlatLine(closed).distance(to: place))
  }
}
