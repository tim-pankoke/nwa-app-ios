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
    // A closed, an open and a grey pin, and one with the sign of an On-site Rule.
    for pin in [
      "736 Dalumer Teich 3 (kleiner), Stillgewässer, Gesperrt",
      "145 Tiefe Hase, Fließgewässer, Frei",
      "770 Stockumer See, Stillgewässer, Status unbekannt",
      "112 Recker Aa, Fließgewässer, Frei, Schilder beachten",
    ] {
      XCTAssertTrue(app.buttons[pin].exists, pin)
    }
    screenshot("01-map")

    canal.tap()
    XCTAssertTrue(app.staticTexts["Hier gelten die Regeln des AVN"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.buttons["Regeln des AVN"].isHittable)
    screenshot("02-canal-water")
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

    XCUIDevice.shared.appearance = .dark
    ponds[0].tap()
    XCTAssertTrue(app.staticTexts["Dalumer Teich 1 (großer)"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Frei"].exists)
    let nightBan = NSPredicate(format: "label BEGINSWITH 'Gesperrt ab Sonnenuntergang um '")
    XCTAssertTrue(app.staticTexts.matching(nightBan).firstMatch.isHittable)
    XCTAssertTrue(ponds[0].isHittable, "the sheet covers more than half of the map")
    screenshot("06-night-ban-dark")
    app.swipeUp()
    app.swipeUp()
    XCTAssertTrue(app.buttons["Route in Apple Karten"].isHittable)
    screenshot("07-rules-to-the-end-dark")

    openAndCloseTheClubsPage(in: app)
  }

  /// Opens the page of the open Water on the club's website, in Safari's view
  /// within the app, and goes back to the sheet. It looks at the address alone,
  /// which Safari's view shows whether or not the page loads, and keeps no
  /// screenshot, since the club's pages stay out of the repo.
  @MainActor
  private func openAndCloseTheClubsPage(in app: XCUIApplication) {
    let page = app.buttons["Seite der NWA zu diesem Gewässer"]
    page.tap()
    // Safari itself would be another app, whose elements `app` does not have.
    let address = app.buttons["URL"]
    XCTAssertTrue(address.waitForExistence(timeout: 20), "Safari's view is not over the app")
    let isTheClubs = NSPredicate(format: "value CONTAINS 'nwaev.de'")
    wait(for: [expectation(for: isTheClubs, evaluatedWith: address)], timeout: 10)
    app.buttons["Close"].tap()
    XCTAssertTrue(address.waitForNonExistence(timeout: 10))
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

  /// Doubles the scale with a double tap, which keeps the point under the finger
  /// in place. Taps on the left and on the right of the pins in turn keep them
  /// on the screen.
  @MainActor
  private func zoomIn(on pins: [XCUIElement], step: Int, in app: XCUIApplication) {
    let frames = pins.map(\.frame)
    let beside = CGVector(
      dx: frames[0].midX + (step.isMultiple(of: 2) ? -50 : 50), dy: frames[0].midY)
    app.coordinate(withNormalizedOffset: .zero).withOffset(beside).doubleTap()
    waitForRest(of: pins, movedFrom: frames)
  }

  /// Waits while the map glides to its new scale: until the pins have left the
  /// frames given, and are then in the same place twice in a row.
  @MainActor
  private func waitForRest(of pins: [XCUIElement], movedFrom start: [CGRect]) {
    let deadline = Date.now.addingTimeInterval(20)
    var last = start
    while Date.now < deadline {
      let frames = pins.map(\.frame)
      if frames != start, frames == last { return }
      last = frames
    }
    XCTFail("the map did not come to rest at a new scale")
  }
}
