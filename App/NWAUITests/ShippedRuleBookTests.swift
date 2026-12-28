import XCTest

/// The journey through the Rule book that ships with the app.
final class ShippedRuleBookTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  override func tearDown() async throws {
    await MainActor.run { XCUIDevice.shared.appearance = .light }
  }

  @MainActor
  func testTheMapWithAllWatersACanalWaterAndAClosedWater() throws {
    let app = XCUIApplication()
    app.launchArguments = [
      "--now", "2027-06-15T12:00:00+02:00", "--without-network", "--empty-storage",
      "--app-notice-confirmed",
    ]
    app.launch()

    let canal = app.buttons["304 Mittellandkanal, Kanalstrecke"]
    XCTAssertTrue(canal.waitForExistence(timeout: 30))
    let kinds = ["Stillgewässer": 30, "Fließgewässer": 23, "Kanalstrecke": 7]
    for (kind, count) in kinds {
      let pins = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", ", \(kind)"))
      XCTAssertEqual(pins.count, count, kind)
      for pin in pins.allElementsBoundByIndex {
        XCTAssertTrue(app.frame.contains(pin.frame), pin.label)
      }
    }
    // A closed and an open pin, one of a Water without Rules of its own, and one with
    // the sign of an On-site Rule.
    for pin in [
      "736 Dalumer Teich 3 (kleiner), Stillgewässer, Gesperrt",
      "145 Tiefe Hase, Fließgewässer, Frei",
      "520 Holstenteich bei Ankum, Stillgewässer, Frei",
      "112 Recker Aa, Fließgewässer, Frei, Schilder beachten",
    ] {
      XCTAssertTrue(app.buttons[pin].exists, pin)
    }
    screenshot("01-map")

    let place = canal.frame
    canal.tap()
    XCTAssertTrue(app.staticTexts["Hier gelten die Regeln des AVN"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.buttons["Regeln des AVN"].isHittable)
    screenshot("02-canal-water")
    XCTAssertEqual(canal.frame, place, "the tap has moved the map")
    app.buttons["Schließen"].tap()
    XCTAssertTrue(app.buttons["Schließen"].waitForNonExistence(timeout: 10))

    let ponds = [
      "734 Dalumer Teich 1 (großer), Stillgewässer, Frei",
      "735 Dalumer Teich 2 (mittlerer), Stillgewässer, Frei",
      "736 Dalumer Teich 3 (kleiner), Stillgewässer, Gesperrt",
    ].map { app.buttons[$0] }
    // Two steps closer, the pins beside the open one of the Recker Aa no longer
    // cover it.
    for step in 0..<2 { zoomIn(on: ponds, step: step, in: app) }
    screenshot("03-map-closer")
    zoomIn(on: ponds, in: app)
    screenshot("04-ponds-at-dalum")

    ponds[2].tap()
    XCTAssertTrue(app.staticTexts["Dalumer Teich 3 (kleiner)"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Gesperrt"].exists)
    XCTAssertTrue(app.staticTexts["Angeln ist das ganze Jahr verboten."].exists)
    XCTAssertTrue(app.staticTexts["Regeln 2027"].exists)
    try app.performAccessibilityAudit(for: .dynamicType)
    screenshot("05-closed-water")

    turn(.dark)
    ponds[0].tap()
    XCTAssertTrue(app.staticTexts["Dalumer Teich 1 (großer)"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Frei"].exists)
    let nightBan = NSPredicate(format: "label BEGINSWITH 'Gesperrt ab Sonnenuntergang um '")
    XCTAssertTrue(app.staticTexts.matching(nightBan).firstMatch.isHittable)
    XCTAssertTrue(ponds[0].isHittable, "the sheet covers more than half of the map")
    screenshot("06-night-ban-dark")
    // The end of the sheet: "Noch nicht geprüft", until the User enters a Check of this
    // Water, which must not break the journey.
    let check = NSPredicate(
      format: "label == 'Noch nicht geprüft' OR label BEGINSWITH 'Regeln zuletzt geprüft am '")
    scroll(to: app.staticTexts.matching(check).firstMatch, in: app)
    XCTAssertTrue(app.buttons["Route in Apple Karten"].isHittable)
    screenshot("07-rules-to-the-end-dark")

    let page = app.buttons["Seite der NWA zu diesem Gewässer"]
    page.tap()
    closeSafarisView(on: "nwaev.de", in: app)
    XCTAssertTrue(page.isHittable, "the sheet is gone")
  }

  /// Zooms in until none of the pins covers another.
  @MainActor
  private func zoomIn(on pins: [XCUIElement], in app: XCUIApplication) {
    for step in 0..<10 {
      let frames = pins.map(\.frame)
      if zip(frames, frames.dropFirst()).allSatisfy({ !$0.intersects($1) }) { return }
      zoomIn(on: pins, step: step, in: app)
    }
    XCTFail("the pins still cover one another")
  }
}
