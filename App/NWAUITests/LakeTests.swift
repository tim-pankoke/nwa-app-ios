import XCTest

/// The journey to a lake and its fish while the Predator Rule holds, on the invented
/// Rule book and without the permission for the User's location. It ends on the map in
/// the largest text.
final class LakeTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testTheNoticeOnLuresAndALakeWithItsFish() throws {
    let app = XCUIApplication()
    app.launchArguments = [
      "--now", "2027-04-10T12:00:00+02:00", "--without-network", "--empty-storage",
      "--rule-book", InventedRuleBook.document,
    ]
    app.resetAuthorizationStatus(for: .location)
    app.launch()

    let pin = app.buttons["590 Mustersee, Stillgewässer, Frei"]
    XCTAssertTrue(pin.waitForExistence(timeout: 30))
    let rule = "Kein Angeln auf Raubfische, keine Kunstköder und keine toten Köderfische."
    XCTAssertTrue(
      app.staticTexts["An den meisten Gewässern gilt bis 10. Mai: \(rule)"].isHittable)
    XCTAssertTrue(pin.isHittable)
    let audits: XCUIAccessibilityAuditType = [
      .dynamicType, .hitRegion, .sufficientElementDescription,
    ]
    try app.performAccessibilityAudit(for: audits) { issue in
      // Apple's own link on its map is small.
      issue.element?.label == "Rechtl. Informationen"
    }
    screenshot("14-notice-on-lures")

    refuseTheLocation(in: app)
    pin.tap()
    XCTAssertTrue(
      app.staticTexts["Unabhängig davon gilt bis 12. Mai: \(rule)"].waitForExistence(timeout: 10))
    XCTAssertTrue(
      app.staticTexts[
        "Auf dem Schild am See sind Kunstköder erlaubt. Die App folgt der strengeren Regel."
      ].exists)
    XCTAssertTrue(app.staticTexts["Frei"].exists)
    screenshot("15-lake")

    scroll(to: app.staticTexts["Zander, bis 10. Mai"], in: app)
    XCTAssertTrue(app.staticTexts["In der Schonzeit"].isHittable)
    XCTAssertTrue(app.staticTexts["Hecht, bis 30. April"].isHittable)
    try app.performAccessibilityAudit(for: .dynamicType)
    screenshot("16-closed-seasons")

    scroll(to: app.buttons["Route in Apple Karten"], in: app)
    for text in ["Hecht, 55 bis 80 cm", "Karpfen, 1", "Immer entnehmen"] {
      XCTAssertTrue(app.staticTexts[text].isHittable, text)
    }
    screenshot("17-sizes-and-daily-limits")

    showTheMapInTheLargestText(in: app)
  }

  /// Refuses the User's location once the app asks for it, without which the rest of the
  /// journey works.
  @MainActor
  private func refuseTheLocation(in app: XCUIApplication) {
    let button = app.buttons["Eigenen Standort zeigen"]
    let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let question = system.alerts.firstMatch
    XCTAssertFalse(question.exists, "the app asks before a tap on the button")
    button.tap()
    XCTAssertTrue(question.waitForExistence(timeout: 10))
    screenshot("27-question-for-the-location")
    question.buttons.element(boundBy: question.buttons.count - 1).tap()
    XCTAssertTrue(question.waitForNonExistence(timeout: 10))

    button.tap()
    XCTAssertTrue(app.alerts["Der Standort ist nicht erlaubt"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.alerts.buttons["Einstellungen öffnen"].exists)
    screenshot("28-where-to-allow-the-location")
    app.alerts.buttons["OK"].tap()
  }

  /// Launches the app once more, since a test can set the size of the text only then. The
  /// notice is at its greatest height, where its text scrolls, and leaves the least room
  /// for the buttons and the pins.
  @MainActor
  private func showTheMapInTheLargestText(in app: XCUIApplication) {
    app.launchArguments += [
      "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ]
    app.launch()

    let pins = [
      "590 Mustersee, Stillgewässer, Frei", "190 Musterbach, Fließgewässer, Gesperrt",
    ].map { app.buttons[$0] }
    XCTAssertTrue(pins[0].waitForExistence(timeout: 30))
    let day = app.buttons["Heute"]
    XCTAssertTrue(day.isHittable)
    XCTAssertGreaterThan(day.frame.height, 60, "the text is not the largest")
    for name in ["Gewässer suchen", "Zum Satellitenbild wechseln", "Eigenen Standort zeigen"] {
      let button = app.buttons[name]
      XCTAssertTrue(button.isHittable, name)
      XCTAssertEqual(button.frame.height, 44, accuracy: 1, "\(name) has grown over the map")
    }
    XCTAssertTrue(pins.allSatisfy(\.isHittable))
    screenshot("29-map-in-the-largest-text")
  }
}
