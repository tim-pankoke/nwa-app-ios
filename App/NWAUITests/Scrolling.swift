import XCTest

extension XCTestCase {
  /// Scrolls down, as far as it takes, until all of the element is on the screen.
  @MainActor
  func scroll(to element: XCUIElement, in app: XCUIApplication) {
    for _ in 0..<10 {
      if element.exists, element.isHittable, app.frame.contains(element.frame) { return }
      app.swipeUp()
    }
    XCTFail("\(element) is not on the screen")
  }
}
