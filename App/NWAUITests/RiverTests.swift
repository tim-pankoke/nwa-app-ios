import XCTest

/// The journey to a river with two Banks, on the invented Rule book.
final class RiverTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testARiverWithTwoBanksOfWhichOneIsOpen() throws {
    let app = XCUIApplication()
    app.launchArguments = [
      "--now", "2027-06-15T12:00:00+02:00", "--without-network", "--empty-storage",
      "--rule-book", InventedRuleBook.document,
    ]
    app.launch()

    let pin = app.buttons["190 Musterbach, Fließgewässer, Eingeschränkt"]
    XCTAssertTrue(pin.waitForExistence(timeout: 30))
    XCTAssertTrue(pin.isHittable)
    screenshot("10-river-on-the-map")

    pin.tap()
    let whereItIsOpen = app.staticTexts[
      "Angeln ist nur hier erlaubt: Musterdorf bis Steinbrücke (rechtes Ufer)."]
    XCTAssertTrue(whereItIsOpen.waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Eingeschränkt"].exists)
    XCTAssertTrue(app.staticTexts["Frei ab 1. Juli."].exists)
    screenshot("11-river-with-two-banks")

    app.swipeUp()
    let banks = [
      "Linkes Ufer (flussabwärts gesehen), Gesperrt", "Rechtes Ufer (flussabwärts gesehen), Frei",
    ]
    .map { app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", $0)).firstMatch }
    XCTAssertTrue(banks.allSatisfy(\.isHittable))
    XCTAssertLessThan(banks[0].frame.minY, banks[1].frame.minY)
    try app.performAccessibilityAudit(for: .dynamicType)
    screenshot("12-river-by-stretch-and-bank")

    let ruleOfAll = NSPredicate(format: "label BEGINSWITH 'Höchstens 2 Ruten.'")
    scroll(to: app.staticTexts.matching(ruleOfAll).firstMatch, in: app)
    XCTAssertTrue(app.staticTexts["Regeln 2027 am ganzen Gewässer"].isHittable)
    screenshot("13-river-rules-to-the-end")

    // The fish are between the Rules and the way there.
    scroll(to: app.buttons["Route in Apple Karten"], in: app)
  }
}
