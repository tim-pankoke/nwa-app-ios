import Foundation
import NWACore
import Testing

/// The page "Info", as the map opens it.
@MainActor @Suite("The page Info")
struct InfoTests {
  @Test func itBeginsWithTheSameNoticeAsTheFirstLaunch() throws {
    let launch = Launch.invented(with: try InventedRuleBook.document(), now: { .now })
    let notice = try #require(AppNoticeModel(launch: launch).notice)

    #expect(MapModel(launch: launch).info(appVersion: "1.2.3").sections.first == notice)
  }

  /// Where the year has no Rule book, the app has the Waters of the newest one.
  @Test(arguments: [
    ("2027-12-31T22:59:59Z", "Saison 2027"), ("2027-12-31T23:00:00Z", "Saison 2028"),
    ("2026-12-27T12:00:00Z", "Saison 2028"),
  ])
  func itNamesTheRuleBookInUseAndTheVersionOfTheApp(moment: String, season: String) throws {
    let waters = [InventedRuleBook.water()]
    let document = try InventedRuleBook.document(
      version: 12, seasons: [2027: waters, 2028: waters])

    let version = try section("Version", of: map(with: document, at: moment))

    #expect(version.texts == ["Regelwerk: \(season), Version 12", "App: Version 1.2.3"])
    #expect(version.links.map(\.title) == ["Quelltext der App auf GitHub"])
    #expect(
      version.links.map(\.address.absoluteString)
        == ["https://github.com/tim-pankoke/nwa-app-ios"])
  }

  @Test func withoutARuleBookItCanReadItSaysSo() throws {
    let version = try section("Version", of: map(with: Data()))

    #expect(version.texts == ["Regelwerk: keines, das die App lesen kann", "App: Version 1.2.3"])
  }

  @Test func itNamesTheSourcesAndWhomTheDocumentCreditsForItsLines() throws {
    let lines = [InventedRuleBook.line(of: 505, [[52.4, 8.0], [52.401, 8.0]])]

    let sources = try section(
      "Quellen", of: map(with: InventedRuleBook.document(lines: lines)))

    #expect(
      sources.texts == [
        "Die Regeln stammen aus dem Erlaubnisschein und von der Website der NWA. "
          + "Die App gibt sie in eigenen Worten wieder.",
        "Die Tiefenkarten und Nachrichten stammen von der Website der NWA.",
        "Die Linien der Flüsse stammen von OpenStreetMap: © Musterkarte.",
      ])
    #expect(
      sources.links.map(\.title) == ["Website der NWA", "Lizenz der Daten von OpenStreetMap"])
    #expect(
      sources.links.map(\.address.absoluteString)
        == ["https://www.nwaev.de/", "https://www.openstreetmap.org/copyright"])
  }

  @Test func theRuleBookThatShipsWithTheAppCreditsOpenStreetMap() throws {
    let sources = try section("Quellen", of: map(with: RuleBookDocument.shippedData()))

    #expect(sources.texts.last?.contains("© OpenStreetMap contributors") == true)
  }

  @Test func withoutLinesItNamesNobodyForThem() throws {
    let sources = try section("Quellen", of: map(with: InventedRuleBook.document()))

    #expect(sources.texts.count == 2)
    #expect(sources.links.map(\.title) == ["Website der NWA"])
  }

  // MARK: The data

  @Test func itSaysWhatTheAppDoesWithTheUsersData() throws {
    let data = try section("Deine Daten", of: map(with: InventedRuleBook.document()))

    #expect(
      data.texts == [
        "Die App braucht kein Konto. Sie verfolgt dich nicht und wertet nicht aus, wie du sie "
          + "benutzt.",
        "Sie lädt nur von zwei Adressen: Nachrichten und Tiefenkarten von nwaev.de, neue Regeln "
          + "von GitHub. Was sie lädt, speichert sie auf dem Telefon.",
        "Die Karte kommt von Apple. Webseiten, die du öffnest, lädt Safari.",
        "Dein Standort bleibt auf dem Telefon. Die App speichert und sendet ihn nicht.",
      ])
    #expect(data.links.isEmpty)
  }

  /// What the page says of the data has to hold for the code. This finds the calls it
  /// knows, and no others. `WebNetworkTests` shows that the adapter loads from the two
  /// hosts alone, and without cookies.
  @Test(
    "the code does nothing else with the data",
    arguments: [
      // It loads through its one adapter.
      (
        ["URLSession", "NWConnection", "NetworkConnection", "AsyncImage", "WebKit"],
        ["Core/Sources/NWACore/WebNetwork.swift"]
      ),
      // These load from the web too, given such an address. Here they read files alone.
      (
        ["Data(contentsOf:", "String(contentsOf:", "XMLParser(contentsOf:"],
        ["Core/Sources/NWACore/KeptFiles.swift", "Core/Sources/NWACore/RuleBookDocument.swift"]
      ),
      // It tracks nobody, and measures nothing.
      (["AppTrackingTransparency", "AdSupport", "AdServices", "MetricKit", "ForVendor"], []),
      // It reads no location. A `CLLocationManager` alone does not: it also asks for the
      // permission to show the location on Apple's map.
      (
        [
          "startUpdatingLocation", "requestLocation(", "didUpdateLocations", "startMonitoring",
          "CLLocationUpdate", "CLMonitor",
        ], []
      ),
    ])
  func theCodeDoesNothingElse(with calls: [String], butIn files: [String]) throws {
    let sources = try Repo.appSources()
    try #require(sources["App/NWA/NWAApp.swift"] != nil)
    try #require(sources["Core/Sources/NWACore/Info.swift"] != nil)

    let using = sources.filter { source in calls.contains { source.value.contains($0) } }
    #expect(using.keys.sorted() == files)
  }

  /// A package of others could do more than the page says.
  @Test(arguments: [
    ("Core/Package.swift", ".package("),
    ("App/NWA.xcodeproj/project.pbxproj", "XCRemoteSwiftPackageReference"),
  ])
  func theAppHasNoCodeOfOthers(file: String, reference: String) throws {
    let project = try String(contentsOf: Repo.folder.appending(path: file), encoding: .utf8)

    #expect(project.contains("NWACore"))
    #expect(!project.contains(reference))
  }

  private func map(
    with document: Data, at moment: String = "2027-06-15T12:00:00+02:00"
  ) throws -> MapModel {
    let now = try Date(moment, strategy: .iso8601)
    return MapModel(launch: .invented(with: document, now: { now }))
  }

  private func section(_ title: String, of map: MapModel) throws -> Info.Section {
    try #require(map.info(appVersion: "1.2.3").sections.first { $0.title == title })
  }
}
