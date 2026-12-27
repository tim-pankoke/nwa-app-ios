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
  func testTheMapWithAllWatersACanalWaterAndALake() throws {
    let app = XCUIApplication()
    app.launchArguments = [
      "--now", "2027-06-15T12:00:00+02:00", "--without-network", "--empty-storage",
    ]
    app.launch()

    let canal = app.buttons["304 Mittellandkanal, Kanalstrecke"]
    XCTAssertTrue(canal.waitForExistence(timeout: 30))
    let kinds = ["Stillgewässer": 30, "Fließgewässer": 23, "Kanalstrecke": 7]
    for (kind, count) in kinds {
      let pins = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", ", \(kind)"))
      XCTAssertEqual(pins.count, count, kind)
      for pin in pins.allElementsBoundByIndex {
        XCTAssertTrue(app.frame.contains(pin.frame), pin.label)
      }
    }
    screenshot("01-map")

    canal.tap()
    XCTAssertTrue(app.staticTexts["Hier gelten die Regeln des AVN"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.buttons["Regeln des AVN"].isHittable)
    screenshot("02-canal-water")
    app.buttons["Schließen"].tap()
    XCTAssertTrue(app.buttons["Schließen"].waitForNonExistence(timeout: 10))

    let ponds = ["1 (großer)", "2 (mittlerer)", "3 (kleiner)"].enumerated().map { index, name in
      app.buttons["\(734 + index) Dalumer Teich \(name), Stillgewässer"]
    }
    zoomIn(on: ponds, in: app)
    screenshot("03-ponds-at-dalum")

    ponds[1].tap()
    XCTAssertTrue(app.staticTexts["Dalumer Teich 2 (mittlerer)"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Regeln noch nicht eingetragen"].exists)
    XCTAssertTrue(app.buttons["Route in Apple Karten"].isHittable)
    XCTAssertTrue(app.buttons["Seite der NWA zu diesem Gewässer"].isHittable)
    try app.performAccessibilityAudit(for: .dynamicType)
    screenshot("04-lake")

    openAndCloseTheClubsPage(in: app)

    XCUIDevice.shared.appearance = .dark
    ponds[0].tap()
    XCTAssertTrue(app.staticTexts["Dalumer Teich 1 (großer)"].waitForExistence(timeout: 10))
    XCTAssertTrue(ponds[0].isHittable, "the sheet covers more than half of the map")
    screenshot("05-lake-dark")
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

  /// Zooms in until none of the pins covers another. Each double tap doubles the
  /// scale and keeps the point under the finger in place, so taps on the left
  /// and on the right of the pins in turn keep them on the screen.
  @MainActor
  private func zoomIn(on pins: [XCUIElement], in app: XCUIApplication) {
    var frames = pins.map(\.frame)
    for step in 0..<10 {
      if zip(frames, frames.dropFirst()).allSatisfy({ !$0.intersects($1) }) { return }
      let beside = CGVector(
        dx: frames[0].midX + (step.isMultiple(of: 2) ? -50 : 50), dy: frames[0].midY)
      app.coordinate(withNormalizedOffset: .zero).withOffset(beside).doubleTap()
      frames = framesAtRest(of: pins, movedFrom: frames)
    }
    XCTFail("the pins still cover one another")
  }

  /// Waits while the map glides to its new scale: until the pins have left the
  /// frames given, and are then in the same place twice in a row.
  @MainActor
  private func framesAtRest(of pins: [XCUIElement], movedFrom start: [CGRect]) -> [CGRect] {
    let deadline = Date.now.addingTimeInterval(20)
    var last = start
    while Date.now < deadline {
      let frames = pins.map(\.frame)
      if frames != start, frames == last { return frames }
      last = frames
    }
    XCTFail("the map did not come to rest at a new scale")
    return last
  }
}
