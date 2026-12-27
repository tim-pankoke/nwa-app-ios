import XCTest

/// The journey to a lake and its fish while the Predator Rule holds, on the invented
/// Rule book.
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
    app.launch()

    let pin = app.buttons["590 Mustersee, Stillgewässer, Frei"]
    XCTAssertTrue(pin.waitForExistence(timeout: 30))
    let rule = "Kein Angeln auf Raubfische, keine Kunstköder und keine toten Köderfische."
    XCTAssertTrue(
      app.staticTexts["An den meisten Gewässern gilt bis 10. Mai: \(rule)"].isHittable)
    XCTAssertTrue(pin.isHittable)
    try app.performAccessibilityAudit(for: .dynamicType)
    screenshot("14-notice-on-lures")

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
  }
}
