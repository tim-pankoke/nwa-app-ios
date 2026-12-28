import XCTest

extension XCTestCase {
  /// Doubles the scale with a double tap, which keeps the point under the finger
  /// in place. Taps on the left and on the right of the pins in turn keep them
  /// on the screen.
  @MainActor
  func zoomIn(on pins: [XCUIElement], step: Int, in app: XCUIApplication) {
    let frames = pins.map(\.frame)
    let beside = CGVector(
      dx: frames[0].midX + (step.isMultiple(of: 2) ? -50 : 50), dy: frames[0].midY)
    app.coordinate(withNormalizedOffset: .zero).withOffset(beside).doubleTap()
    waitForRest(of: pins, movedFrom: frames)
  }

  /// Closes the sheet of a Water from the search. The map has kept the Water above the
  /// sheet, and glides down now, unless a zoom or a pan has moved it since.
  @MainActor
  func closeTheSheet(over pins: [XCUIElement], in app: XCUIApplication) {
    let frames = pins.map(\.frame)
    app.buttons["Schließen"].tap()
    XCTAssertTrue(app.buttons["Schließen"].waitForNonExistence(timeout: 10))
    waitForRest(of: pins, movedFrom: frames)
  }

  /// Waits while the map glides to its new place or scale: until the pins have left the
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
    XCTFail("the map did not come to rest at a new place or scale")
  }
}
