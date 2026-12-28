import XCTest

/// The journey to a lake, its fish and its Depth map while the Predator Rule holds, on
/// the invented Rule book and with a Depth map drawn by code.
final class LakeTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testTheNoticeOnLuresAndALakeWithItsFishAndDepthMap() throws {
    let app = XCUIApplication()
    app.launchArguments = [
      "--now", "2027-04-10T12:00:00+02:00", "--empty-storage", "--app-notice-confirmed",
      "--rule-book", InventedRuleBook.document,
    ]
    app.launchArguments += try InventedAnswers.launchArguments([
      InventedRuleBook.depthMap: depthMap()
    ])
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

    let title = app.staticTexts["Tiefenkarte"]
    scroll(to: title, in: app)
    let note =
      "Auf dem Schild am See stehen noch 3 Karpfen pro Tag. Die App folgt der neueren Nachricht."
    for text in ["Hecht, 55 bis 80 cm", "Karpfen, 1", "Immer entnehmen", note] {
      XCTAssertTrue(app.staticTexts[text].isHittable, text)
      XCTAssertLessThan(app.staticTexts[text].frame.minY, title.frame.minY, text)
    }
    XCTAssertGreaterThan(
      app.staticTexts[note].frame.minY, app.staticTexts["Immer entnehmen"].frame.maxY)
    // VoiceOver reads them in this order.
    let order = [
      "In der Schonzeit", "Mindest- und Höchstmaße", "Höchstens pro Tag", "Immer entnehmen", note,
      "Tiefenkarte",
    ]
    XCTAssertEqual(
      app.staticTexts.allElementsBoundByIndex.map(\.label).filter(order.contains), order)
    screenshot("17-sizes-and-daily-limits")

    let small = app.buttons["Tiefenkarte: Mustersee"]
    scroll(to: app.buttons["Route in Apple Karten"], in: app)
    XCTAssertTrue(app.staticTexts["Quelle: Website der NWA (nwaev.de)"].isHittable)
    XCTAssertTrue(small.isHittable)
    screenshot("22-depth-map")
    try app.performAccessibilityAudit(for: .dynamicType)

    small.tap()
    let large = app.images["Tiefenkarte: Mustersee"]
    XCTAssertTrue(large.waitForExistence(timeout: 10))
    XCTAssertTrue(app.frame.contains(large.frame), "not all of it shows")
    screenshot("23-depth-map-large")
    large.pinch(withScale: 3, velocity: 3)
    XCTAssertGreaterThan(large.frame.width, 1.5 * app.frame.width)
    let left = large.frame.minX
    app.swipeLeft()
    XCTAssertLessThan(large.frame.minX, left, "it does not move")
    screenshot("24-depth-map-zoomed-in")

    // The sheet behind it has a button of that name too.
    app.navigationBars["Tiefenkarte"].buttons["Schließen"].tap()
    XCTAssertTrue(large.waitForNonExistence(timeout: 10))
    XCTAssertTrue(small.isHittable, "the sheet is gone")
  }

  /// An invented lake with its depths, from the red shore to the blue middle.
  private func depthMap() -> Data {
    let size = CGSize(width: 800, height: 600)
    let depths: [UIColor] = [
      .systemRed, .systemOrange, .systemYellow, .systemGreen, .systemTeal, .systemBlue,
    ]
    return InventedAnswers.picture(size) { context in
      context.setFillColor(UIColor.white.cgColor)
      context.fill(CGRect(origin: .zero, size: size))
      for (step, color) in depths.enumerated() {
        let shore = CGRect(origin: .zero, size: size).insetBy(dx: 40, dy: 40)
        context.setFillColor(color.cgColor)
        context.fillEllipse(in: shore.insetBy(dx: 55 * CGFloat(step), dy: 40 * CGFloat(step)))
      }
    }
  }
}
