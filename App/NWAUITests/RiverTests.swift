import XCTest

/// The journey to a river with two Banks by the search and by its lines on the map, today
/// and on another day, on the invented Rule book.
final class RiverTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testARiverWithTwoBanksOfWhichOneIsOpen() throws {
    let app = XCUIApplication()
    app.launchArguments = [
      "--now", "2027-06-15T12:00:00+02:00", "--without-network", "--empty-storage",
      "--app-notice-confirmed",
      "--rule-book", InventedRuleBook.document,
    ]
    app.launch()

    let pin = app.buttons["190 Musterbach, Fließgewässer, Eingeschränkt"]
    XCTAssertTrue(pin.waitForExistence(timeout: 30))
    XCTAssertTrue(pin.isHittable)
    // The credit is on the map while it shows lines.
    let credit = app.staticTexts["© OpenStreetMap contributors"]
    XCTAssertFalse(credit.exists)
    screenshot("10-river-on-the-map")

    // The calendar to pick a day from opens over the map alone, and later over the sheet.
    app.buttons["Heute"].tap()
    app.buttons["Abbrechen"].tap()
    XCTAssertTrue(app.buttons["Abbrechen"].waitForNonExistence(timeout: 10))

    try findTheRiver(in: app)
    let whereItIsOpen = app.staticTexts[
      "Angeln ist nur hier erlaubt: Musterdorf bis Steinbrücke (rechtes Ufer)."]
    XCTAssertTrue(whereItIsOpen.waitForExistence(timeout: 10))
    XCTAssertTrue(credit.waitForExistence(timeout: 10), "the map has not moved to its lines")
    XCTAssertTrue(pin.isHittable, "the sheet covers the river")
    app.buttons["Zum Satellitenbild wechseln"].tap()
    XCTAssertTrue(app.buttons["Zur Karte wechseln"].waitForExistence(timeout: 10))
    screenshot("26-satellite-view")
    app.buttons["Zur Karte wechseln"].tap()

    closeTheSheet(over: [pin], in: app)
    XCTAssertFalse(whereItIsOpen.exists)
    XCTAssertTrue(credit.isHittable)
    screenshot("18-river-lines")
    // South of the pin, on the line of the left Bank, which is the west one.
    app.coordinate(withNormalizedOffset: .zero)
      .withOffset(CGVector(dx: pin.frame.midX - 15, dy: pin.frame.midY + 110)).tap()
    XCTAssertTrue(whereItIsOpen.waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Eingeschränkt"].exists)
    XCTAssertTrue(app.staticTexts["Frei ab 1. Juli."].exists)
    screenshot("11-river-with-two-banks")

    pickADayInOctober(in: app)
    let whereItIsOpenThen = app.staticTexts[
      "Angeln ist nur hier erlaubt: Musterdorf bis Steinbrücke (linkes Ufer)."]
    XCTAssertTrue(whereItIsOpenThen.waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Dienstag, 12. Oktober 2027"].isHittable)
    let nightBan = "In der Nacht zum 13. Oktober ist das Angeln von Sonnenuntergang um "
    XCTAssertTrue(
      app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", nightBan))
        .firstMatch.isHittable)
    XCTAssertTrue(app.buttons["Gewählter Tag: Dienstag, 12. Oktober 2027"].isHittable)
    XCTAssertFalse(app.buttons["Heute"].exists)
    try app.performAccessibilityAudit(for: .dynamicType)
    screenshot("20-another-day")

    // At full height the sheet covers the map with its buttons, and has the return itself.
    app.swipeUp()
    XCTAssertFalse(app.buttons["Gewählter Tag: Dienstag, 12. Oktober 2027"].isHittable)
    XCTAssertTrue(app.staticTexts["Dienstag, 12. Oktober 2027"].isHittable)
    screenshot("21-another-day-at-full-height")
    let returns = app.buttons.matching(NSPredicate(format: "label == 'Zurück zu heute'"))
    try XCTUnwrap(returns.allElementsBoundByIndex.first(where: \.isHittable)).tap()
    XCTAssertTrue(whereItIsOpen.waitForExistence(timeout: 10))
    XCTAssertFalse(app.staticTexts["Dienstag, 12. Oktober 2027"].exists)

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

  /// Finds the river by a part of its name, and opens it from the list.
  @MainActor
  private func findTheRiver(in app: XCUIApplication) throws {
    app.buttons["Gewässer suchen"].tap()
    let field = app.searchFields["Name oder Nummer"]
    XCTAssertTrue(field.waitForExistence(timeout: 10))
    let result = app.buttons["190 Musterbach, Eingeschränkt"]
    let lake = app.buttons["590 Mustersee, Frei"]
    XCTAssertTrue(lake.waitForExistence(timeout: 10))
    field.typeText("RBACH")
    XCTAssertTrue(lake.waitForNonExistence(timeout: 10))
    try app.performAccessibilityAudit(for: .dynamicType)
    screenshot("25-search")
    result.tap()
  }

  /// Picks 12 October over the open sheet, four months after today.
  @MainActor
  private func pickADayInOctober(in app: XCUIApplication) {
    app.buttons["Heute"].tap()
    let calendar = app.datePickers.firstMatch
    XCTAssertTrue(calendar.waitForExistence(timeout: 10))
    for _ in 0..<4 { calendar.buttons["Nächster Monat"].tap() }
    let day = NSPredicate(format: "label CONTAINS '12. Oktober'")
    calendar.buttons.matching(day).firstMatch.tap()
    screenshot("19-day-picker")
    app.buttons["Anzeigen"].tap()
  }
}
