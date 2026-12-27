import UIKit
import XCTest

/// The journey through the club's news, on invented News items and pictures
/// drawn by code.
final class NewsTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testTheListOfNewsItems() throws {
    let app = XCUIApplication()
    app.launchArguments = [
      "--now", "2026-12-24T14:10:00+01:00", "--empty-storage", "--answers", try answers(),
    ]
    app.launch()

    let map = app.tabBars.buttons["Karte"]
    XCTAssertTrue(map.waitForExistence(timeout: 30))
    XCTAssertTrue(map.isSelected, "the app does not open on the map")
    XCTAssertEqual(app.tabBars.buttons.count, 2)

    app.tabBars.buttons["News"].tap()
    let items = Self.items.map { item in
      app.cells.containing(NSPredicate(format: "label BEGINSWITH %@", item.title)).firstMatch
    }
    XCTAssertTrue(items[0].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Stand: 24. Dezember 2026 um 14:10"].exists)
    for (item, next) in zip(items, items.dropFirst()) {
      XCTAssertLessThan(item.frame.minY, next.frame.minY, "the order is not the page's")
    }
    XCTAssertTrue(items.allSatisfy(\.isHittable))
    try app.performAccessibilityAudit(for: .dynamicType)
    screenshot("07-news")
  }

  private typealias Item = (title: String, date: String, excerpt: String, picture: UIColor?)

  private static let items: [Item] = [
    (
      "Neuer Steg am Mustersee", "23.12.2026",
      "Der Steg am Südufer ist fertig. Zwölf Mitglieder haben an drei Tagen Pfähle gesetzt und...",
      .systemTeal
    ),
    (
      "Jugendgruppe: Termine für das Frühjahr", "12.12.2026",
      "Die Jugendgruppe trifft sich ab März wieder an jedem ersten Samstag. Wer mitmachen will,...",
      nil
    ),
    (
      "Aufräumen am Musterbach", "28.11.2026",
      "30 Helferinnen und Helfer haben das Ufer gesäubert. Danach gab es Suppe für alle...",
      .systemOrange
    ),
  ]

  /// The answers of the club's website: the page with the items, in the
  /// structure of the club's, and their pictures.
  private func answers() throws -> String {
    var answers: [String: Data] = [:]
    var rows = ""
    for (index, item) in Self.items.enumerated() {
      let link = #"<a href="index.php?section=artikel&id=\#(index + 1)&M=11">"#
      var image = ""
      if let color = item.picture {
        let source = "00/script_bild.php?schub=10&bild=\(index).jpg"
        image = #"<img src="\#(source)" width=180>"#
        answers["https://www.nwaev.de/\(source)"] = picture(color)
      }
      rows += """
        <tr><td>\(link)\(image)</a></td><td><div><b>\(item.title)</b><br />\
        <span>[ \(item.date) ]</span>&nbsp;&nbsp;\(item.excerpt)[ \(link)mehr</a> ]</div></td></tr>
        """
    }
    answers["https://www.nwaev.de/index.php?section=nachr"] = Data(
      "<html><body><table>\(rows)</table></body></html>".utf8)
    return String(decoding: try JSONEncoder().encode(answers), as: UTF8.self)
  }

  /// A shore under a sky of that colour.
  private func picture(_ color: UIColor) -> Data {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let size = CGSize(width: 320, height: 240)
    return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.8)
    { context in
      color.setFill()
      context.fill(CGRect(origin: .zero, size: size))
      UIColor.systemIndigo.setFill()
      context.fill(CGRect(x: 0, y: 150, width: 320, height: 90))
      UIColor.systemYellow.setFill()
      context.cgContext.fillEllipse(in: CGRect(x: 200, y: 40, width: 60, height: 60))
    }
  }
}
