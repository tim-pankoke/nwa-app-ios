import Foundation
import NWACore
import Testing

/// The sheet by which the User checks the Waters, on invented Rule books and on the
/// shipped one.
@Suite("The sheet for the Check")
struct CheckSheetTests {
  @Test func itShowsAllThatACheckOfAWaterCovers() throws {
    let water = CheckedWater.with {
      $0.check = nil
      $0.noteOnTheFish = "Der Verein hat zwei Listen."
    }

    let sheet = try sheet(
      of: [water.water],
      fish: InventedRuleBook.fish([
        InventedRuleBook.species("Aal", ["minimumSize": 50]),
        InventedRuleBook.species("Hecht", ["dailyLimit": 2]),
        InventedRuleBook.species("Zander", ["minimumSize": 45]),
      ]))

    #expect(
      sheet == """
        # Prüfung der Gewässer 2027

        Das Regelwerk hat die Version 1. Vergleiche alles, was zu einem Gewässer hier steht, mit seiner Seite und den Quellen. Stimmt es, trägt `make enter-check WATERS='<Nummern>'` die Prüfung ein (docs/setup.md).

        Eine Prüfung gilt für das, was ein Gewässer selbst hat. Die allgemeinen Regeln des Erlaubnisscheins zu Fischen und Raubfischen stehen deshalb nicht hier.

        ## 505 Mustersee

        Noch nicht geprüft

        [Seite der NWA zu diesem Gewässer](https://www.nwaev.de/index.php?section=gew_einz&nr=505&gewaess=fliess)

        ### Status 2027

        - **1. Januar bis 14. Februar:** frei
        - **15. Februar bis 15. März:** dienstags und freitags eingeschränkt; sonst frei
        - **16. März bis 30. September:** frei
        - **1. Oktober bis 31. Dezember:** dienstags und freitags eingeschränkt; sonst frei

        ### Regeln 2027 nach Strecke und Ufer

        #### Obere Strecke

        Vom Wehr bis zur Steinbrücke.

        Auf der Karte, flussabwärts gesehen: [Anfang](https://maps.apple.com/?ll=52.1,7.5&q=Anfang), [Ende](https://maps.apple.com/?ll=52.2,7.6&q=Ende)

        **Linkes Ufer (flussabwärts gesehen)**

        Status:

        - **1. Januar bis 14. Februar:** frei
        - **15. Februar bis 15. März:** dienstags und freitags gesperrt; sonst frei
        - **16. März bis 30. September:** frei
        - **1. Oktober bis 31. Dezember:** dienstags und freitags gesperrt; sonst frei

        Regeln:

        - **Kein Angeln.** Dienstags und freitags, 15. Februar bis 15. März, 1. Oktober bis 31. Dezember. [Quelle](https://www.example.com/regeln)

        **Rechtes Ufer (flussabwärts gesehen)**

        Status:

        - **Ganzjährig:** frei

        #### Untere Strecke

        Der Rest.

        Ein Ende dieser Strecke ist nur ungefähr angegeben. Es zählen die Schilder am Gewässer.

        Status:

        - **Ganzjährig:** frei

        ### Regeln 2027 am ganzen Gewässer

        - **Nur "eine" Rute.** Ganzjährig. [Quelle](https://www.example.com/regeln)
          - Hinweis: Zwei Quellen.

        ### Raubfischschonzeit

        - **Keine Kunstköder.** 1. Februar bis 30. April. [Quelle](https://www.example.com/regeln)

        ### Fische

        - **Hecht:** Entnahmefenster 50 bis 85 cm, höchstens 2 pro Tag
        - **Zander:** Schonzeit 15. März bis 15. Mai, Mindestmaß 45 cm

        Hinweis: Der Verein hat zwei Listen.

        [Quelle](https://www.example.com/fische)

        """)
  }

  // MARK: The Status through the year

  @Test(
    "the Status through the year comes as periods, by weekday and at night where these count",
    arguments: YearOfStatus.allCases)
  func theStatusThroughTheYearComesAsPeriods(_ year: YearOfStatus) throws {
    let water = InventedRuleBook.water(505, rules: year.rules)

    let sheet = try sheet(of: [water], season: year.season)

    #expect(try section("### Status \(year.season)", of: sheet) == year.periods.map { "- \($0)" })
  }

  @Test func eachBankHasAStatusThroughTheYearOfItsOwn() throws {
    let water = InventedRuleBook.water(
      505, kind: "river", stretches: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: [
        InventedRuleBook.rule(text: "Links nicht.", periods: [("01-01", "06-30")], banks: ["left"])
      ])

    let sheet = try sheet(of: [water])

    #expect(
      try section("### Status 2027", of: sheet) == [
        "- **1. Januar bis 30. Juni:** eingeschränkt", "- **1. Juli bis 31. Dezember:** frei",
      ])
    #expect(
      try section("#### Obere Strecke", of: sheet) == [
        "Vom Wehr bis zur Steinbrücke.",
        "**Linkes Ufer (flussabwärts gesehen)**",
        "Status:",
        "- **1. Januar bis 30. Juni:** gesperrt", "- **1. Juli bis 31. Dezember:** frei",
        "Regeln:",
        "- **Links nicht.** 1. Januar bis 30. Juni. [Quelle](https://www.example.com/regeln)",
        "**Rechtes Ufer (flussabwärts gesehen)**",
        "Status:",
        "- **Ganzjährig:** frei",
      ])
  }

  /// Each of the four Banks is closed in another month.
  @Test func eachBankOfEachStretchHasItsOwnPeriods() throws {
    let stretches = ["Obere Strecke", "Untere Strecke"]
    let closed = [("Obere Strecke", "east"), ("Obere Strecke", "west"), ("Untere Strecke", "east")]
    let water = InventedRuleBook.water(
      505, kind: "river",
      stretches: stretches.map { InventedRuleBook.stretch($0, banks: ["west", "east"]) },
      rules: closed.enumerated().map { index, part in
        InventedRuleBook.rule(
          periods: [("0\(index + 1)-01", "0\(index + 1)-28")], stretches: [part.0],
          banks: [part.1])
      })

    let sheet = try sheet(of: [water])

    let bans = try stretches.map { stretch in
      try section("#### \(stretch)", of: sheet)
        .filter { $0.hasPrefix("**") || $0.hasSuffix(" gesperrt") }
    }
    #expect(
      bans == [
        [
          "**Ostufer**", "- **1. Januar bis 28. Januar:** gesperrt",
          "**Westufer**", "- **1. Februar bis 28. Februar:** gesperrt",
        ],
        ["**Ostufer**", "- **1. März bis 28. März:** gesperrt", "**Westufer**"],
      ])
  }

  // MARK: The Rules

  @Test func anOnSiteRuleComesWithItsMark() throws {
    let water = InventedRuleBook.water(
      505, rules: [InventedRuleBook.rule(text: "Nach Schild.", onSite: true)])

    #expect(
      try section("### Regeln 2027", of: sheet(of: [water])) == [
        "- **Nach Schild.** Regel vor Ort: Bitte die Schilder am Gewässer beachten. [Quelle](https://www.example.com/regeln)"
      ])
  }

  /// A Rule of the whole Stretch comes behind its Banks.
  @Test func theRulesOfBothBanksAreThoseOfTheStretch() throws {
    let water = InventedRuleBook.water(
      505, kind: "river", stretches: [InventedRuleBook.stretch(banks: ["left", "right"])],
      rules: [InventedRuleBook.rule(text: "Beide.", stretches: ["Obere Strecke"])])

    #expect(
      try section("#### Obere Strecke", of: sheet(of: [water])).suffix(2) == [
        "Regeln der ganzen Strecke:",
        "- **Beide.** Ganzjährig. [Quelle](https://www.example.com/regeln)",
      ])
  }

  @Test func aWaterWithoutRulesOfItsOwnSaysSo() throws {
    let water = InventedRuleBook.water(505, rules: [], predatorRules: [])

    let sheet = try sheet(of: [water])

    #expect(
      try section("### Regeln 2027", of: sheet) == [
        "Dieses Gewässer hat keine eigenen Regeln. Es gelten die allgemeinen des Erlaubnisscheins."
      ])
    #expect(try section("### Raubfischschonzeit", of: sheet) == ["Die allgemeine gilt hier nicht."])
    #expect(!sheet.contains("### Fische"))
  }

  /// It says why, in the words of the app.
  @Test func whereTheAppHasNoRulesThereIsNoStatusThroughTheYear() throws {
    let sheet = try sheet(of: [
      InventedRuleBook.water(505), InventedRuleBook.water(300, name: "Kanal", kind: "canal"),
    ])

    #expect(
      try section("## 505 Mustersee", of: sheet).last
        == "Die Regeln dieses Gewässers sind in der App noch nicht eingetragen, es gilt der Erlaubnisschein."
    )
    #expect(
      try section("## 300 Kanal", of: sheet).last?.hasPrefix("An den Kanalstrecken gibt der")
        == true)
    #expect(!sheet.contains("### "))
  }

  // MARK: The fish

  @Test(
    "a species comes with all that holds for it at the Water",
    arguments: [
      (
        ["minimumSize": 60],
        "Schonzeit 1. Februar bis 15. Mai, Mindestmaß 60 cm, kein Mindestmaß als Köderfisch, höchstens 2 pro Tag"
      ),
      (
        ["dailyLimit": 1, "noMinimumSizeAsBait": false],
        "Schonzeit 1. Februar bis 15. Mai, Mindestmaß 50 cm, auch als Köderfisch, höchstens 1 pro Tag"
      ),
      (["closedSeason": InventedRuleBook.period("01-01", "12-31")], "Schonzeit ganzjährig"),
      (["keeping": "required"], "immer entnehmen"),
      (["keeping": "forbidden"], "nicht entnehmen"),
    ] as [([String: any Sendable], String)])
  func aSpeciesComesWithAllThatHoldsForItAtTheWater(
    own: [String: any Sendable], line: String
  ) throws {
    let water = InventedRuleBook.water(
      505, rules: [], fish: InventedRuleBook.fish([InventedRuleBook.species("Hecht", own)]))
    let general = InventedRuleBook.species(
      "Hecht",
      [
        "closedSeason": InventedRuleBook.period("02-01", "05-15"), "minimumSize": 50,
        "dailyLimit": 2, "noMinimumSizeAsBait": true,
      ])

    let sheet = try sheet(of: [water], fish: InventedRuleBook.fish([general]))

    #expect(
      try section("### Fische", of: sheet) == [
        "- **Hecht:** \(line)", "[Quelle](https://www.example.com/fische)",
      ])
  }

  // MARK: The Waters

  @Test func theOneOfTheShippedRuleBookHasAllThatEachWaterHasOfItsOwn() throws {
    let document = try RuleBookDocument(data: RuleBookDocument.shippedData())
    let waters = try #require(document.ruleBooks.last).waters

    let sheet = try CheckSheet.markdown(of: document, for: .all)

    let sections = sheet.components(separatedBy: "\n## ").dropFirst()
    #expect(sections.count == waters.count)
    for (water, section) in zip(waters, sections) {
      #expect(section.hasPrefix("\(water.number) \(water.name)\n"))
      let rules = (water.rules ?? []) + (water.rules == nil ? [] : water.predatorRules ?? [])
      let fish = water.rules == nil ? nil : water.fish
      let texts =
        [water.page.absoluteString]
        + rules.flatMap { [$0.text, $0.source.absoluteString, $0.note ?? ""] }
        + water.stretches.filter { _ in water.rules != nil }.flatMap { [$0.name, $0.description] }
        + (fish?.sources.map(\.absoluteString) ?? []) + (fish?.species.map(\.name) ?? [])
        + [fish?.note ?? ""]
      for text in texts where !text.isEmpty {
        #expect(section.contains(text), "\(water.number) \(water.name)")
      }
    }
  }

  @Test func itHasEveryWaterOrThoseGivenOrTheUncheckedOnes() throws {
    let waters = [
      CheckedWater().water, InventedRuleBook.water(506, rules: []), InventedRuleBook.water(520),
      InventedRuleBook.water(300, kind: "canal"),
    ]

    #expect(try headings(of: sheet(of: waters)) == [505, 506, 520, 300])
    #expect(try headings(of: sheet(of: waters, .waters([520, 505, 520]))) == [505, 520])
    #expect(try headings(of: sheet(of: waters, .unchecked)) == [506, 520])
    #expect(
      try section("## 505 Mustersee", of: sheet(of: waters)).first
        == "Regeln zuletzt geprüft am 10. Januar 2027")
  }

  @Test func whereEveryWaterIsCheckedItSaysSo() throws {
    let sheet = try sheet(of: [CheckedWater().water], .unchecked)

    #expect(headings(of: sheet) == [])
    #expect(sheet.hasSuffix("\n\nAlle Gewässer sind geprüft.\n"))
  }

  @Test(arguments: [
    ([], CheckScope.all), (["unchecked"], .unchecked), (["505"], .waters([505])),
    (["505", "720"], .waters([505, 720])),
  ])
  func theWordsOfTheCommandSayWhichWaters(words: [String], scope: CheckScope) throws {
    #expect(try CheckScope(words: words) == scope)
  }

  @Test(arguments: ["Alfsee", "505,720", "99999999999999999999", "unchecked"])
  func aWordThatIsNoNumberIsRefused(word: String) {
    #expect(throws: CheckRefusal(["\(word) is no number of a Water"])) {
      try CheckScope(words: ["505", word])
    }
  }

  @Test func itRefusesANumberThatNoWaterHas() throws {
    #expect(throws: CheckRefusal(["999 is no Water of the Rule book"])) {
      try sheet(of: [InventedRuleBook.water(505)], .waters([505, 999]))
    }
  }

  @Test func itIsForTheNewestSeason() throws {
    let waters = [InventedRuleBook.water(505, rules: [])]
    let document = try RuleBookDocument(
      data: InventedRuleBook.document(seasons: [2027: waters, 2028: waters]))

    let sheet = try CheckSheet.markdown(of: document, for: .all)

    #expect(sheet.hasPrefix("# Prüfung der Gewässer 2028\n"))
    #expect(sheet.contains("### Status 2028"))
    #expect(headings(of: sheet) == [505])
  }

  @Test func withoutARuleBookThereIsNone() throws {
    let document = try RuleBookDocument(data: InventedRuleBook.document(seasons: [:]))

    #expect(throws: CheckRefusal(["The document holds no Rule book"])) {
      try CheckSheet.markdown(of: document, for: .all)
    }
  }

  /// The numbers of its Waters.
  private func headings(of sheet: String) -> [Int] {
    sheet.matches(of: #/(?m)^## (\d+) /#).compactMap { Int($0.1) }
  }

  /// The lines of a section but the blank ones, up to the next heading.
  private func section(_ heading: String, of sheet: String) throws -> [String] {
    let lines = sheet.split(separator: "\n").map(String.init)
    let start = try #require(lines.firstIndex(of: heading))
    return Array(lines[(start + 1)...].prefix { !$0.hasPrefix("#") })
  }

  private func sheet(
    of waters: [[String: Any]], season: Int = 2027,
    fish: [String: Any] = InventedRuleBook.fish(), _ scope: CheckScope = .all
  ) throws -> String {
    try CheckSheet.markdown(
      of: RuleBookDocument(
        data: InventedRuleBook.document(seasons: [season: waters], fish: fish)),
      for: scope)
  }
}

/// Rules of a Water, with the periods in which its Status is another one.
enum YearOfStatus: CaseIterable {
  case noRules, period, overTheTurnOfTheYear, wholeYear, singleDay, limit, limitInABan
  case atNight, atNightInAPeriod, weekday, weekend, wholeWeek, weekdayAtNight, onSite, leapYear

  var season: Int { self == .leapYear ? 2028 : 2027 }

  var rules: [[String: Any]] {
    switch self {
    case .noRules: []
    case .period: [InventedRuleBook.rule(periods: [("02-15", "03-15")])]
    case .overTheTurnOfTheYear: [InventedRuleBook.rule(periods: [("10-15", "03-15")])]
    case .wholeYear: [InventedRuleBook.rule()]
    case .singleDay: [InventedRuleBook.rule(periods: [("05-01", "05-01")])]
    case .limit: [InventedRuleBook.rule("rods-and-bait", periods: [("12-01", "12-31")])]
    case .limitInABan:
      [
        InventedRuleBook.rule("rods-and-bait", periods: [("01-01", "04-30")]),
        InventedRuleBook.rule(periods: [("02-01", "02-28")]),
      ]
    case .atNight: [InventedRuleBook.rule(atNight: true)]
    case .atNightInAPeriod:
      [InventedRuleBook.rule(periods: [("05-01", "12-31")], atNight: true)]
    case .weekday:
      [InventedRuleBook.rule(periods: [("11-01", "12-31")], weekdays: ["tuesday"])]
    case .weekend: [InventedRuleBook.rule(weekdays: ["sunday", "saturday"])]
    case .wholeWeek:
      [
        InventedRuleBook.rule(weekdays: ["monday", "tuesday", "wednesday", "thursday"]),
        InventedRuleBook.rule(weekdays: ["friday", "saturday", "sunday"]),
      ]
    case .weekdayAtNight: [InventedRuleBook.rule(weekdays: ["friday"], atNight: true)]
    case .onSite: [InventedRuleBook.rule(onSite: true)]
    case .leapYear: [InventedRuleBook.rule(periods: [("02-29", "02-29")])]
    }
  }

  var periods: [String] {
    switch self {
    case .noRules, .onSite: ["**Ganzjährig:** frei"]
    case .period:
      [
        "**1. Januar bis 14. Februar:** frei", "**15. Februar bis 15. März:** gesperrt",
        "**16. März bis 31. Dezember:** frei",
      ]
    case .overTheTurnOfTheYear:
      [
        "**1. Januar bis 15. März:** gesperrt", "**16. März bis 14. Oktober:** frei",
        "**15. Oktober bis 31. Dezember:** gesperrt",
      ]
    case .wholeYear, .wholeWeek: ["**Ganzjährig:** gesperrt"]
    case .singleDay:
      [
        "**1. Januar bis 30. April:** frei", "**1. Mai:** gesperrt",
        "**2. Mai bis 31. Dezember:** frei",
      ]
    case .limit:
      [
        "**1. Januar bis 30. November:** frei", "**1. Dezember bis 31. Dezember:** eingeschränkt",
      ]
    case .limitInABan:
      [
        "**1. Januar bis 31. Januar:** eingeschränkt", "**1. Februar bis 28. Februar:** gesperrt",
        "**1. März bis 30. April:** eingeschränkt", "**1. Mai bis 31. Dezember:** frei",
      ]
    case .atNight: ["**Ganzjährig:** frei, nachts gesperrt"]
    case .atNightInAPeriod:
      [
        "**1. Januar bis 30. April:** frei",
        "**1. Mai bis 31. Dezember:** frei, nachts gesperrt",
      ]
    case .weekday:
      [
        "**1. Januar bis 31. Oktober:** frei",
        "**1. November bis 31. Dezember:** dienstags gesperrt; sonst frei",
      ]
    case .weekend: ["**Ganzjährig:** samstags und sonntags gesperrt; sonst frei"]
    case .weekdayAtNight: ["**Ganzjährig:** freitags frei, nachts gesperrt; sonst frei"]
    case .leapYear:
      [
        "**1. Januar bis 28. Februar:** frei", "**29. Februar:** gesperrt",
        "**1. März bis 31. Dezember:** frei",
      ]
    }
  }
}
