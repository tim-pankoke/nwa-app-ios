import XCTest

/// The journey of the first launch: the Notice on the app, the map, and the page "Info",
/// on the invented Rule book.
final class FirstLaunchTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  override func tearDown() async throws {
    await MainActor.run { XCUIDevice.shared.appearance = .light }
  }

  @MainActor
  func testTheNoticeOnTheAppThenTheMapAndInfo() throws {
    let app = XCUIApplication()
    app.launchArguments = [
      "--now", "2027-06-15T12:00:00+02:00", "--without-network", "--empty-storage",
      "--rule-book", InventedRuleBook.document,
    ]
    app.launch()

    let confirm = app.buttons["Verstanden"]
    XCTAssertTrue(confirm.waitForExistence(timeout: 30))
    let notice = [
      "Hinweis zur App", "Diese App ist inoffiziell: Sie ist keine App der NWA.",
      "Was sie zeigt, kann falsch oder veraltet sein.",
      "Es zählen der Erlaubnisschein und die Schilder am Gewässer.",
    ].map { app.staticTexts[$0] }
    XCTAssertTrue(notice.allSatisfy(\.isHittable))
    XCTAssertFalse(app.tabBars.firstMatch.exists, "the map can be used before")
    screenshot("29-notice-on-the-app")
    try audit(app)
    XCUIDevice.shared.appearance = .dark
    screenshot("30-notice-on-the-app-dark")

    confirm.tap()
    let pin = app.buttons["590 Mustersee, Stillgewässer, Frei"]
    XCTAssertTrue(pin.waitForExistence(timeout: 30))
    XCTAssertTrue(pin.isHittable)
    XCTAssertFalse(confirm.exists)
    screenshot("31-map-with-info-dark")

    app.buttons["Info"].tap()
    XCTAssertTrue(app.navigationBars["Info"].waitForExistence(timeout: 10))
    XCTAssertTrue(notice.allSatisfy(\.isHittable))
    XCTAssertTrue(app.staticTexts["Regelwerk: Saison 2027, Version 1"].isHittable)
    let version = NSPredicate(format: "label MATCHES %@", #"App: Version \d+(\.\d+)+"#)
    XCTAssertTrue(app.staticTexts.matching(version).firstMatch.isHittable)
    screenshot("32-info-dark")
    try audit(app)

    XCUIDevice.shared.appearance = .light
    let licence = app.buttons["Lizenz der Daten von OpenStreetMap"]
    scroll(to: licence, in: app)
    XCTAssertTrue(
      app.staticTexts[
        "Die Linien der Flüsse stammen von OpenStreetMap: © OpenStreetMap contributors."
      ]
      .isHittable)
    licence.tap()
    closeSafarisView(on: "openstreetmap.org", in: app)

    scroll(
      to: app.staticTexts[
        "Dein Standort bleibt auf dem Telefon. Die App speichert und sendet ihn nicht."],
      in: app)
    screenshot("33-info-to-the-end")
    try audit(app)
    app.buttons["Schließen"].tap()
    XCTAssertTrue(app.buttons["Schließen"].waitForNonExistence(timeout: 10))
    XCTAssertTrue(pin.isHittable)
  }

  /// Fails where a text does not follow Dynamic Type, or VoiceOver has no name for
  /// something or a finger too little room.
  @MainActor
  private func audit(_ app: XCUIApplication) throws {
    try app.performAccessibilityAudit(for: [
      .dynamicType, .hitRegion, .sufficientElementDescription, .textClipped,
    ])
  }
}
