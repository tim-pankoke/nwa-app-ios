import XCTest

extension XCTestCase {
  /// Waits until Safari's view is over the app, on a page of that host, and closes
  /// it. It looks at the address alone, which Safari's view shows whether or not
  /// the page loads. Keep no screenshot of it, since the club's pages stay out of
  /// the repo.
  @MainActor
  func closeSafarisView(on host: String, in app: XCUIApplication) {
    // Safari itself would be another app, whose elements `app` does not have.
    let address = app.buttons["URL"]
    XCTAssertTrue(address.waitForExistence(timeout: 20), "Safari's view is not over the app")
    let isOnHost = NSPredicate(format: "value CONTAINS %@", host)
    wait(for: [expectation(for: isOnHost, evaluatedWith: address)], timeout: 10)
    app.buttons["Close"].tap()
    XCTAssertTrue(address.waitForNonExistence(timeout: 10))
  }
}
